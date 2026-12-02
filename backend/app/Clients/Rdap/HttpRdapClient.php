<?php

namespace App\Clients\Rdap;

use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\Http;
use RuntimeException;

/** Domain age via the rdap.org bootstrap (redirects to the TLD's registry). */
class HttpRdapClient implements RdapClient
{
    public function registeredAt(string $domain): ?CarbonImmutable
    {
        $response = Http::timeout(4)->accept('application/rdap+json')
            ->get('https://rdap.org/domain/'.rawurlencode($domain));
        if ($response->status() === 404) {
            return null;
        }
        if (! $response->ok()) {
            throw new RuntimeException('rdap http '.$response->status());
        }
        foreach ($response->json('events') ?? [] as $event) {
            if (($event['eventAction'] ?? '') === 'registration' && isset($event['eventDate'])) {
                return CarbonImmutable::parse($event['eventDate']);
            }
        }

        return null;
    }
}
