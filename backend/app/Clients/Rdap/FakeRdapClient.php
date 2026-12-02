<?php

namespace App\Clients\Rdap;

use Carbon\CarbonImmutable;

/** Offline stand-in: domains containing "baru" are 3 days old, the rest unknown. */
class FakeRdapClient implements RdapClient
{
    public function registeredAt(string $domain): ?CarbonImmutable
    {
        return str_contains($domain, 'baru') ? CarbonImmutable::now()->subDays(3) : null;
    }
}
