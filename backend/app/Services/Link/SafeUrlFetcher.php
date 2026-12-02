<?php

namespace App\Services\Link;

use GuzzleHttp\Psr7\Uri;
use GuzzleHttp\Psr7\UriResolver;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Support\Facades\Http;
use Psr\Http\Message\ResponseInterface;
use RuntimeException;
use Throwable;

/**
 * Follows a link's redirects without trusting it (ARCHITECTURE §7.3, §10.3):
 * manual redirects, SSRF check and pinned IP per hop, hard time limits.
 */
class SafeUrlFetcher
{
    public const MAX_REDIRECTS = 5;

    private const HOP_TIMEOUT = 3;

    private const TOTAL_SECONDS = 8;

    public function __construct(private readonly SsrfGuard $guard) {}

    /**
     * @return array{
     *     chain: list<array{url: string, status: int|null}>,
     *     final_url: string, reachable: bool, blocked: bool, downloads_apk: bool
     * }
     */
    public function fetch(string $url): array
    {
        $chain = [];
        $deadline = microtime(true) + self::TOTAL_SECONDS;
        $current = $url;

        for ($hop = 0; $hop <= self::MAX_REDIRECTS; $hop++) {
            try {
                $target = $this->guard->assertSafe($current);
            } catch (UnsafeUrlException $e) {
                $chain[] = ['url' => $current, 'status' => null];

                // Only an internal address is a refusal; a domain that does not resolve
                // (dead or not yet live phishing) is just unreachable and still inspected.
                return $this->result($chain, $current, reachable: false, blocked: $e->getMessage() === 'internal address');
            }

            $remaining = $deadline - microtime(true);
            if ($remaining <= 0) {
                break;
            }

            // Headers are all we need: abort as soon as they arrive so no body is downloaded.
            // (Guzzle's "stream" option would switch to a handler that ignores CURLOPT_RESOLVE.)
            $head = null;
            try {
                $ip = str_contains($target['ip'], ':') ? "[{$target['ip']}]" : $target['ip'];
                $response = Http::withOptions([
                    'allow_redirects' => false,
                    'timeout' => min(self::HOP_TIMEOUT, $remaining),
                    'connect_timeout' => min(self::HOP_TIMEOUT, $remaining),
                    'curl' => [CURLOPT_RESOLVE => ["{$target['host']}:{$target['port']}:{$ip}"]],
                    'on_headers' => function (ResponseInterface $r) use (&$head) {
                        $head = $r;
                        throw new RuntimeException('headers received');
                    },
                ])->withUserAgent('Mozilla/5.0 (Linux; Android 14) CekDuluLinkCheck/1.0')
                    ->get($current);
                $head ??= $response->toPsrResponse();
            } catch (ConnectionException) {
                // connect failure or timeout
            } catch (Throwable) {
                // our own abort after headers lands here; $head is set
            }
            if ($head === null) {
                $chain[] = ['url' => $current, 'status' => null];

                return $this->result($chain, $current, reachable: false);
            }

            $status = $head->getStatusCode();
            $chain[] = ['url' => $current, 'status' => $status];
            $location = $head->getHeaderLine('Location');

            if ($status >= 300 && $status < 400 && $location !== '') {
                $current = self::resolve($current, $location);

                continue;
            }

            $apk = str_contains(strtolower($head->getHeaderLine('Content-Type')), 'android.package-archive')
                || preg_match('/filename\*?=[^;]*\.apk/i', $head->getHeaderLine('Content-Disposition'))
                || str_ends_with(strtolower(parse_url($current, PHP_URL_PATH) ?? ''), '.apk');

            return $this->result($chain, $current, reachable: true, downloadsApk: (bool) $apk);
        }

        // Too many redirects or out of time: report what we saw.
        return $this->result($chain, $current, reachable: true);
    }

    private function result(array $chain, string $final, bool $reachable, bool $blocked = false, bool $downloadsApk = false): array
    {
        return [
            'chain' => $chain,
            'final_url' => $final,
            'reachable' => $reachable,
            'blocked' => $blocked,
            'downloads_apk' => $downloadsApk,
        ];
    }

    /** Resolves a (possibly relative) Location header against the current URL. */
    private static function resolve(string $base, string $location): string
    {
        return (string) UriResolver::resolve(new Uri($base), new Uri($location));
    }
}
