<?php

namespace App\Clients\VirusTotal;

interface VirusTotalClient
{
    /**
     * @return array{malicious: int, suspicious: int}|null null when VirusTotal has never seen the file
     *
     * @throws \RuntimeException when the service cannot answer (quota, outage)
     */
    public function fileStats(string $sha256): ?array;
}
