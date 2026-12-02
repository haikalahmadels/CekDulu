<?php

use App\Services\Link\DomainInspector;
use App\Services\Rules\RulesPack;

function codes(string $input, ?string $final = null): array
{
    $inspector = new DomainInspector(new RulesPack(__DIR__.'/../../resources/rules/default_rules_pack.json'));

    return array_column($inspector->inspect($input, $final ?? $input), 'code');
}

it('finds the registrable domain', function (string $host, string $expected) {
    expect(DomainInspector::registrableDomain($host))->toBe($expected);
})->with([
    ['m.klikbca.com', 'klikbca.com'],
    ['ib.bri.co.id', 'bri.co.id'],
    ['bca.co.id', 'bca.co.id'],
]);

it('marks official domains as info only', function () {
    expect(codes('https://www.bca.co.id/id/individu'))->toBe(['INFO_OFFICIAL_DOMAIN']);
});

it('flags brand impersonation on a risky TLD with a login path', function () {
    expect(codes('https://bca-promo-hadiah.xyz/klaim'))
        ->toContain('LINK_BRAND_IMPERSONATION', 'LINK_RISKY_TLD', 'LINK_CREDENTIAL_PATH');
});

it('flags typosquats of long official names', function () {
    expect(codes('https://klikbcca.com'))->toContain('LINK_TYPOSQUAT')
        ->and(codes('https://tokopedla.com'))->toContain('LINK_TYPOSQUAT');
});

it('flags shorteners by the shared link, not the destination', function () {
    expect(codes('https://bit.ly/abc', 'https://www.tokopedia.com/promo'))
        ->toBe(['LINK_SHORTENER', 'INFO_OFFICIAL_DOMAIN']);
});

it('flags free hosting that uses a brand name', function () {
    expect(codes('https://bri-verifikasi.weebly.com'))->toContain('LINK_FREE_HOSTING_BRAND');
});

it('flags IP hosts and punycode', function () {
    expect(codes('http://203.0.113.9/login'))->toBe(['LINK_IP_HOST'])
        ->and(codes('https://xn--bc-7ka.com'))->toContain('LINK_HOMOGRAPH');
});

it('leaves an ordinary site alone', function () {
    expect(codes('https://www.wikipedia.org/'))->toBe([]);
});
