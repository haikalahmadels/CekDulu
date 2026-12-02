<?php

namespace App\Providers;

use App\Clients\Rdap\FakeRdapClient;
use App\Clients\Rdap\HttpRdapClient;
use App\Clients\Rdap\RdapClient;
use App\Clients\SafeBrowsing\FakeSafeBrowsingClient;
use App\Clients\SafeBrowsing\GoogleSafeBrowsingClient;
use App\Clients\SafeBrowsing\SafeBrowsingClient;
use App\Clients\VirusTotal\FakeVirusTotalClient;
use App\Clients\VirusTotal\HttpVirusTotalClient;
use App\Clients\VirusTotal\VirusTotalClient;
use App\Services\Identifier\BlindIndexer;
use App\Services\Rules\RulesPack;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        $this->app->singleton(RulesPack::class, fn () => new RulesPack(config('cekdulu.rules_pack_path')));
        $this->app->singleton(BlindIndexer::class, fn () => new BlindIndexer(config('cekdulu.identifier_hmac_key')));

        // ADR-009: every external service has a Fake for tests, demos and missing keys.
        $fake = fn (string $key) => config('cekdulu.fake_externals') || blank(config($key));
        $this->app->bind(SafeBrowsingClient::class, fn () => $fake('cekdulu.safe_browsing_key')
            ? new FakeSafeBrowsingClient
            : new GoogleSafeBrowsingClient(config('cekdulu.safe_browsing_key')));
        $this->app->bind(VirusTotalClient::class, fn () => $fake('cekdulu.virustotal_key')
            ? new FakeVirusTotalClient
            : new HttpVirusTotalClient(config('cekdulu.virustotal_key')));
        $this->app->bind(RdapClient::class, fn () => config('cekdulu.fake_externals')
            ? new FakeRdapClient
            : new HttpRdapClient);
    }

    public function boot(): void
    {
        // NFR-S2 / API.md §4
        RateLimiter::for('signals', fn (Request $request) => Limit::perMinute(60)->by($request->user()?->id ?: $request->ip()));
    }
}
