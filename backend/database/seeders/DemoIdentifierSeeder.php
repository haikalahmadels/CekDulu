<?php

namespace Database\Seeders;

use App\Enums\IdentifierStatus;
use App\Enums\IdentifierType;
use App\Models\FinancialInstitution;
use App\Models\Identifier;
use App\Models\Modus;
use App\Services\Identifier\BlindIndexer;
use App\Services\Identifier\IdentifierNormalizer;
use Illuminate\Database\Seeder;

/**
 * Fictitious numbers for the demo (PRD §10.3 scenario 4). Printed in the README.
 */
// shortcut: statuses are set directly; from M4 they come from seeded reports via RecomputeIdentifierStatus.
class DemoIdentifierSeeder extends Seeder
{
    public const NUMBERS = [
        // [type, institution, value, status, reporters, modus]
        ['bank_account', '014', '9990001234', 'verified', 7, 'MOD_JUAL_BELI'],
        ['bank_account', '002', '999901000123456', 'reported', 2, 'MOD_JUAL_BELI'],
        ['phone', null, '0899-9000-1111', 'reported', 1, 'MOD_OTP'],
        ['phone', null, '0899-9000-2222', 'under_review', 3, 'MOD_KERJA_TUGAS'],
        ['ewallet', 'EW_DANA', '0899-9000-3333', 'cleared', 0, null],
    ];

    public function run(BlindIndexer $indexer): void
    {
        foreach (self::NUMBERS as [$type, $code, $value, $status, $reporters, $modus]) {
            $type = IdentifierType::from($type);
            $institution = $code ? FinancialInstitution::where('code', $code)->firstOrFail() : null;
            $normalized = IdentifierNormalizer::normalize($type, $value, $institution);
            Identifier::updateOrCreate(['blind_index' => $indexer->index($type, $normalized)], [
                'type' => $type,
                'financial_institution_id' => $institution?->id,
                'value_encrypted' => $normalized,
                'value_masked' => IdentifierNormalizer::mask($type, $normalized),
                'status' => IdentifierStatus::from($status),
                'reporter_count' => $reporters,
                'report_count_total' => $reporters,
                'top_modus_id' => $modus ? Modus::where('code', $modus)->value('id') : null,
                'last_reported_at' => $reporters ? now()->subDays(3) : null,
                'verified_at' => $status === 'verified' ? now()->subDay() : null,
            ]);
        }
    }
}
