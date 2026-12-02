<?php

namespace App\Services\Link;

use Closure;

/**
 * Blocks requests to internal addresses (ARCHITECTURE §10.3). Run before every hop;
 * the caller must connect to the returned IP (CURLOPT_RESOLVE) to stop DNS rebinding.
 */
class SsrfGuard
{
    /** Ranges PHP's NO_PRIV/NO_RES flags do not cover. */
    private const EXTRA_BLOCKED = [
        '100.64.0.0/10',   // CGNAT
        '224.0.0.0/4',     // multicast
        '192.0.0.0/24',    // IETF protocol assignments
        '198.18.0.0/15',   // benchmarking
        'ff00::/8',        // IPv6 multicast
        '64:ff9b::/96',    // NAT64 can reach IPv4 internals
    ];

    /** @var Closure(string): list<string> */
    private Closure $resolver;

    /** @param  (Closure(string): list<string>)|null  $resolver  host → IPs; injectable for tests */
    public function __construct(?Closure $resolver = null)
    {
        $this->resolver = $resolver ?? self::dnsResolve(...);
    }

    /**
     * @return array{host: string, port: int, ip: string} the validated address to connect to
     *
     * @throws UnsafeUrlException
     */
    public function assertSafe(string $url): array
    {
        $parts = parse_url($url);
        $scheme = strtolower($parts['scheme'] ?? '');
        $host = strtolower(trim($parts['host'] ?? '', '[]'));
        if (! in_array($scheme, ['http', 'https'], true) || $host === '') {
            throw new UnsafeUrlException('scheme');
        }
        $port = $parts['port'] ?? ($scheme === 'https' ? 443 : 80);
        if (! in_array($port, [80, 443], true)) {
            throw new UnsafeUrlException('port');
        }

        $ips = filter_var($host, FILTER_VALIDATE_IP) ? [$host] : ($this->resolver)($host);
        if ($ips === []) {
            throw new UnsafeUrlException('unresolvable');
        }
        foreach ($ips as $ip) {
            if (! self::isPublicIp($ip)) {
                throw new UnsafeUrlException('internal address');
            }
        }

        return ['host' => $host, 'port' => $port, 'ip' => $ips[0]];
    }

    public static function isPublicIp(string $ip): bool
    {
        // IPv4-mapped IPv6 (::ffff:10.0.0.1) is judged as the IPv4 it wraps.
        if (preg_match('/^::ffff:(\d+\.\d+\.\d+\.\d+)$/i', $ip, $m)) {
            $ip = $m[1];
        }
        if (! filter_var($ip, FILTER_VALIDATE_IP, FILTER_FLAG_NO_PRIV_RANGE | FILTER_FLAG_NO_RES_RANGE)) {
            return false;
        }
        foreach (self::EXTRA_BLOCKED as $cidr) {
            if (self::inCidr($ip, $cidr)) {
                return false;
            }
        }

        return true;
    }

    private static function inCidr(string $ip, string $cidr): bool
    {
        [$net, $bits] = explode('/', $cidr);
        $ipBin = inet_pton($ip);
        $netBin = inet_pton($net);
        if ($ipBin === false || $netBin === false || strlen($ipBin) !== strlen($netBin)) {
            return false;
        }
        $bytes = intdiv((int) $bits, 8);
        $rest = (int) $bits % 8;
        if (substr($ipBin, 0, $bytes) !== substr($netBin, 0, $bytes)) {
            return false;
        }
        if ($rest === 0) {
            return true;
        }
        $mask = chr((0xFF << (8 - $rest)) & 0xFF);

        return (ord($ipBin[$bytes]) & ord($mask)) === (ord($netBin[$bytes]) & ord($mask));
    }

    /** @return list<string> */
    private static function dnsResolve(string $host): array
    {
        $v4 = gethostbynamel($host) ?: [];
        $v6 = array_column(@dns_get_record($host, DNS_AAAA) ?: [], 'ipv6');

        return array_values(array_unique([...$v4, ...$v6]));
    }
}
