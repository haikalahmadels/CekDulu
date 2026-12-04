<?php

namespace App\Http\Controllers\Api\V1;

use App\Actions\Reports\RecomputeIdentifierStatus;
use App\Exceptions\ApiException;
use App\Http\Controllers\Controller;
use App\Http\Requests\Api\V1\RegisterRequest;
use App\Http\Resources\V1\UserResource;
use App\Models\DeviceToken;
use App\Models\User;
use App\Services\Identifier\IdentifierNormalizer;
use Illuminate\Auth\Events\PasswordReset;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Password;
use Illuminate\Validation\Rules\Password as PasswordRule;
use Illuminate\Validation\ValidationException;

/** API.md §9. Mobile clients use Sanctum personal access tokens (30 days). */
class AuthController extends Controller
{
    private const TOKEN_DAYS = 30;

    public function register(RegisterRequest $request): JsonResponse
    {
        $user = User::create([
            'name' => $request->string('name')->trim(),
            'email' => strtolower($request->string('email')),
            'password' => $request->input('password'),
            'contact_phone_encrypted' => $this->phone($request->input('contact_phone')),
        ]);

        return $this->tokenResponse($request, $user, 201);
    }

    public function login(Request $request): JsonResponse
    {
        $data = $request->validate(['email' => ['required', 'email'], 'password' => ['required', 'string']]);
        $user = User::where('email', strtolower($data['email']))->first();
        if (! $user || ! Hash::check($data['password'], $user->password)) {
            throw new ApiException(401, 'INVALID_CREDENTIALS', 'Email atau kata sandi salah.');
        }
        if (! $user->is_active) {
            throw new ApiException(403, 'ACCOUNT_INACTIVE', 'Akun Anda dinonaktifkan. Hubungi admin CekDulu.');
        }
        $user->forceFill(['last_login_at' => now()])->save();

        return $this->tokenResponse($request, $user, 200);
    }

    public function logout(Request $request): Response
    {
        // API.md §10: this device stops getting the account's pushes (a shared phone
        // signing in as someone else must not see the previous owner's alerts).
        DeviceToken::where('user_id', $request->user()->id)
            ->where('device_id', (string) $request->header('X-Device-Id'))->delete();
        $request->user()->currentAccessToken()->delete();

        return response()->noContent();
    }

    public function me(Request $request): UserResource
    {
        return new UserResource($request->user());
    }

    public function update(Request $request): UserResource
    {
        $data = $request->validate([
            'name' => ['sometimes', 'string', 'min:2', 'max:100'],
            'contact_phone' => ['sometimes', 'nullable', 'string', 'max:30'],
        ]);
        $user = $request->user();
        if (array_key_exists('name', $data)) {
            $user->name = trim($data['name']);
        }
        if (array_key_exists('contact_phone', $data)) {
            $user->contact_phone_encrypted = $this->phone($data['contact_phone']);
        }
        $user->save();

        return new UserResource($user);
    }

    public function password(Request $request): Response
    {
        $data = $request->validate([
            'current_password' => ['required', 'current_password:sanctum'],
            'password' => ['required', 'confirmed', PasswordRule::min(8)->letters()->numbers()],
        ], ['current_password.current_password' => 'Kata sandi saat ini salah.']);
        $user = $request->user();
        $user->update(['password' => $data['password']]);
        // Sign out every other device.
        $user->tokens()->where('id', '!=', $user->currentAccessToken()->id)->delete();

        return response()->noContent();
    }

    /** PRD F-12 AC5 / ERD §6.1: delete the account and everything tied to it. */
    public function destroy(Request $request, RecomputeIdentifierStatus $recompute): Response
    {
        $request->validate([
            'password' => ['required', 'current_password:sanctum'],
            'confirmation' => ['required', 'in:HAPUS'],
        ], [
            'password.current_password' => 'Kata sandi salah.',
            'confirmation.in' => 'Ketik HAPUS untuk mengonfirmasi.',
        ]);
        $user = $request->user();
        $affected = $user->reports()->pluck('identifier_id')->merge($user->disputes()->pluck('identifier_id'))->unique();

        DB::transaction(function () use ($user) {
            // Through Eloquent so evidence files are removed too.
            $user->reports->each->delete();
            $user->disputes->each->delete();
            $user->tokens()->delete();
            $user->delete();
        });
        $affected->each(fn (int $id) => $recompute($id));

        return response()->noContent();
    }

    public function forgot(Request $request): JsonResponse
    {
        $request->validate(['email' => ['required', 'email']]);
        Password::sendResetLink(['email' => strtolower($request->input('email'))]);

        // Same answer either way: do not reveal whether the email is registered.
        return response()->json(['data' => ['message' => 'Jika email terdaftar, tautan reset telah dikirim.']], 202);
    }

    public function reset(Request $request): Response
    {
        $data = $request->validate([
            'email' => ['required', 'email'],
            'token' => ['required', 'string'],
            'password' => ['required', 'confirmed', PasswordRule::min(8)->letters()->numbers()],
        ]);
        $status = Password::reset(
            ['email' => strtolower($data['email'])] + $data,
            function (User $user, string $password) {
                $user->forceFill(['password' => $password])->save();
                $user->tokens()->delete();
                event(new PasswordReset($user));
            },
        );
        if ($status !== Password::PASSWORD_RESET) {
            throw ValidationException::withMessages(['token' => 'Kode reset tidak valid atau sudah kedaluwarsa.']);
        }

        return response()->noContent();
    }

    private function tokenResponse(Request $request, User $user, int $status): JsonResponse
    {
        $expires = now()->addDays(self::TOKEN_DAYS);
        $device = substr((string) $request->header('X-Device-Id', 'device'), 0, 64);
        $token = $user->createToken($device ?: 'device', ['*'], $expires);

        return response()->json(['data' => [
            'token' => $token->plainTextToken,
            'token_expires_at' => $expires->toIso8601ZuluString(),
            'user' => new UserResource($user->fresh()),
        ]], $status);
    }

    private function phone(?string $value): ?string
    {
        if (blank($value)) {
            return null;
        }
        $phone = IdentifierNormalizer::phone($value);
        if ($phone === null) {
            throw ValidationException::withMessages(['contact_phone' => 'Nomor HP tidak valid.']);
        }

        return $phone;
    }
}
