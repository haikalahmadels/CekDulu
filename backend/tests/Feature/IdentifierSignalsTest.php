<?php

use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;

uses(RefreshDatabase::class);

beforeEach(fn () => $this->seed(DatabaseSeeder::class));

function idResult(array $identifier): array
{
    return test()->postJson('/api/v1/signals/batch', ['identifiers' => [['ref' => 'x'] + $identifier]])
        ->assertOk()->json('data.results.0');
}

it('reports a verified account with an override signal and masked value', function () {
    $r = idResult(['type' => 'bank_account', 'value' => '999-000-1234', 'institution_code' => '014']);

    expect($r['signals'][0]['code'])->toBe('ID_VERIFIED_REPORTED')
        ->and($r['identifier_info']['masked'])->toBe('999****234')
        ->and($r['identifier_info']['status'])->toBe('verified')
        ->and($r['identifier_info']['top_modus'])->toBe('MOD_JUAL_BELI')
        ->and(json_encode($r))->not->toContain('9990001234');
});

it('maps report counts and review states to signals', function (array $id, ?string $code) {
    $codes = array_column(idResult($id)['signals'], 'code');
    expect($codes)->toBe($code ? [$code] : []);
})->with([
    '2 reporters' => [['type' => 'bank_account', 'value' => '999901000123456', 'institution_code' => '002'], 'ID_REPORTED_2'],
    '1 reporter' => [['type' => 'phone', 'value' => '+6289990001111'], 'ID_REPORTED_1'],
    'under review' => [['type' => 'phone', 'value' => '089990002222'], 'ID_UNDER_REVIEW'],
    'cleared' => [['type' => 'ewallet', 'value' => '089990003333', 'institution_code' => 'EW_DANA'], null],
    'never reported' => [['type' => 'phone', 'value' => '081200001111'], null],
]);

it('says "none" for unknown numbers and offers official checkers', function () {
    $info = idResult(['type' => 'phone', 'value' => '081200001111'])['identifier_info'];

    expect($info['status'])->toBe('none')
        ->and(array_column($info['external_checks'], 'name'))->toContain('AduanNomor.id (Komdigi)');
});

it('flags foreign phone numbers', function () {
    expect(array_column(idResult(['type' => 'phone', 'value' => '+1 415 555 0100'])['signals'], 'code'))
        ->toBe(['PHONE_FOREIGN']);
});

it('marks numbers that cannot be normalized as invalid', function () {
    expect(idResult(['type' => 'bank_account', 'value' => '123', 'institution_code' => '014'])['status'])->toBe('invalid');
});

it('requires a known institution for accounts', function () {
    $this->postJson('/api/v1/signals/batch', ['identifiers' => [['ref' => 'x', 'type' => 'bank_account', 'value' => '1234567890']]])
        ->assertStatus(422);
    $this->postJson('/api/v1/signals/batch', ['identifiers' => [['ref' => 'x', 'type' => 'bank_account', 'value' => '1234567890', 'institution_code' => '999']]])
        ->assertStatus(422);
});
