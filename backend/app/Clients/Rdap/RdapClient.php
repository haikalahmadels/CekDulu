<?php

namespace App\Clients\Rdap;

use Carbon\CarbonImmutable;

interface RdapClient
{
    /**
     * @return CarbonImmutable|null registration date, null when the registry has no data
     *
     * @throws \RuntimeException when no registry answers
     */
    public function registeredAt(string $domain): ?CarbonImmutable;
}
