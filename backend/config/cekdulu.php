<?php

return [
    // true → external services use Fake*Client (no internet/quota needed). See ARCHITECTURE §13.1.
    'fake_externals' => (bool) env('CEKDULU_FAKE_EXTERNALS', false),

    // Server-only keys (NFR-S8). A missing key also falls back to the fake client.
    'safe_browsing_key' => env('SAFE_BROWSING_API_KEY'),
    'virustotal_key' => env('VIRUSTOTAL_API_KEY'),

    // HMAC key for identifier blind indexes (ARCHITECTURE §10.4); separate from APP_KEY.
    'identifier_hmac_key' => env('IDENTIFIER_HMAC_KEY'),

    'rules_pack_path' => resource_path('rules/default_rules_pack.json'),
];
