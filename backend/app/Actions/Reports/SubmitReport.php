<?php

namespace App\Actions\Reports;

use App\Enums\IdentifierType;
use App\Exceptions\ApiException;
use App\Models\Modus;
use App\Models\Report;
use App\Models\User;
use App\Services\Identifier\EvidenceStore;
use App\Services\Identifier\IdentifierResolver;
use Illuminate\Support\Facades\DB;

/** PRD F-13: one report, with the anti-abuse checks in the order API.md §11 lists them. */
class SubmitReport
{
    public const DAILY_LIMIT = 5;

    public function __construct(
        private readonly IdentifierResolver $identifiers,
        private readonly EvidenceStore $evidence,
        private readonly RecomputeIdentifierStatus $recompute,
    ) {}

    /** @param  array<string, mixed>  $data  validated input */
    public function __invoke(User $user, array $data): Report
    {
        if (! $user->is_active) {
            throw new ApiException(403, 'ACCOUNT_INACTIVE', 'Akun Anda dinonaktifkan.');
        }
        if (! $user->canReport()) {
            throw new ApiException(403, 'ACCOUNT_TOO_NEW',
                'Untuk mencegah laporan palsu, akun baru bisa melapor 24 jam setelah dibuat.',
                ['can_report_at' => $user->canReportAt()->toIso8601ZuluString()]);
        }
        if ($user->reports()->where('created_at', '>=', now()->startOfDay())->count() >= self::DAILY_LIMIT) {
            throw new ApiException(429, 'DAILY_REPORT_LIMIT', 'Batas 5 laporan per hari sudah tercapai. Coba lagi besok.');
        }

        $report = DB::transaction(function () use ($user, $data) {
            $identifier = $this->identifiers->findOrCreate(
                IdentifierType::from($data['identifier_type']), $data['identifier_value'], $data['institution_code'] ?? null,
            );
            if ($user->reports()->where('identifier_id', $identifier->id)->exists()) {
                throw new ApiException(409, 'DUPLICATE_REPORT', 'Anda sudah pernah melaporkan nomor ini. Terima kasih sudah membantu.');
            }

            $report = $user->reports()->create([
                'identifier_id' => $identifier->id,
                'modus_id' => Modus::where('code', $data['modus_code'])->value('id'),
                'chronology' => $data['chronology'],
                'incident_date' => $data['incident_date'] ?? null,
                'evidence_consent' => (bool) ($data['evidence_consent'] ?? false),
            ]);
            foreach ($data['evidence'] ?? [] as $file) {
                $this->evidence->store($report, $file);
            }

            return $report;
        });

        ($this->recompute)($report->identifier_id);

        return $report->fresh(['identifier.institution', 'modus']);
    }
}
