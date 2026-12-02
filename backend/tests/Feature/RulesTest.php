<?php

use App\Models\LicensedLender;
use App\Models\RiskSignal;
use App\Models\RulesVersion;
use App\Services\Rules\LenderImporter;
use App\Services\Rules\RulesPack;
use App\Services\Rules\RulesPackBuilder;
use Database\Seeders\ReferenceDataSeeder;
use Database\Seeders\RulesSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Illuminate\Validation\ValidationException;

uses(RefreshDatabase::class);

beforeEach(function () {
    $this->seed([ReferenceDataSeeder::class, RulesSeeder::class]);
});

it('seeds signals, combos and the OJK lenders, then publishes one version', function () {
    $base = app(RulesPack::class)->base();
    expect(RiskSignal::count())->toBe(count($base['signals']) + count($base['combos']))
        ->and(LicensedLender::where('is_active', true)->count())->toBe(94);

    // Same content as the base file; modus lists may come back in another order.
    $sorted = fn (array $rows) => array_map(fn ($r) => ['modus' => collect($r['modus'])->sort()->values()->all()] + $r, $rows);
    $pack = json_decode(RulesVersion::latestPublished()->pack_json, true);
    expect($sorted($pack['signals']))->toEqual($sorted($base['signals']))
        ->and($sorted($pack['combos']))->toEqual($sorted($base['combos']))
        ->and($pack['lenders']['items'])->toHaveCount(94)
        ->and($pack['lenders']['source_date'])->toBe('2026-08-14');
});

it('serves the version and the pack with an ETag and 304', function () {
    $v = $this->getJson('/api/v1/rules/version')->assertOk()->json('data');
    $res = $this->get('/api/v1/rules/pack')->assertOk()->assertHeader('ETag', "\"{$v['checksum']}\"");

    expect($res->json('version'))->toBe($v['version'])
        ->and($res->json('signals'))->not->toBeEmpty();
    $this->get('/api/v1/rules/pack', ['If-None-Match' => "\"{$v['checksum']}\""])->assertStatus(304);
});

it('publishes a new version only when the content changes', function () {
    $builder = app(RulesPackBuilder::class);
    $first = RulesVersion::latestPublished();
    expect($builder->publish()->id)->toBe($first->id);

    RiskSignal::where('code', 'APK_OVERLAY')->update(['weight' => 0.35]);
    $second = $builder->publish(summary: 'Bobot APK_OVERLAY 0.30 → 0.35');
    expect($second->id)->not->toBe($first->id)
        ->and(collect(json_decode($second->pack_json, true)['signals'])->firstWhere('code', 'APK_OVERLAY')['weight'])->toBe(0.35);

    // Server checks use the new pack right away.
    expect(app(RulesPack::class)->all()['version'])->toBe($second->version);
});

it('drops disabled signals from the pack', function () {
    RiskSignal::where('code', 'APK_BOOT')->update(['is_active' => false]);
    $pack = json_decode(app(RulesPackBuilder::class)->publish()->pack_json, true);

    expect(collect($pack['signals'])->pluck('code'))->not->toContain('APK_BOOT');
});

it('imports a new lender CSV and deactivates lenders missing from it', function () {
    $csv = tempnam(sys_get_temp_dir(), 'ojk');
    file_put_contents($csv, "platform,company,website\nAdaKami,PT Pembiayaan Digital Indonesia,https://adakami.id\nPinjamBaru,PT Baru,\n");

    $import = app(LenderImporter::class)->import($csv, 'ojk.csv', Carbon::parse('2026-11-30'));

    expect($import->rows_imported)->toBe(2)
        ->and(LicensedLender::where('is_active', true)->pluck('name')->sort()->values()->all())->toBe(['AdaKami', 'PinjamBaru'])
        ->and(json_decode(RulesVersion::latestPublished()->pack_json, true)['lenders']['source_date'])->toBe('2026-11-30');
});

it('rejects a CSV without a platform column', function () {
    $csv = tempnam(sys_get_temp_dir(), 'ojk');
    file_put_contents($csv, "nama,perusahaan\nA,B\n");

    app(LenderImporter::class)->import($csv, 'x.csv', now());
})->throws(ValidationException::class);
