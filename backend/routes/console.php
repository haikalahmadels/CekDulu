<?php

use App\Models\GuardianAlert;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Schedule;

// ARCHITECTURE §13.1: separate key for identifier blind indexes (never rotate with APP_KEY).
Artisan::command('cekdulu:generate-hmac-key {--show : Print the key instead of writing .env}', function () {
    $key = 'base64:'.base64_encode(random_bytes(32));
    if ($this->option('show')) {
        $this->line($key);

        return;
    }
    $env = base_path('.env');
    $content = file_get_contents($env);
    if (preg_match('/^IDENTIFIER_HMAC_KEY=.+$/m', $content)) {
        $this->error('IDENTIFIER_HMAC_KEY already set. Changing it orphans every stored identifier.');

        return 1;
    }
    $content = preg_match('/^IDENTIFIER_HMAC_KEY=$/m', $content)
        ? preg_replace('/^IDENTIFIER_HMAC_KEY=$/m', "IDENTIFIER_HMAC_KEY={$key}", $content)
        : rtrim($content)."\nIDENTIFIER_HMAC_KEY={$key}\n";
    file_put_contents($env, $content);
    $this->info('IDENTIFIER_HMAC_KEY written to .env');
})->purpose('Create the HMAC key for identifier blind indexes');

// ERD §4.6: guardian alerts older than 30 days.
Schedule::command('model:prune', ['--model' => [GuardianAlert::class]])->daily();
