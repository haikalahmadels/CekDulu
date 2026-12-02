<?php

namespace App\Services\Identifier;

use App\Enums\IdentifierType;
use App\Models\FinancialInstitution;
use App\Models\Identifier;
use Illuminate\Validation\ValidationException;

/** Finds the identifier row for a typed number, optionally creating it (reports only). */
class IdentifierResolver
{
    public function __construct(private readonly BlindIndexer $indexer) {}

    public function find(IdentifierType $type, string $value, ?string $institutionCode): ?Identifier
    {
        [$normalized] = $this->normalize($type, $value, $institutionCode);

        return Identifier::where('blind_index', $this->indexer->index($type, $normalized))->first();
    }

    public function findOrCreate(IdentifierType $type, string $value, ?string $institutionCode): Identifier
    {
        [$normalized, $institution] = $this->normalize($type, $value, $institutionCode);

        return Identifier::firstOrCreate(
            ['blind_index' => $this->indexer->index($type, $normalized)],
            [
                'type' => $type,
                'financial_institution_id' => $institution?->id,
                'value_encrypted' => $normalized,
                'value_masked' => IdentifierNormalizer::mask($type, $normalized),
            ],
        );
    }

    /** @return array{0: string, 1: ?FinancialInstitution} */
    private function normalize(IdentifierType $type, string $value, ?string $institutionCode): array
    {
        $institution = $institutionCode
            ? FinancialInstitution::where('code', $institutionCode)->where('is_active', true)->first()
            : null;
        $normalized = IdentifierNormalizer::normalize($type, $value, $institution);
        if ($normalized === null) {
            throw ValidationException::withMessages([
                'identifier_value' => $type === IdentifierType::BankAccount && $institution
                    ? "Nomor rekening {$institution->short_name} tidak valid."
                    : 'Nomor tidak valid.',
            ]);
        }

        return [$normalized, $institution];
    }
}
