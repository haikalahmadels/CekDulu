<?php

namespace App\Clients\VirusTotal;

/** Offline stand-in: knows only the EICAR test file. */
class FakeVirusTotalClient implements VirusTotalClient
{
    public const EICAR_SHA256 = '275a021bbfb6489e54d471899f7db9d1663fc695ec2fe2a2c4538aabf651fd0f';

    public function fileStats(string $sha256): ?array
    {
        return $sha256 === self::EICAR_SHA256 ? ['malicious' => 60, 'suspicious' => 0] : null;
    }
}
