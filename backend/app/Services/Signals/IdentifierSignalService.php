<?php

namespace App\Services\Signals;

use App\Enums\IdentifierStatus;
use App\Enums\IdentifierType;
use App\Enums\SignalCode;
use App\Models\FinancialInstitution;
use App\Models\Identifier;
use App\Services\Identifier\BlindIndexer;
use App\Services\Identifier\IdentifierNormalizer;
use App\Services\Rules\RulesPack;

/** Report status of a phone/account (PRD F-05). The raw number is never logged or stored. */
class IdentifierSignalService
{
    public function __construct(private readonly BlindIndexer $indexer, private readonly RulesPack $rules) {}

    public function check(IdentifierType $type, string $value, ?string $institutionCode): array
    {
        $institution = $institutionCode ? FinancialInstitution::where('code', $institutionCode)->first() : null;
        $normalized = IdentifierNormalizer::normalize($type, $value, $institution);
        if ($normalized === null) {
            return ['kind' => 'identifier', 'status' => 'invalid', 'cached' => false, 'signals' => [], 'sources' => (object) []];
        }

        $row = Identifier::with('topModus')->where('blind_index', $this->indexer->index($type, $normalized))->first();
        $status = $row?->status ?? IdentifierStatus::None;
        $count = $row?->reporter_count ?? 0;

        $signals = match (true) {
            $status === IdentifierStatus::Verified => [SignalCode::IdVerifiedReported->signal(['reporter_count' => $count])],
            $status === IdentifierStatus::UnderReview => [SignalCode::IdUnderReview->signal()],
            $status === IdentifierStatus::Reported && $count >= 2 => [SignalCode::IdReported2->signal(['reporter_count' => $count])],
            $status === IdentifierStatus::Reported => [SignalCode::IdReported1->signal(['reporter_count' => $count])],
            default => [], // none or cleared: no risk signal
        };
        if ($type !== IdentifierType::BankAccount && IdentifierNormalizer::isForeign($normalized)) {
            $signals[] = SignalCode::PhoneForeign->signal();
        }

        return [
            'kind' => 'identifier',
            'status' => 'ok',
            'cached' => false,
            'signals' => $signals,
            'sources' => (object) ['local_reports' => 'ok'],
            'identifier_info' => [
                'type' => $type->value,
                'institution' => $institution ? ['code' => $institution->code, 'short_name' => $institution->short_name] : null,
                'masked' => IdentifierNormalizer::mask($type, $normalized),
                'status' => $status->value,
                'reporter_count' => $count,
                'top_modus' => $row?->topModus?->code,
                'last_reported_at' => $row?->last_reported_at?->toIso8601ZuluString(),
                'external_checks' => $this->externalChecks($type),
            ],
        ];
    }

    /** Shortcut links to official checkers (PRD F-05 AC5); no scraping. */
    private function externalChecks(IdentifierType $type): array
    {
        $channels = array_filter(
            $this->rules->all()['report_channels'] ?? [],
            fn (array $c) => in_array($type->value, $c['applies_to'], true),
        );

        return array_values(array_map(fn (array $c) => ['name' => $c['name'], 'url' => $c['url']], $channels));
    }
}
