<?php

use App\Models\DeviceToken;
use App\Models\GuardianAlert;
use App\Models\GuardianAlertRecipient;
use App\Models\User;
use Database\Seeders\ReferenceDataSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Str;

uses(RefreshDatabase::class);

beforeEach(fn () => $this->seed(ReferenceDataSeeder::class));

function as_(User $u)
{
    return test()->actingAs($u, 'sanctum');
}

/** Sri invites, Dimas redeems, Sri approves. Returns the link id. */
function pair(User $protected, User $guardian): int
{
    $code = as_($protected)->postJson('/api/v1/guardian/invites')->assertCreated()->json('data.code');
    $id = as_($guardian)->postJson('/api/v1/guardian/invites/redeem', ['code' => $code])->assertCreated()->json('data.id');
    as_($protected)->postJson("/api/v1/guardian/links/{$id}/approve")->assertOk();

    return $id;
}

function alert(User $u, array $over = [])
{
    return as_($u)->postJson('/api/v1/guardian/alerts', $over + [
        'client_event_id' => (string) Str::uuid(), 'scan_type' => 'apk', 'level' => 'danger',
        'modus_codes' => ['MOD_APK_UNDANGAN'], 'occurred_at' => now()->subMinute()->toIso8601String(),
    ]);
}

it('pairs with a code after the protected person approves', function () {
    $sri = User::factory()->create(['name' => 'Sri Wahyuni', 'contact_phone_encrypted' => '+6281234567890']);
    $dimas = User::factory()->create(['name' => 'Dimas']);

    $invite = as_($sri)->postJson('/api/v1/guardian/invites')->assertCreated();
    expect($invite->json('data.code'))->toMatch('/^\d{6}$/')
        ->and($invite->json('data.qr_payload'))->toStartWith('cekdulu://guardian/join?t=');
    $this->assertDatabaseMissing('guardian_invites', ['code_hash' => $invite->json('data.code')]); // hashed, not plain

    $link = as_($dimas)->postJson('/api/v1/guardian/invites/redeem', ['code' => $invite->json('data.code')])
        ->assertCreated()->assertJsonPath('data.status', 'pending_approval')
        ->assertJsonPath('data.counterpart.contact_phone', null); // not before approval
    as_($sri)->getJson('/api/v1/guardian/overview')
        ->assertJsonPath('data.as_protected.pending_approvals.0.counterpart.name', 'Dimas');

    as_($dimas)->postJson("/api/v1/guardian/links/{$link->json('data.id')}/approve")->assertNotFound(); // only Sri approves
    as_($sri)->postJson("/api/v1/guardian/links/{$link->json('data.id')}/approve")
        ->assertOk()->assertJsonPath('data.status', 'active')->assertJsonPath('data.role', 'protected');

    as_($dimas)->getJson('/api/v1/guardian/overview')
        ->assertJsonPath('data.as_guardian.links.0.counterpart.contact_phone', '+6281234567890');
    // The code was used up.
    as_(User::factory()->create())->postJson('/api/v1/guardian/invites/redeem', ['code' => $invite->json('data.code')])
        ->assertStatus(410)->assertJsonPath('error.code', 'INVITE_INVALID_OR_EXPIRED');
});

it('pairs with the QR token, refuses self, duplicates and expired codes', function () {
    $sri = User::factory()->create();
    $dimas = User::factory()->create();
    $invite = as_($sri)->postJson('/api/v1/guardian/invites')->json('data');
    as_($sri)->postJson('/api/v1/guardian/invites/redeem', ['code' => $invite['code']])
        ->assertStatus(422)->assertJsonPath('error.code', 'SELF_GUARDIAN_NOT_ALLOWED');

    $token = Str::after($invite['qr_payload'], 't=');
    as_($dimas)->postJson('/api/v1/guardian/invites/redeem', ['qr_token' => $token])->assertCreated();

    $again = as_($sri)->postJson('/api/v1/guardian/invites')->json('data.code');
    as_($dimas)->postJson('/api/v1/guardian/invites/redeem', ['code' => $again])
        ->assertStatus(409)->assertJsonPath('error.code', 'ALREADY_LINKED');

    $late = as_($sri)->postJson('/api/v1/guardian/invites')->json('data.code');
    $this->travel(11)->minutes();
    as_(User::factory()->create())->postJson('/api/v1/guardian/invites/redeem', ['code' => $late])->assertStatus(410);
});

it('caps active guardians at three', function () {
    $sri = User::factory()->create();
    foreach (range(1, 3) as $_) {
        pair($sri, User::factory()->create());
    }
    as_($sri)->postJson('/api/v1/guardian/invites')->assertStatus(409)->assertJsonPath('error.code', 'GUARDIAN_LIMIT_REACHED');
});

it('notifies active guardians with the kind and level only', function () {
    $sri = User::factory()->create(['name' => 'Sri Wahyuni']);
    $dimas = User::factory()->create();
    pair($sri, $dimas);

    alert($sri, ['message_text' => 'Transfer ke 9990001234'])->assertStatus(422); // content never rides along
    $id = alert($sri)->assertStatus(202)->assertJsonPath('data.dispatched', true)
        ->assertJsonPath('data.recipient_count', 1)->json('data.id');
    // No device token and no FCM credentials: push fails, polling still shows it.
    expect(GuardianAlertRecipient::first()->push_status)->toBe('failed');

    as_($dimas)->getJson('/api/v1/guardian/alerts?unread_only=1')
        ->assertJsonPath('data.0.message', 'Sri Wahyuni baru saja memeriksa file APK dengan risiko BAHAYA.')
        ->assertJsonPath('data.0.modus.0.title', 'APK berkedok undangan pernikahan');
    as_($dimas)->getJson('/api/v1/guardian/overview')->assertJsonPath('data.as_guardian.unread_alert_count', 1);
    as_($dimas)->postJson("/api/v1/guardian/alerts/{$id}/read")->assertNoContent();
    as_($dimas)->getJson('/api/v1/guardian/alerts?unread_only=1')->assertJsonCount(0, 'data');
    as_(User::factory()->create())->postJson("/api/v1/guardian/alerts/{$id}/read")->assertNotFound();
});

