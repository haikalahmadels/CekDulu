<?php

namespace App\Services\Signals;

use App\Clients\VirusTotal\VirusTotalClient;
use App\Enums\SignalCode;
use Illuminate\Support\Facades\Cache;
use Throwable;

/** APK reputation by SHA-256 only (PRD F-03 AC4). */
class HashSignalService
{
    private const CACHE_SECONDS = 24 * 3600;

    public function __construct(private readonly VirusTotalClient $virusTotal) {}

    public function check(string $sha256): array
    {
        $sha256 = strtolower($sha256);
        $key = "vt:{$sha256}";
        // Stored as JSON: the cache refuses to unserialize objects, and JSON keeps {} vs [] intact.
        if ($hit = Cache::get($key)) {
            return ['cached' => true] + (array) json_decode($hit);
        }

        try {
            $stats = $this->virusTotal->fileStats($sha256);
        } catch (Throwable) {
            return [
                'kind' => 'apk_hash', 'status' => 'failed', 'cached' => false, 'signals' => [],
                'sources' => (object) ['virustotal' => 'failed'],
                'hash_info' => ['found' => false, 'malicious_count' => null, 'suspicious_count' => null],
            ];
        }

        $signals = [];
        $malicious = $stats['malicious'] ?? 0;
        if ($malicious >= 3) {
            $signals[] = SignalCode::ApkVtMalicious->signal(['malicious_count' => $malicious]);
        } elseif ($malicious >= 1) {
            $signals[] = SignalCode::ApkVtFlagged->signal(['malicious_count' => $malicious]);
        }

        $result = [
            'kind' => 'apk_hash',
            'status' => 'ok',
            'signals' => $signals,
            'sources' => (object) ['virustotal' => $stats === null ? 'not_found' : 'ok'],
            'hash_info' => [
                'found' => $stats !== null,
                'malicious_count' => $stats['malicious'] ?? null,
                'suspicious_count' => $stats['suspicious'] ?? null,
            ],
        ];
        Cache::put($key, json_encode($result), self::CACHE_SECONDS);

        return ['cached' => false] + $result;
    }
}
