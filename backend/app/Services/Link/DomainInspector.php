<?php

namespace App\Services\Link;

use App\Enums\SignalCode;
use App\Services\Rules\RulesPack;

/** Offline checks on a URL's domain and path (PRD §7.3 B). No network. */
class DomainInspector
{
    // shortcut: second-level suffixes we care about instead of the full Public
    // Suffix List; switch to jeremykendall/php-domain-parser if non-ID domains matter.
    private const TWO_LEVEL_SUFFIXES = [
        'co.id', 'go.id', 'ac.id', 'or.id', 'web.id', 'my.id', 'sch.id', 'net.id', 'mil.id',
        'biz.id', 'ponpes.id', 'desa.id', 'co.uk', 'com.au', 'com.sg', 'com.my', 'co.jp',
    ];

    public function __construct(private readonly RulesPack $rules) {}

    /** eTLD+1, e.g. "m.klikbca.com" → "klikbca.com", "ib.bri.co.id" → "bri.co.id". */
    public static function registrableDomain(string $host): string
    {
        $labels = explode('.', strtolower(rtrim($host, '.')));
        $take = in_array(implode('.', array_slice($labels, -2)), self::TWO_LEVEL_SUFFIXES, true) ? 3 : 2;

        return implode('.', array_slice($labels, -$take));
    }

    /**
     * @param  string  $inputUrl  what the user shared
     * @param  string  $finalUrl  where redirects ended
     * @return list<array> signals
     */
    public function inspect(string $inputUrl, string $finalUrl): array
    {
        $signals = [];
        $inputHost = strtolower(parse_url($inputUrl, PHP_URL_HOST) ?? '');
        $host = strtolower(trim(parse_url($finalUrl, PHP_URL_HOST) ?? '', '[]'));
        $path = strtolower(parse_url($finalUrl, PHP_URL_PATH) ?? '');

        if (in_array(self::registrableDomain($inputHost), $this->rules->list('url_shorteners'), true)
            || in_array($inputHost, $this->rules->list('url_shorteners'), true)) {
            $signals[] = SignalCode::LinkShortener->signal(['shortener' => $inputHost]);
        }

        if (filter_var($host, FILTER_VALIDATE_IP)) {
            $signals[] = SignalCode::LinkIpHost->signal(['host' => $host]);

            return $signals; // no domain to reason about
        }

        $domain = self::registrableDomain($host);
        $tld = substr(strrchr($host, '.') ?: '', 1);

        if (preg_match('/(^|\.)xn--/', $host)) {
            $signals[] = SignalCode::LinkHomograph->signal([
                'domain' => $host,
                'displayed_as' => idn_to_utf8($host, IDNA_DEFAULT, INTL_IDNA_VARIANT_UTS46) ?: $host,
            ]);
        }
        if (in_array($tld, $this->rules->list('risky_tlds'), true)) {
            $signals[] = SignalCode::LinkRiskyTld->signal(['tld' => $tld]);
        }
        foreach ($this->rules->list('credential_path_keywords') as $word) {
            if (str_contains($path, $word)) {
                $signals[] = SignalCode::LinkCredentialPath->signal(['keyword' => $word, 'path' => $path]);
                break;
            }
        }

        $official = $this->officialBrand($domain);
        if ($official !== null) {
            $signals[] = SignalCode::InfoOfficialDomain->signal(['brand' => $official, 'domain' => $domain]);

            return $signals;
        }

        $tokens = preg_split('/[.\-]/', $host);
        $freeHosting = in_array($domain, $this->rules->list('free_hosting_domains'), true);
        foreach ($this->rules->brands() as $brand) {
            $named = array_intersect($brand['keywords'], $tokens) !== [];
            if ($named) {
                $signals[] = $freeHosting
                    ? SignalCode::LinkFreeHostingBrand->signal(['brand' => $brand['name'], 'host' => $host])
                    : SignalCode::LinkBrandImpersonation->signal(['brand' => $brand['name'], 'domain' => $domain], 0.9);
                break;
            }
        }

        $typo = $this->typosquatOf($domain);
        if ($typo !== null) {
            $signals[] = SignalCode::LinkTyposquat->signal(['domain' => $domain, 'looks_like' => $typo]);
        }

        return $signals;
    }

    private function officialBrand(string $domain): ?string
    {
        foreach ($this->rules->brands() as $brand) {
            if (in_array($domain, $brand['official_domains'] ?? [], true)) {
                return $brand['name'];
            }
        }

        return null;
    }

    /** An official domain whose name differs by 1–2 edits (short names skipped: too noisy). */
    private function typosquatOf(string $domain): ?string
    {
        $label = explode('.', $domain)[0];
        foreach ($this->rules->brands() as $brand) {
            foreach ($brand['official_domains'] ?? [] as $official) {
                $officialLabel = explode('.', $official)[0];
                if (strlen($officialLabel) < 5 || $label === $officialLabel) {
                    continue;
                }
                $distance = levenshtein($label, $officialLabel);
                if ($distance >= 1 && $distance <= 2) {
                    return $official;
                }
            }
        }

        return null;
    }
}
