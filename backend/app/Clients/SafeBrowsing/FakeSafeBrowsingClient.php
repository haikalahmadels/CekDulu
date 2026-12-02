<?php

namespace App\Clients\SafeBrowsing;

/** Offline stand-in: flags Google's own test pages and anything with "malware-test". */
class FakeSafeBrowsingClient implements SafeBrowsingClient
{
    public function lookup(array $urls): array
    {
        return array_values(array_map(
            fn (string $u) => ['url' => $u, 'threat' => 'SOCIAL_ENGINEERING'],
            array_filter($urls, fn (string $u) => str_contains($u, 'testsafebrowsing.appspot.com') || str_contains($u, 'malware-test')),
        ));
    }
}
