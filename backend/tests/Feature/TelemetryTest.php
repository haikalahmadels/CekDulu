<?php

use App\Filament\Widgets\ChecksByType;
use App\Filament\Widgets\ChecksChart;
use App\Models\User;
use Filament\Facades\Filament;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Livewire\Livewire;

uses(RefreshDatabase::class);

function telemetryEvent(array $over = []): array
{
    return $over + ['day' => now()->toDateString(), 'scan_type' => 'apk', 'level' => 'danger',
        'confidence' => 'medium', 'offline' => false, 'modus_codes' => ['MOD_APK_UNDANGAN']];
}

it('adds anonymous events to daily counts', function () {
    $this->postJson('/api/v1/telemetry/events', ['events' => [telemetryEvent(), telemetryEvent(), telemetryEvent(['level' => 'safe', 'modus_codes' => []])]])
        ->assertStatus(202)->assertJsonPath('data.accepted', 3);
    $this->postJson('/api/v1/telemetry/events', ['events' => [telemetryEvent()]])->assertStatus(202);

    expect(DB::table('telemetry_daily')->where('level', 'danger')->value('count'))->toBe(3)
        ->and(DB::table('telemetry_daily')->count())->toBe(2)
        ->and(DB::table('telemetry_modus_daily')->value('count'))->toBe(3);
});

it('refuses old days, unknown values and oversized batches', function () {
    $this->postJson('/api/v1/telemetry/events', ['events' => [telemetryEvent(['day' => now()->subDays(9)->toDateString()])]])->assertStatus(422);
    $this->postJson('/api/v1/telemetry/events', ['events' => [telemetryEvent(['scan_type' => 'email'])]])->assertStatus(422);
    $this->postJson('/api/v1/telemetry/events', ['events' => [telemetryEvent(['modus_codes' => ['081234567890']])]])->assertStatus(422);
    $this->postJson('/api/v1/telemetry/events', ['events' => array_fill(0, 51, telemetryEvent())])->assertStatus(422);
    // Extra fields are never stored: the tables have no place for them.
    $this->postJson('/api/v1/telemetry/events', ['events' => [telemetryEvent(['url' => 'https://x.test'])]])->assertStatus(202);
    expect(DB::table('telemetry_daily')->count())->toBe(1);
});

it('shows check volume on the admin dashboard', function () {
    $this->postJson('/api/v1/telemetry/events', ['events' => [telemetryEvent(), telemetryEvent(['scan_type' => 'link', 'level' => 'safe'])]]);
    Filament::setCurrentPanel('admin');
    $this->actingAs(User::factory()->create(['role' => 'admin']), 'web');
    Livewire::test(ChecksByType::class)->assertSee('File APK (30 hari)')->assertSee('1 berbahaya');
    Livewire::test(ChecksChart::class)->assertOk();
});
