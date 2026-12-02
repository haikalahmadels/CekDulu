<?php

namespace App\Clients\SafeBrowsing;

use Illuminate\Support\Facades\Http;
use RuntimeException;

/** Safe Browsing Lookup API v4 (non-commercial use). */
class GoogleSafeBrowsingClient implements SafeBrowsingClient
{
    public function __construct(private readonly string $apiKey) {}

    public function lookup(array $urls): array
    {
        // Key in a header, not the URL, so it never lands in exception messages or logs.
        $response = Http::timeout(4)->withHeaders(['X-Goog-Api-Key' => $this->apiKey])->post(
            'https://safebrowsing.googleapis.com/v4/threatMatches:find',
            [
                'client' => ['clientId' => 'cekdulu', 'clientVersion' => '1.0'],
                'threatInfo' => [
                    'threatTypes' => ['MALWARE', 'SOCIAL_ENGINEERING', 'UNWANTED_SOFTWARE', 'POTENTIALLY_HARMFUL_APPLICATION'],
                    'platformTypes' => ['ANY_PLATFORM'],
                    'threatEntryTypes' => ['URL'],
                    'threatEntries' => array_map(fn (string $u) => ['url' => $u], $urls),
                ],
            ],
        );
        if (! $response->ok()) {
            throw new RuntimeException('safe browsing http '.$response->status());
        }

        return array_map(
            fn (array $m) => ['url' => $m['threat']['url'], 'threat' => $m['threatType']],
            $response->json('matches') ?? [],
        );
    }
}
