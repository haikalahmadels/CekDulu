<?php

use App\Clients\VirusTotal\FakeVirusTotalClient;
use App\Services\Link\SsrfGuard;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Support\Facades\Http;

beforeEach(function () {
    config(['cekdulu.fake_externals' => true]);
    // Every test host resolves to a public documentation address.
    $this->app->instance(SsrfGuard::class, new SsrfGuard(fn () => ['93.184.216.34']));
    Http::preventStrayRequests();
});

it('follows redirects and returns link signals with the chain', function () {
    Http::fake([
        'bit.ly/*' => Http::response('', 301, ['Location' => 'https://bca-promo-baru.xyz/klaim']),
        'bca-promo-baru.xyz/*' => Http::response('ok', 200, ['Content-Type' => 'text/html']),
    ]);

    $res = $this->postJson('/api/v1/signals/batch', ['urls' => [['ref' => 'e1', 'url' => 'bit.ly/promo']]])
        ->assertOk()
        ->assertJsonPath('data.results.0.ref', 'e1')
        ->assertJsonPath('data.results.0.status', 'ok')
        ->assertJsonPath('data.results.0.url_info.final_domain', 'bca-promo-baru.xyz')
        ->assertJsonCount(2, 'data.results.0.url_info.redirect_chain');

    expect(array_column($res->json('data.results.0.signals'), 'code'))->toContain(
        'LINK_SHORTENER', 'LINK_BRAND_IMPERSONATION', 'LINK_RISKY_TLD', 'LINK_CREDENTIAL_PATH', 'LINK_DOMAIN_VERY_NEW',
    );
});

it('detects a link that downloads an APK', function () {
    Http::fake(['files.example/*' => Http::response('', 200, ['Content-Type' => 'application/vnd.android.package-archive'])]);

    $res = $this->postJson('/api/v1/signals/batch', ['urls' => [['ref' => 'a', 'url' => 'https://files.example/undangan']]]);

    expect(array_column($res->json('data.results.0.signals'), 'code'))->toContain('LINK_APK_DOWNLOAD');
});

it('refuses to fetch internal addresses and reports them as IP hosts', function () {
    $this->app->instance(SsrfGuard::class, new SsrfGuard(fn () => ['10.0.0.8']));

    $this->postJson('/api/v1/signals/batch', ['urls' => [['ref' => 'a', 'url' => 'http://intranet.local/admin']]])
        ->assertOk()
        ->assertJsonPath('data.results.0.status', 'invalid')
        ->assertJsonPath('data.results.0.signals.0.code', 'LINK_IP_HOST');
    Http::assertNothingSent();
});

it('blocks a redirect that points inside', function () {
    Http::fake(['public.example/*' => Http::response('', 302, ['Location' => 'http://169.254.169.254/latest'])]);

    $this->postJson('/api/v1/signals/batch', ['urls' => [['ref' => 'a', 'url' => 'https://public.example/x']]])
        ->assertJsonPath('data.results.0.status', 'invalid');
    Http::assertSentCount(1);
});

it('marks unreachable links without failing the request', function () {
    Http::fake(['down.example*' => fn () => throw new ConnectionException('timeout')]);

    $res = $this->postJson('/api/v1/signals/batch', ['urls' => [['ref' => 'a', 'url' => 'https://down.example']]])->assertOk();

    expect(array_column($res->json('data.results.0.signals'), 'code'))->toContain('LINK_UNREACHABLE');
});

it('returns VirusTotal signals for known APK hashes', function () {
    $this->postJson('/api/v1/signals/batch', ['apk_hashes' => [
        ['ref' => 'h1', 'sha256' => FakeVirusTotalClient::EICAR_SHA256],
        ['ref' => 'h2', 'sha256' => str_repeat('a', 64)],
    ]])
        ->assertOk()
        ->assertJsonPath('data.results.0.signals.0.code', 'APK_VT_MALICIOUS')
        ->assertJsonPath('data.results.1.hash_info.found', false)
        ->assertJsonPath('data.results.1.sources.virustotal', 'not_found');
});

it('validates input with the API error shape', function () {
    $this->postJson('/api/v1/signals/batch', [])
        ->assertStatus(422)
        ->assertJsonPath('error.code', 'VALIDATION_FAILED');
    $this->postJson('/api/v1/signals/batch', ['apk_hashes' => [['ref' => 'x', 'sha256' => 'nothex']]])
        ->assertStatus(422);
});

it('rejects oversized batches with 413', function () {
    $urls = array_map(fn ($i) => ['ref' => "u$i", 'url' => "https://e$i.example"], range(1, 11));

    $this->postJson('/api/v1/signals/batch', ['urls' => $urls])
        ->assertStatus(413)
        ->assertJsonPath('error.code', 'PAYLOAD_TOO_LARGE');
});

it('serves repeat lookups from cache with the same shape', function () {
    $body = ['apk_hashes' => [['ref' => 'h', 'sha256' => FakeVirusTotalClient::EICAR_SHA256]]];
    $first = $this->postJson('/api/v1/signals/batch', $body)->json('data.results.0');
    $second = $this->postJson('/api/v1/signals/batch', $body)->json('data.results.0');

    expect($first['cached'])->toBeFalse()
        ->and($second['cached'])->toBeTrue()
        ->and(array_diff_key($second, ['cached' => 1]))->toEqual(array_diff_key($first, ['cached' => 1]));
});

it('still inspects a domain that does not resolve', function () {
    $this->app->instance(SsrfGuard::class, new SsrfGuard(fn () => []));

    $res = $this->postJson('/api/v1/signals/batch', ['urls' => [['ref' => 'u', 'url' => 'bca-tarif-baru.xyz/login']]]);

    $codes = array_column($res->json('data.results.0.signals'), 'code');
    expect($codes)->toContain('LINK_BRAND_IMPERSONATION', 'LINK_RISKY_TLD', 'LINK_UNREACHABLE')
        ->not->toContain('LINK_IP_HOST');
});
