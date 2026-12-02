<?php

namespace App\Exceptions;

use RuntimeException;

/** A business rule refusal with an API error code (API.md §3.3). */
class ApiException extends RuntimeException
{
    public function __construct(
        public readonly int $status,
        public readonly string $errorCode,
        string $message,
        public readonly array $details = [],
    ) {
        parent::__construct($message);
    }
}
