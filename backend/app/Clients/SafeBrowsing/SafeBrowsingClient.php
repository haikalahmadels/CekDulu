<?php

namespace App\Clients\SafeBrowsing;

interface SafeBrowsingClient
{
    /**
     * @param  list<string>  $urls
     * @return list<array{url: string, threat: string}> matches only
     *
     * @throws \RuntimeException when the service cannot answer
     */
    public function lookup(array $urls): array;
}
