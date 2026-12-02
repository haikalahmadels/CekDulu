<?php

use App\Services\Link\SsrfGuard;
use App\Services\Link\UnsafeUrlException;

$guard = fn (array $dns = []) => new SsrfGuard(fn (string $host) => $dns[$host] ?? []);

it('accepts a public host and returns the IP to pin', function () use ($guard) {
    expect($guard(['example.com' => ['93.184.216.34']])->assertSafe('https://example.com/a'))
        ->toBe(['host' => 'example.com', 'port' => 443, 'ip' => '93.184.216.34']);
});

it('rejects internal and special addresses', function (string $url) use ($guard) {
    $guard(['evil.test' => ['10.0.0.5'], 'mixed.test' => ['93.184.216.34', '127.0.0.1']])->assertSafe($url);
})->throws(UnsafeUrlException::class)->with([
    'loopback' => 'http://127.0.0.1/',
    'private via DNS' => 'http://evil.test/',
    'any record internal' => 'http://mixed.test/',
    'cloud metadata' => 'http://169.254.169.254/latest/meta-data',
    'CGNAT' => 'http://100.64.1.1/',
    'zero net' => 'http://0.0.0.0/',
    'IPv6 loopback' => 'http://[::1]/',
    'IPv6 unique local' => 'http://[fd00::1]/',
    'IPv4-mapped IPv6' => 'http://[::ffff:127.0.0.1]/',
    'non-web scheme' => 'file:///etc/passwd',
    'odd port' => 'http://example.com:8080/',
    'unresolvable' => 'http://nowhere.test/',
]);
