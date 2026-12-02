<?php

use App\Models\Identifier;
use App\Models\Report;
use App\Models\User;
use Database\Seeders\ReferenceDataSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;

uses(RefreshDatabase::class);

it('deletes the account, its reports and evidence files, and recomputes numbers', function () {
    $this->seed(ReferenceDataSeeder::class);
    Storage::fake('local');
    $user = User::factory()->canReport()->create(['password' => 'rahasia123']);
    $token = $user->createToken('d')->plainTextToken;
    $this->withToken($token)->post('/api/v1/reports', [
        'identifier_type' => 'phone', 'identifier_value' => '081233334444', 'modus_code' => 'MOD_OTP',
        'chronology' => 'Penelepon mengaku dari bank dan meminta OTP.',
        'evidence' => [UploadedFile::fake()->image('a.png')], 'evidence_consent' => '1',
    ], ['Accept' => 'application/json'])->assertCreated();
    expect(Storage::disk('local')->allFiles())->toHaveCount(1);

    $this->withToken($token)->deleteJson('/api/v1/auth/me', ['password' => 'rahasia123', 'confirmation' => 'hapus'])
        ->assertStatus(422);
    $this->withToken($token)->deleteJson('/api/v1/auth/me', ['password' => 'rahasia123', 'confirmation' => 'HAPUS'])
        ->assertNoContent();

    expect(User::find($user->id))->toBeNull()
        ->and(Report::count())->toBe(0)
        ->and(Storage::disk('local')->allFiles())->toBeEmpty()
        ->and(Identifier::first()->status->value)->toBe('none');
});
