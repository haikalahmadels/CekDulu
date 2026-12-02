<?php

namespace App\Services\Push;

use App\Models\DeviceToken;
use App\Models\User;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;

/**
 * FCM HTTP v1 data messages (API.md §15). Without a service-account file
 * (FCM_CREDENTIALS) nothing is sent: guardians still get alerts by polling.
 */
class PushNotifier
{
    /** @return bool true when at least one device accepted the message */
    public function send(User $user, string $type, array $data, string $title, string $body): bool
    {
        $tokens = DeviceToken::where('user_id', $user->id)->get();
        $credentials = $this->credentials();
        if ($tokens->isEmpty() || $credentials === null) {
            Log::info('push skipped', ['type' => $type, 'user' => $user->id, 'devices' => $tokens->count()]);

            return false;
        }

        $url = "https://fcm.googleapis.com/v1/projects/{$credentials['project_id']}/messages:send";
        $payload = array_map('strval', $data + ['type' => $type, 'title' => $title, 'body' => $body]);
        $delivered = false;
        foreach ($tokens as $device) {
            $response = Http::withToken($this->accessToken($credentials))->timeout(10)->post($url, [
                'message' => ['token' => $device->fcm_token, 'android' => ['priority' => 'high'], 'data' => $payload],
            ]);
            if ($response->successful()) {
                $delivered = true;
            } elseif (in_array($response->json('error.status'), ['NOT_FOUND', 'UNREGISTERED'], true)) {
                $device->delete(); // the app was uninstalled or the token rotated
            } else {
                Log::warning('push failed', ['status' => $response->status(), 'type' => $type]);
            }
        }

        return $delivered;
    }

    private function credentials(): ?array
    {
        $path = config('services.fcm.credentials');
        if (! $path || ! is_file($path)) {
            return null;
        }

        return json_decode(file_get_contents($path), true);
    }

    /** OAuth token from a self-signed service-account JWT (RFC 7523), cached ~55 minutes. */
    private function accessToken(array $c): string
    {
        return Cache::remember('fcm_access_token', 3300, function () use ($c) {
            $b64 = fn (string $s) => rtrim(strtr(base64_encode($s), '+/', '-_'), '=');
            $now = time();
            $unsigned = $b64(json_encode(['alg' => 'RS256', 'typ' => 'JWT'])).'.'.$b64(json_encode([
                'iss' => $c['client_email'],
                'scope' => 'https://www.googleapis.com/auth/firebase.messaging',
                'aud' => $c['token_uri'],
                'iat' => $now,
                'exp' => $now + 3600,
            ]));
            openssl_sign($unsigned, $signature, $c['private_key'], OPENSSL_ALGO_SHA256);

            return Http::asForm()->post($c['token_uri'], [
                'grant_type' => 'urn:ietf:params:oauth:grant-type:jwt-bearer',
                'assertion' => $unsigned.'.'.$b64($signature),
            ])->throw()->json('access_token');
        });
    }
}
