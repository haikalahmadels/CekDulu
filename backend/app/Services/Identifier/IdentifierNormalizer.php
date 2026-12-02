<?php

namespace App\Services\Identifier;

use App\Enums\IdentifierType;
use App\Models\FinancialInstitution;

/**
 * API.md §16. Must match the Dart IdentifierNormalizer exactly: both are tested
 * against tools/fixtures/identifier_normalization.json.
 */
class IdentifierNormalizer
{
    /** @return string|null null when the value is not a valid number of that type */
    public static function normalize(IdentifierType $type, string $value, ?FinancialInstitution $institution = null): ?string
    {
        return match ($type) {
            IdentifierType::Phone => self::phone($value),
            IdentifierType::BankAccount => self::account($value, $institution),
            IdentifierType::Ewallet => $institution && ($phone = self::phone($value)) ? "{$institution->code}:{$phone}" : null,
        };
    }

    public static function phone(string $value): ?string
    {
        $plus = str_starts_with(ltrim($value), '+');
        $digits = preg_replace('/\D/', '', $value);
        $e164 = match (true) {
            $plus => $digits,
            str_starts_with($digits, '0') => '62'.substr($digits, 1),
            str_starts_with($digits, '62') => $digits,
            str_starts_with($digits, '8') => '62'.$digits,
            default => null,
        };
        if ($e164 === null || strlen($e164) < 10 || strlen($e164) > 15) {
            return null;
        }

        return '+'.$e164;
    }

    private static function account(string $value, ?FinancialInstitution $institution): ?string
    {
        $digits = preg_replace('/\D/', '', $value);
        if ($institution === null || $digits === '') {
            return null;
        }
        $length = strlen($digits);
        if (($institution->account_length_min && $length < $institution->account_length_min)
            || ($institution->account_length_max && $length > $institution->account_length_max)) {
            return null;
        }

        return "{$institution->code}:{$digits}";
    }

    public static function isForeign(string $normalized): bool
    {
        $phone = str_contains($normalized, ':') ? substr($normalized, strpos($normalized, ':') + 1) : $normalized;

        return str_starts_with($phone, '+') && ! str_starts_with($phone, '+62');
    }

    /** 4+4 digits for phones (local format), 3+3 for accounts. */
    public static function mask(IdentifierType $type, string $normalized): string
    {
        $value = str_contains($normalized, ':') ? substr($normalized, strpos($normalized, ':') + 1) : $normalized;
        if ($type === IdentifierType::BankAccount) {
            return substr($value, 0, 3).'****'.substr($value, -3);
        }
        $local = str_starts_with($value, '+62') ? '0'.substr($value, 3) : $value;

        return substr($local, 0, 4).'****'.substr($local, -4);
    }
}
