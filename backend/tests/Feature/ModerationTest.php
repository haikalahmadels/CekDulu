<?php

use App\Actions\Moderation\ReviewCase;
use App\Enums\DisputeStatus;
use App\Enums\IdentifierStatus;
use App\Enums\ReportStatus;
use App\Filament\Resources\Reports\Pages\ManageReports;
use App\Filament\Resources\RiskSignals\Pages\ManageRiskSignals;
use App\Filament\Widgets\ReviewStats;
use App\Models\AuditLog;
use App\Models\Identifier;
use App\Models\Report;
use App\Models\RiskSignal;
use App\Models\RulesVersion;
use App\Models\User;
use Database\Seeders\ReferenceDataSeeder;
use Database\Seeders\RulesSeeder;
use Filament\Facades\Filament;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Facades\URL;
use Livewire\Livewire;

uses(RefreshDatabase::class);

beforeEach(function () {
    $this->seed(ReferenceDataSeeder::class);
    Storage::fake('local');
    $this->moderator = User::factory()->create();
    $this->moderator->forceFill(['role' => 'moderator'])->save();
    Filament::setCurrentPanel('admin');
});

function reportNumber(string $phone, array $extra = []): Report
{
    $user = User::factory()->canReport()->create();
    test()->actingAs($user, 'sanctum')->post('/api/v1/reports', $extra + [
        'identifier_type' => 'phone', 'identifier_value' => $phone, 'modus_code' => 'MOD_OTP',
        'chronology' => 'Penelepon mengaku dari bank dan meminta kode OTP saya.',
    ], ['Accept' => 'application/json'])->assertCreated();

    return Report::latest('id')->first();
}

it('accepting and rejecting reports is audited and recomputes the number', function () {
    $report = reportNumber('081211110000');
    $review = app(ReviewCase::class);

    $review->report($report, ReportStatus::Rejected, $this->moderator, 'Tidak relevan');
    expect($report->fresh()->status)->toBe(ReportStatus::Rejected)
        ->and($report->fresh()->evidence_purge_at)->not->toBeNull()
        ->and(Identifier::first()->status)->toBe(IdentifierStatus::None)
        ->and(AuditLog::where('action', 'report.rejected')->exists())->toBeTrue();
});

it('accepting a dispute clears the number and archives its reports', function () {
    $report = reportNumber('081222220000');
    $this->actingAs(User::factory()->create(), 'sanctum')->postJson('/api/v1/disputes', [
        'identifier_type' => 'phone', 'identifier_value' => '081222220000',
        'reason' => 'Nomor ini milik saya dan tidak pernah dipakai menipu siapa pun.',
    ])->assertCreated();

    app(ReviewCase::class)->dispute($report->identifier->disputes()->first(), DisputeStatus::Accepted, $this->moderator);

    expect(Identifier::first()->status)->toBe(IdentifierStatus::Cleared)
        ->and($report->fresh()->status)->toBe(ReportStatus::Archived);
});

it('a moderator lock survives new reports until unlocked', function () {
    reportNumber('081233330000');
    $identifier = Identifier::first();
    app(ReviewCase::class)->lock($identifier, IdentifierStatus::Verified, $this->moderator);

    reportNumber('081233330000');
    expect($identifier->fresh()->status)->toBe(IdentifierStatus::Verified);

    app(ReviewCase::class)->unlock($identifier->fresh());
    expect($identifier->fresh()->status)->toBe(IdentifierStatus::Reported);
});

it('serves evidence only to staff through a valid signed link, and audits it', function () {
    $report = reportNumber('081244440000', ['evidence' => [UploadedFile::fake()->image('a.jpg')], 'evidence_consent' => '1']);
    $evidence = $report->evidences()->first();
    $url = URL::temporarySignedRoute('evidence.show', now()->addMinutes(5), ['evidence' => $evidence->id]);

    expect($this->get($url)->status())->toBeIn([302, 403]); // guest: never the file
    $this->actingAs(User::factory()->create())->get($url)->assertForbidden(); // plain user
    $this->actingAs($this->moderator)->get("/admin/evidence/{$evidence->id}")->assertForbidden(); // unsigned
    $this->actingAs($this->moderator)->get($url)->assertOk();
    expect(AuditLog::where('action', 'evidence.viewed')->count())->toBe(1);
});

it('lets staff into the panel but not regular users', function () {
    $this->actingAs(User::factory()->create())->get('/admin')->assertForbidden();
    $this->actingAs($this->moderator)->get('/admin')->assertOk();
    $this->actingAs($this->moderator)->get('/admin/reports')->assertOk();
});

it('keeps moderators out of rules and user management', function () {
    $this->actingAs($this->moderator, 'web');
    $this->get('/admin/risk-signals')->assertForbidden();
    $this->get('/admin/users')->assertForbidden();
});

it('moderators accept reports from the queue', function () {
    $report = reportNumber('081255550000');
    $this->actingAs($this->moderator, 'web');

    Livewire::test(ManageReports::class)
        ->assertCanSeeTableRecords([$report])
        ->callTableAction('accept', $report, data: ['note' => 'Bukti cukup']);

    expect($report->fresh()->status)->toBe(ReportStatus::Accepted);
});

it('revealing a number writes an audit entry', function () {
    $report = reportNumber('081266660000');
    $this->actingAs($this->moderator, 'web');

    // The modal renders in its own Livewire component; opening it must leave an audit entry.
    Livewire::test(ManageReports::class)->mountTableAction('reveal', $report)->assertHasNoErrors();

    expect(AuditLog::where('action', 'identifier.revealed')->where('actor_id', $this->moderator->id)->exists())->toBeTrue();
});

it('admins edit a signal weight and a new rules version is published', function () {
    $this->seed(RulesSeeder::class);
    $admin = User::factory()->create();
    $admin->forceFill(['role' => 'admin'])->save();
    $signal = RiskSignal::where('code', 'APK_OVERLAY')->first();
    $before = RulesVersion::count();

    $this->actingAs($admin, 'web');
    Livewire::test(ManageRiskSignals::class)
        ->callTableAction('edit', $signal, data: ['weight' => 0.35]);

    expect(RulesVersion::count())->toBe($before + 1)
        ->and(AuditLog::where('action', 'rule.updated')->exists())->toBeTrue();
});

it('shows review turnaround in minutes under an hour, else hours', function () {
    $report = reportNumber('081255550000');
    $this->actingAs($this->moderator, 'web');

    $report->forceFill(['reviewed_at' => $report->created_at->copy()->addMinutes(12)])->save();
    Livewire::test(ReviewStats::class)->assertSee('12 menit');

    $report->forceFill(['reviewed_at' => $report->created_at->copy()->addMinutes(150)])->save();
    Livewire::test(ReviewStats::class)->assertSee('2,5 jam');
});
