<?php

namespace App\Clients\VirusTotal;

use Illuminate\Support\Facades\Http;
use RuntimeException;

/** VirusTotal API v3, hash lookup only — the APK itself is never uploaded. */
class HttpVirusTotalClient implements VirusTotalClient
{
    public function __construct(private readonly string $apiKey) {}

    public function fileStats(string $sha256): ?array
    {
        $response = Http::timeout(5)->withHeaders(['x-apikey' => $this->apiKey])
            ->get("https://www.virustotal.com/api/v3/files/{$sha256}");
        if ($response->status() === 404) {
            return null;
        }
        if (! $response->ok()) {
            throw new RuntimeException('virustotal http '.$response->status());
        }
        $stats = $response->json('data.attributes.last_analysis_stats') ?? [];

        return ['malicious' => (int) ($stats['malicious'] ?? 0), 'suspicious' => (int) ($stats['suspicious'] ?? 0)];
    }
}
