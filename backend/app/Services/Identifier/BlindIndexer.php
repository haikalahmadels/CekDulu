<?php

namespace App\Services\Identifier;

use App\Enums\IdentifierType;
use RuntimeException;

/**
 * HMAC-SHA256 lookup key (ARCHITECTURE §10.4). A plain hash would be brute-forced:
 * Indonesian phone numbers are a small space. The key is separate from APP_KEY.
 */
class BlindIndexer
{
    public function __construct(private readonly ?string $key) {}

    public function index(IdentifierType $type, string $normalized): string
    {
        if (blank($this->key)) {
            throw new RuntimeException('IDENTIFIER_HMAC_KEY is not set. Run: php artisan cekdulu:generate-hmac-key');
        }
        $key = str_starts_with($this->key, 'base64:') ? base64_decode(substr($this->key, 7)) : $this->key;

        return hash_hmac('sha256', "{$type->value}:{$normalized}", $key);
    }
}
