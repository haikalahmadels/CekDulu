<?php

use App\Models\User;
use Illuminate\Auth\Notifications\ResetPassword;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Notification;

uses(RefreshDatabase::class);

it('registers, returns a 30-day token and a fresh account cannot report yet', function () {
    $res = $this->postJson('/api/v1/auth/register', [
        'name' => 'Sri Wahyuni', 'email' => 'Sri@Example.com',
        'password' => 'rahasia123', 'password_confirmation' => 'rahasia123',
        'contact_phone' => '0812-3456-7890',
    ])->assertCreated();

    expect($res->json('data.token'))->toContain('|')
        ->and($res->json('data.user.email'))->toBe('sri@example.com')
        ->and($res->json('data.user.contact_phone'))->toBe('+6281234567890')
        ->and($res->json('data.user.can_report'))->toBeFalse()
        ->and($res->json('data.user.can_report_at'))->not->toBeNull();

    $this->withToken($res->json('data.token'))->getJson('/api/v1/auth/me')
        ->assertOk()->assertJsonPath('data.name', 'Sri Wahyuni');
});

it('rejects weak passwords and duplicate emails', function () {
    User::factory()->create(['email' => 'a@b.test']);
    $this->postJson('/api/v1/auth/register', ['name' => 'A', 'email' => 'a@b.test', 'password' => 'abcdefgh', 'password_confirmation' => 'abcdefgh'])
        ->assertStatus(422)
        ->assertJsonValidationErrors(['name', 'email', 'password'], 'error.details.fields');
});

it('logs in with the right password only, and blocks inactive accounts', function () {
    $user = User::factory()->create(['email' => 'x@y.test', 'password' => 'rahasia123']);

    $this->postJson('/api/v1/auth/login', ['email' => 'x@y.test', 'password' => 'salah1234'])
        ->assertStatus(401)->assertJsonPath('error.code', 'INVALID_CREDENTIALS');
    $this->postJson('/api/v1/auth/login', ['email' => 'X@Y.test', 'password' => 'rahasia123'])->assertOk();

    $user->forceFill(['is_active' => false])->save();
    $this->postJson('/api/v1/auth/login', ['email' => 'x@y.test', 'password' => 'rahasia123'])
        ->assertStatus(403)->assertJsonPath('error.code', 'ACCOUNT_INACTIVE');
});

it('logs out by revoking only the current token', function () {
    $user = User::factory()->create();
    $a = $user->createToken('a')->plainTextToken;
    $b = $user->createToken('b')->plainTextToken;

    $this->withToken($a)->postJson('/api/v1/auth/logout')->assertNoContent();
    expect($user->tokens()->count())->toBe(1);
    $this->app['auth']->forgetGuards();
    $this->withToken($b)->getJson('/api/v1/auth/me')->assertOk();
});

it('changes the password and signs out other devices', function () {
    $user = User::factory()->create(['password' => 'rahasia123']);
    $current = $user->createToken('here')->plainTextToken;
    $user->createToken('other');

    $this->withToken($current)->putJson('/api/v1/auth/password', [
        'current_password' => 'salah', 'password' => 'baru45678', 'password_confirmation' => 'baru45678',
    ])->assertStatus(422);
    $this->withToken($current)->putJson('/api/v1/auth/password', [
        'current_password' => 'rahasia123', 'password' => 'baru45678', 'password_confirmation' => 'baru45678',
    ])->assertNoContent();

    expect($user->tokens()->pluck('name')->all())->toBe(['here']);
});

it('resets a forgotten password without revealing whether the email exists', function () {
    Notification::fake();
    $user = User::factory()->create(['email' => 'lupa@y.test']);

    $this->postJson('/api/v1/auth/forgot-password', ['email' => 'tidakada@y.test'])->assertStatus(202);
    $this->postJson('/api/v1/auth/forgot-password', ['email' => 'lupa@y.test'])->assertStatus(202);

    $token = null;
    Notification::assertSentTo($user, ResetPassword::class, function ($n) use (&$token) {
        $token = $n->token;

        return true;
    });
    $this->postJson('/api/v1/auth/reset-password', [
        'email' => 'lupa@y.test', 'token' => 'salah', 'password' => 'baru45678', 'password_confirmation' => 'baru45678',
    ])->assertStatus(422);
    $this->postJson('/api/v1/auth/reset-password', [
        'email' => 'lupa@y.test', 'token' => $token, 'password' => 'baru45678', 'password_confirmation' => 'baru45678',
    ])->assertNoContent();
    $this->postJson('/api/v1/auth/login', ['email' => 'lupa@y.test', 'password' => 'baru45678'])->assertOk();
});
