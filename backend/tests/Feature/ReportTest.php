<?php

use App\Models\Identifier;
use App\Models\User;
use Database\Seeders\ReferenceDataSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;

uses(RefreshDatabase::class);

beforeEach(function () {
    $this->seed(ReferenceDataSeeder::class);
    Storage::fake('local');
});

function reporter(): User
{
    return User::factory()->canReport()->create();
}

function submitReport(User $user, array $overrides = [])
{
    return test()->actingAs($user, 'sanctum')->post('/api/v1/reports', $overrides + [
        'identifier_type' => 'bank_account',
        'identifier_value' => '123-456-7890',
        'institution_code' => '014',
        'modus_code' => 'MOD_JUAL_BELI',
        'chronology' => 'Saya transfer DP untuk HP bekas, lalu penjual memblokir saya.',
    ], ['Accept' => 'application/json']);
}

it('creates the identifier on the first report and marks it reported', function () {
    submitReport(reporter())->assertCreated()
        ->assertJsonPath('data.identifier.masked', '123****890')
        ->assertJsonPath('data.identifier.status', 'reported')
        ->assertJsonPath('data.status_label', 'Menunggu peninjauan');

    expect(Identifier::first())->reporter_count->toBe(1);
});

it('verifies automatically at three different reporters', function () {
    submitReport(reporter());
    submitReport(reporter());
    expect(Identifier::first()->status->value)->toBe('reported');

    submitReport(reporter())->assertJsonPath('data.status_label', 'Terverifikasi');
    expect(Identifier::first())
        ->status->value->toBe('verified')
        ->verified_at->not->toBeNull();
});

it('enforces account age, duplicates and the daily limit in that order', function () {
    submitReport(User::factory()->create())
        ->assertStatus(403)->assertJsonPath('error.code', 'ACCOUNT_TOO_NEW')
        ->assertJsonStructure(['error' => ['details' => ['can_report_at']]]);

    $user = reporter();
    submitReport($user)->assertCreated();
    submitReport($user)->assertStatus(409)->assertJsonPath('error.code', 'DUPLICATE_REPORT');

    foreach (['1111111111', '2222222222', '3333333333', '4444444444'] as $n) {
        submitReport($user, ['identifier_value' => $n])->assertCreated();
    }
    submitReport($user, ['identifier_value' => '5555555555'])
        ->assertStatus(429)->assertJsonPath('error.code', 'DAILY_REPORT_LIMIT');
});

it('validates numbers against the bank and needs a real modus', function () {
    submitReport(reporter(), ['identifier_value' => '12345'])->assertStatus(422)
        ->assertJsonValidationErrors(['identifier_value'], 'error.details.fields');
    submitReport(reporter(), ['modus_code' => 'NOPE', 'chronology' => 'pendek'])->assertStatus(422)
        ->assertJsonValidationErrors(['modus_code', 'chronology'], 'error.details.fields');
});

it('stores evidence privately, only with consent, without EXIF', function () {
    $photo = UploadedFile::fake()->image('bukti.jpg', 400, 300);

    submitReport(reporter(), ['evidence' => [$photo]])->assertStatus(422)
        ->assertJsonValidationErrors(['evidence_consent'], 'error.details.fields');

    submitReport(reporter(), ['evidence' => [$photo], 'evidence_consent' => '1'])
        ->assertCreated()->assertJsonPath('data.evidence_count', 1);

    $path = Storage::disk('local')->allFiles('evidence/report')[0];
    expect($path)->toMatch('#^evidence/report/\d+/[0-9a-f-]{36}\.jpg$#')
        ->and(@exif_read_data(Storage::disk('local')->path($path)) ?: [])->not->toHaveKey('GPSLatitude');
});

it('lists my reports, hides others, and lets me withdraw a pending one', function () {
    $me = reporter();
    $uuid = submitReport($me)->json('data.uuid');
    $otherUuid = submitReport(reporter(), ['identifier_value' => '9876543210'])->json('data.uuid');

    $this->actingAs($me, 'sanctum')->getJson('/api/v1/reports/mine')
        ->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('meta.total', 1);
    $this->getJson("/api/v1/reports/{$otherUuid}")->assertNotFound();

    $this->deleteJson("/api/v1/reports/{$uuid}")->assertNoContent();
    expect(Identifier::where('value_masked', '123****890')->first()->status->value)->toBe('none');
});

it('does not let a reviewed report be withdrawn', function () {
    $me = reporter();
    $uuid = submitReport($me)->json('data.uuid');
    $me->reports()->update(['status' => 'accepted']);

    $this->actingAs($me, 'sanctum')->deleteJson("/api/v1/reports/{$uuid}")->assertStatus(422);
});

it('needs a login', function () {
    $this->postJson('/api/v1/reports', [])->assertStatus(401)->assertJsonPath('error.code', 'UNAUTHENTICATED');
});