it('is idempotent and respects threshold, pause and no guardians', function () {
    $sri = User::factory()->create();
    alert($sri)->assertStatus(202)->assertJsonPath('data.reason', 'no_guardians');
    pair($sri, User::factory()->create());

    alert($sri, ['level' => 'caution'])->assertJsonPath('data.reason', 'below_threshold');
    as_($sri)->patchJson('/api/v1/guardian/settings', ['alert_threshold' => 'caution'])->assertOk();
    alert($sri, ['level' => 'caution'])->assertJsonPath('data.dispatched', true);

    $event = (string) Str::uuid();
    alert($sri, ['client_event_id' => $event])->assertStatus(202);
    alert($sri, ['client_event_id' => $event])->assertOk(); // outbox retry
    expect(GuardianAlert::count())->toBe(2);

    as_($sri)->patchJson('/api/v1/guardian/settings', ['paused_until' => now()->addDays(8)->toIso8601String()])->assertStatus(422);
    as_($sri)->patchJson('/api/v1/guardian/settings', ['paused_until' => now()->addDay()->toIso8601String()])->assertOk();
    alert($sri)->assertJsonPath('data.reason', 'paused');
    alert($sri, ['occurred_at' => now()->subDays(2)->toIso8601String()])->assertStatus(422);
});

it('hides alerts once the link is revoked, and tells the other side', function () {
    $sri = User::factory()->create();
    $dimas = User::factory()->create();
    $link = pair($sri, $dimas);
    alert($sri);

    as_($sri)->deleteJson("/api/v1/guardian/links/{$link}")->assertNoContent();
    as_($dimas)->getJson('/api/v1/guardian/alerts')->assertJsonCount(0, 'data');
    as_($dimas)->deleteJson("/api/v1/guardian/links/{$link}")->assertNotFound();
    // A new invite reuses the same row (UNIQUE pair).
    pair($sri, $dimas);
    $this->assertDatabaseCount('guardian_links', 1);
});

it('sends FCM data messages and drops dead tokens', function () {
    Cache::put('fcm_access_token', 'tok', 60); // the JWT exchange itself needs a real service account
    $file = tempnam(sys_get_temp_dir(), 'fcm');
    file_put_contents($file, json_encode([
        'project_id' => 'cekdulu-test', 'client_email' => 'push@cekdulu-test.iam.gserviceaccount.com',
        'private_key' => 'unused', 'token_uri' => 'https://oauth2.googleapis.com/token',
    ]));
    config(['services.fcm.credentials' => $file]);
    Http::fake(fn ($r) => $r['message']['token'] === 'dead-token'
        ? Http::response(['error' => ['status' => 'NOT_FOUND']], 404)
        : Http::response(['name' => 'ok']));

    $sri = User::factory()->create(['name' => 'Sri']);
    $dimas = User::factory()->create();
    pair($sri, $dimas);
    $device = (string) Str::uuid();
    as_($dimas)->withHeader('X-Device-Id', $device)
        ->putJson('/api/v1/devices/fcm-token', ['device_id' => $device, 'fcm_token' => 'live-token'])->assertNoContent();
    DeviceToken::create(['user_id' => $dimas->id, 'device_id' => (string) Str::uuid(), 'fcm_token' => 'dead-token']);

    alert($sri)->assertJsonPath('data.dispatched', true);

    expect(GuardianAlertRecipient::first()->push_status)->toBe('sent');
    $this->assertDatabaseHas('device_tokens', ['fcm_token' => 'live-token']);
    $this->assertDatabaseMissing('device_tokens', ['fcm_token' => 'dead-token']);
    Http::assertSent(fn ($r) => str_contains($r->url(), 'projects/cekdulu-test/messages:send')
        && $r['message']['data']['type'] === 'guardian_alert'
        && $r['message']['data']['alert_id'] === (string) GuardianAlert::first()->id);
    unlink($file);
});

it('logging out stops pushes to this device', function () {
    $user = User::factory()->create();
    $device = (string) Str::uuid();
    $token = $user->createToken($device)->plainTextToken;
    $this->withToken($token)->withHeader('X-Device-Id', $device)
        ->putJson('/api/v1/devices/fcm-token', ['device_id' => $device, 'fcm_token' => 'phone-token'])->assertNoContent();
    DeviceToken::create(['user_id' => $user->id, 'device_id' => (string) Str::uuid(), 'fcm_token' => 'tablet-token']);

    $this->withToken($token)->withHeader('X-Device-Id', $device)->postJson('/api/v1/auth/logout')->assertNoContent();

    $this->assertDatabaseMissing('device_tokens', ['fcm_token' => 'phone-token']);
    $this->assertDatabaseHas('device_tokens', ['fcm_token' => 'tablet-token']); // other devices keep theirs
});
