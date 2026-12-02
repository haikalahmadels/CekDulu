<?php

namespace App\Services\Signals;

use App\Clients\Rdap\RdapClient;
use App\Clients\SafeBrowsing\SafeBrowsingClient;
use App\Enums\SignalCode;
use App\Services\Link\DomainInspector;
use App\Services\Link\SafeUrlFetcher;
use Illuminate\Support\Facades\Cache;
use Throwable;

/** Checks one link and returns signals, never a score (ARCHITECTURE §7.3, ADR-002). */
class LinkSignalService
{
    private const CACHE_SECONDS = 6 * 3600;

    public function __construct(
        private readonly SafeUrlFetcher $fetcher,
        private readonly DomainInspector $inspector,
        private readonly SafeBrowsingClient $safeBrowsing,
        private readonly RdapClient $rdap,
    ) {}

    /** Adds a scheme when missing and converts the host to ASCII; null when not a web link. */
    public static function normalize(string $url): ?string
    {
        $url = trim($url);
        if (! preg_match('#^[a-z][a-z0-9+.\-]*://#i', $url)) {
            $url = 'http://'.$url;
        }
        $parts = parse_url($url);
        if ($parts === false || ! in_array(strtolower($parts['scheme'] ?? ''), ['http', 'https'], true) || empty($parts['host'])) {
            return null;
        }
        $host = $parts['host'];
        if (! filter_var(trim($host, '[]'), FILTER_VALIDATE_IP)) {
            $ascii = idn_to_ascii($host, IDNA_DEFAULT, INTL_IDNA_VARIANT_UTS46);
            if ($ascii === false) {
                return null;
            }
            $url = preg_replace('#^([a-z][a-z0-9+.\-]*://(?:[^@/]*@)?)'.preg_quote($host, '#').'#i', '${1}'.strtolower($ascii), $url, 1);
        }

        return $url;
    }

    public function check(string $url): array
    {
        $normalized = self::normalize($url);
        if ($normalized === null) {
            return ['kind' => 'url', 'status' => 'invalid', 'cached' => false, 'signals' => [], 'sources' => (object) []];
        }

        $key = 'link:'.hash('sha256', $normalized);
        // Stored as JSON: the cache refuses to unserialize objects, and JSON keeps {} vs [] intact.
        if ($hit = Cache::get($key)) {
            return ['cached' => true] + (array) json_decode($hit);
        }
        $result = $this->run($normalized);
        // Only complete answers are cached, so a brief outage does not stick for 6 hours.
        if ($result['status'] === 'ok') {
            Cache::put($key, json_encode($result), self::CACHE_SECONDS);
        }

        return ['cached' => false] + $result;
    }

    private function run(string $url): array
    {
        $fetch = $this->fetcher->fetch($url);
        $final = $fetch['final_url'];
        $finalHost = strtolower(parse_url($final, PHP_URL_HOST) ?? '');
        $sources = ['fetch' => $fetch['reachable'] ? 'ok' : 'failed', 'domain_inspector' => 'ok'];

        if ($fetch['blocked']) {
            // Points at an internal address: report it as an IP-host link and stop.
            return [
                'kind' => 'url', 'status' => 'invalid',
                'signals' => [SignalCode::LinkIpHost->signal(['host' => $finalHost, 'internal' => true])],
                'sources' => (object) ['fetch' => 'skipped'],
                'url_info' => $this->urlInfo($url, $fetch),
            ];
        }

        $signals = $this->inspector->inspect($url, $final);

        try {
            $chainUrls = array_values(array_unique([$url, ...array_column($fetch['chain'], 'url')]));
            foreach ($this->safeBrowsing->lookup($chainUrls) as $match) {
                $signals[] = SignalCode::LinkSafeBrowsing->signal(['url' => $match['url'], 'threat' => $match['threat']]);
                break;
            }
            $sources['safe_browsing'] = 'ok';
        } catch (Throwable) {
            $sources['safe_browsing'] = 'failed';
        }

        if (filter_var(trim($finalHost, '[]'), FILTER_VALIDATE_IP)) {
            $sources['rdap'] = 'skipped';
        } else {
            try {
                $registered = $this->rdap->registeredAt(DomainInspector::registrableDomain($finalHost));
                $sources['rdap'] = $registered ? 'ok' : 'not_found';
                if ($registered) {
                    $age = (int) $registered->diffInDays(now(), absolute: true);
                    $evidence = ['registered_at' => $registered->toDateString(), 'age_days' => $age];
                    if ($age < 30) {
                        $signals[] = SignalCode::LinkDomainVeryNew->signal($evidence);
                    } elseif ($age <= 180) {
                        $signals[] = SignalCode::LinkDomainNew->signal($evidence);
                    }
                }
            } catch (Throwable) {
                $sources['rdap'] = 'failed';
            }
        }

        if (! $fetch['reachable']) {
            $signals[] = SignalCode::LinkUnreachable->signal(['url' => $final]);
        } else {
            if (str_starts_with(strtolower($final), 'http://')) {
                $signals[] = SignalCode::LinkNoHttps->signal(['url' => $final]);
            }
            if ($fetch['downloads_apk']) {
                $signals[] = SignalCode::LinkApkDownload->signal(['url' => $final]);
            }
        }
        if (count($fetch['chain']) - 1 > 3) {
            $signals[] = SignalCode::LinkLongRedirect->signal(['redirects' => count($fetch['chain']) - 1]);
        }

        $failed = count(array_filter($sources, fn ($s) => $s === 'failed'));

        return [
            'kind' => 'url',
            'status' => $failed === 0 ? 'ok' : ($failed === count($sources) - 1 ? 'failed' : 'partial'),
            'signals' => $signals,
            'sources' => (object) $sources,
            'url_info' => $this->urlInfo($url, $fetch),
        ];
    }

    private function urlInfo(string $url, array $fetch): array
    {
        $final = $fetch['final_url'];

        return [
            'input_url' => $url,
            'final_url' => $final,
            'final_domain' => DomainInspector::registrableDomain(parse_url($final, PHP_URL_HOST) ?? ''),
            'redirect_chain' => $fetch['chain'],
            'is_https' => str_starts_with(strtolower($final), 'https://'),
            'downloads_apk' => $fetch['downloads_apk'],
        ];
    }
}
