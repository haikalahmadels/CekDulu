<?php

use App\Models\Identifier;
use App\Models\User;
use Database\Seeders\ReferenceDataSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;

uses(RefreshDatabase::class);

beforeEach(fn () => $this->seed(ReferenceDataSeeder::class));

function reportPhone(string $phone): void
{
    test()->actingAs(User::factory()->canReport()->create(), 'sanctum')
        ->postJson('/api/v1/reports', [
            'identifier_type' => 'phone', 'identifier_value' => $phone,
            'modus_code' => 'MOD_OTP', 'chronology' => 'Orang ini meminta kode OTP saya lewat telepon.',
        ])->assertCreated();
}

function dispute(string $phone)
{
    return test()->actingAs(User::factory()->create(), 'sanctum')->postJson('/api/v1/disputes', [
        'identifier_type' => 'phone', 'identifier_value' => $phone,
        'reason' => 'Nomor ini milik saya sejak 2019 dan tidak pernah dipakai menipu.',
    ]);
}

it('puts a reported number under review and blocks auto-verification', function () {
    reportPhone('081211112222');
    dispute('0812-1111-2222')->assertCreated()
        ->assertJsonPath('data.status_label', 'Sedang ditinjau')
        ->assertJsonPath('data.identifier.status', 'under_review');

    reportPhone('081211112222');
    reportPhone('081211112222');
    expect(Identifier::first()->status->value)->toBe('under_review');
});

it('allows one pending dispute per number', function () {
    reportPhone('081211112222');
    dispute('081211112222')->assertCreated();
    dispute('081211112222')->assertStatus(409)->assertJsonPath('error.code', 'DISPUTE_ALREADY_PENDING');
});

it('refuses disputes for numbers nobody reported', function () {
    dispute('081299998888')->assertNotFound()->assertJsonPath('error.message', 'Nomor ini belum pernah dilaporkan.');
    expect(Identifier::count())->toBe(0); // a dispute never creates an identifier
});
