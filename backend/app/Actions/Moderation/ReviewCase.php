<?php

namespace App\Actions\Moderation;

use App\Actions\Reports\RecomputeIdentifierStatus;
use App\Enums\DisputeStatus;
use App\Enums\IdentifierStatus;
use App\Enums\ReportStatus;
use App\Models\AuditLog;
use App\Models\Dispute;
use App\Models\Identifier;
use App\Models\Report;
use App\Models\User;
use Illuminate\Support\Facades\DB;

/** Moderator decisions (PRD F-16 AC2–3, ERD §6.1). Every one is audited. */
class ReviewCase
{
    /** Evidence is kept 90 days after review, then purged (PRD §9.2). */
    public const EVIDENCE_DAYS = 90;

    public function __construct(private readonly RecomputeIdentifierStatus $recompute) {}

    public function report(Report $report, ReportStatus $decision, User $moderator, ?string $note = null): void
    {
        $before = $report->status->value;
        $report->update($this->reviewed($moderator, $note) + ['status' => $decision]);
        AuditLog::record("report.{$decision->value}", $report, ['before' => ['status' => $before], 'after' => ['status' => $decision->value]]);
        ($this->recompute)($report->identifier_id);
    }

    public function dispute(Dispute $dispute, DisputeStatus $decision, User $moderator, ?string $note = null): void
    {
        DB::transaction(function () use ($dispute, $decision, $moderator, $note) {
            $dispute->update($this->reviewed($moderator, $note) + ['status' => $decision]);
            if ($decision === DisputeStatus::Accepted) {
                // The number is cleared: its reports stop counting.
                $dispute->identifier->reports()
                    ->whereIn('status', [ReportStatus::Pending, ReportStatus::Accepted])
                    ->update(['status' => ReportStatus::Archived]);
            }
        });
        AuditLog::record("dispute.{$decision->value}", $dispute, ['after' => ['status' => $decision->value]]);
        ($this->recompute)($dispute->identifier_id);
    }

    /** Manual status; locked so automatic rules do not overwrite it (ARCHITECTURE §7.4). */
    public function lock(Identifier $identifier, IdentifierStatus $status, User $moderator): void
    {
        $before = $identifier->status->value;
        $identifier->update([
            'status' => $status,
            'status_source' => 'moderator',
            'status_locked' => true,
            'verified_at' => $status === IdentifierStatus::Verified ? now() : $identifier->verified_at,
        ]);
        AuditLog::record('identifier.locked', $identifier, ['before' => ['status' => $before], 'after' => ['status' => $status->value]]);
    }

    public function unlock(Identifier $identifier): void
    {
        $identifier->update(['status_locked' => false, 'status_source' => 'auto']);
        AuditLog::record('identifier.unlocked', $identifier);
        ($this->recompute)($identifier->id);
    }

    private function reviewed(User $moderator, ?string $note): array
    {
        return [
            'reviewed_by' => $moderator->id,
            'reviewed_at' => now(),
            'review_note' => $note,
            'evidence_purge_at' => now()->addDays(self::EVIDENCE_DAYS),
        ];
    }
}
