<?php

namespace Database\Seeders;

use App\Actions\Reports\RecomputeIdentifierStatus;
use App\Enums\DisputeStatus;
use App\Enums\IdentifierType;
use App\Enums\ReportStatus;
use App\Models\Modus;
use App\Models\User;
use App\Services\Identifier\IdentifierResolver;
use Illuminate\Database\Seeder;

/**
 * Fictitious numbers for the demo (PRD §10.3), each status produced the real way:
 * reports from separate fictitious accounts, then RecomputeIdentifierStatus.
 * Listed in the README.
 */
class DemoIdentifierSeeder extends Seeder
{
    public const NUMBERS = [
        // [type, institution, value, reporters, modus, dispute]
        ['bank_account', '014', '9990001234', 7, 'MOD_JUAL_BELI', null],
        ['bank_account', '002', '999901000123456', 2, 'MOD_JUAL_BELI', null],
        ['phone', null, '0899-9000-1111', 1, 'MOD_OTP', null],
        ['phone', null, '0899-9000-2222', 3, 'MOD_KERJA_TUGAS', DisputeStatus::Pending],
        ['ewallet', 'EW_DANA', '0899-9000-3333', 1, 'MOD_HADIAH', DisputeStatus::Accepted],
    ];

    public function run(IdentifierResolver $resolver, RecomputeIdentifierStatus $recompute): void
    {
        $reporters = collect(range(1, 7))->map(fn (int $i) => User::firstOrCreate(
            ['email' => "pelapor{$i}@cekdulu.test"],
            ['name' => "Pelapor Demo {$i}", 'password' => str()->random(32)],
        ));
        $owner = User::firstOrCreate(
            ['email' => 'pemilik@cekdulu.test'],
            ['name' => 'Pemilik Nomor (demo)', 'password' => str()->random(32)],
        );

        foreach (self::NUMBERS as [$type, $code, $value, $count, $modus, $dispute]) {
            $identifier = $resolver->findOrCreate(IdentifierType::from($type), $value, $code);
            foreach ($reporters->take($count) as $i => $reporter) {
                $identifier->reports()->firstOrCreate(['user_id' => $reporter->id], [
                    'modus_id' => Modus::where('code', $modus)->value('id'),
                    'chronology' => 'Laporan contoh untuk demo CekDulu (fiktif).',
                    'status' => $dispute === DisputeStatus::Accepted ? ReportStatus::Archived : ReportStatus::Pending,
                    'created_at' => now()->subDays(10 - $i),
                ]);
            }
            if ($dispute) {
                $identifier->disputes()->firstOrCreate(['user_id' => $owner->id], [
                    'reason' => 'Nomor ini milik saya dan tidak pernah dipakai untuk menipu (contoh demo).',
                    'status' => $dispute,
                    'reviewed_at' => $dispute === DisputeStatus::Accepted ? now()->subDay() : null,
                ]);
            }
            $recompute($identifier->id);
        }
    }
}
