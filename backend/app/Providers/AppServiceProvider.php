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
use App\Models\Dispute;
use App\Models\Report;
use App\Services\Identifier\BlindIndexer;
use App\Services\Rules\RulesPack;
use App\Services\Rules\RulesPackBuilder;
use Illuminate\Auth\Notifications\ResetPassword;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Database\Eloquent\Relations\Relation;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        $this->app->singleton(RulesPack::class, fn () => new RulesPack(config('cekdulu.rules_pack_path')));
        $this->app->singleton(RulesPackBuilder::class, fn () => new RulesPackBuilder(config('cekdulu.rules_pack_path')));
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
        // ERD §4.2: short morph names in evidences.evidenceable_type.
        Relation::morphMap(['report' => Report::class, 'dispute' => Dispute::class]);

        // NFR-S2 / API.md §4
        RateLimiter::for('signals', fn (Request $request) => Limit::perMinute(60)->by($request->user()?->id ?: $request->ip()));
        RateLimiter::for('telemetry', fn (Request $request) => Limit::perHour(20)->by($request->ip()));
        RateLimiter::for('rules', fn (Request $request) => Limit::perMinute(30)->by($request->ip()));
        RateLimiter::for('auth', fn (Request $request) => Limit::perMinute(5)->by($request->ip().'|'.strtolower((string) $request->input('email'))));
        // A 6-digit code space is small: redeeming is throttled hard per account (ERD §4.6).
        RateLimiter::for('guardian-redeem', fn (Request $request) => Limit::perHour(10)->by((string) $request->user()?->id));
        RateLimiter::for('guardian-invite', fn (Request $request) => Limit::perHour(10)->by((string) $request->user()?->id));
        RateLimiter::for('guardian-alert', fn (Request $request) => Limit::perMinute(30)->by((string) $request->user()?->id));
        RateLimiter::for('disputes', fn (Request $request) => Limit::perDay(3)->by((string) $request->user()?->id));

        // The app has no web reset page: the e-mail carries the code to type in the app.
        ResetPassword::createUrlUsing(fn ($user, string $token) => "cekdulu://reset-password?token={$token}&email=".urlencode($user->email));
    }
}
