<?php

namespace App\Actions\Reports;

use App\Enums\DisputeStatus;
use App\Enums\IdentifierStatus;
use App\Enums\ReportStatus;
use App\Models\Identifier;
use Illuminate\Support\Facades\DB;

/**
 * The only automatic writer of identifiers.status (ARCHITECTURE §7.4, ERD §6.3).
 */
// shortcut: runs inline after each change instead of a queued job; it is one indexed
// count, and the local demo then needs no queue worker. Queue it if it gets heavier.
class RecomputeIdentifierStatus
{
    public const VERIFY_REPORTERS = 3;

    public const WINDOW_DAYS = 90;

    public function __invoke(int $identifierId): void
    {
        DB::transaction(function () use ($identifierId) {
            $identifier = Identifier::lockForUpdate()->find($identifierId);
            if ($identifier === null) {
                return;
            }

            $active = $identifier->reports()
                ->whereIn('status', [ReportStatus::Pending, ReportStatus::Accepted])
                ->where('created_at', '>=', now()->subDays(self::WINDOW_DAYS));
            $reporters = (clone $active)->distinct()->count('user_id');

            $identifier->reporter_count = $reporters;
            $identifier->report_count_total = $identifier->reports()->count();
            $identifier->last_reported_at = $identifier->reports()->max('created_at');
            $identifier->top_modus_id = (clone $active)->whereNotNull('modus_id')
                ->selectRaw('modus_id, count(*) as n')->groupBy('modus_id')
                ->orderByDesc('n')->value('modus_id');

            $disputes = $identifier->disputes();
            $status = match (true) {
                (clone $disputes)->where('status', DisputeStatus::Pending)->exists() => IdentifierStatus::UnderReview,
                (clone $disputes)->where('status', DisputeStatus::Accepted)->exists() => IdentifierStatus::Cleared,
                $identifier->status_locked => $identifier->status,
                $reporters >= self::VERIFY_REPORTERS => IdentifierStatus::Verified,
                $reporters >= 1 => IdentifierStatus::Reported,
                default => IdentifierStatus::None,
            };
            if ($status === IdentifierStatus::Verified && $identifier->status !== IdentifierStatus::Verified) {
                $identifier->verified_at = now();
                $identifier->status_source = 'auto';
            }
            $identifier->status = $status;
            $identifier->save();
        });
    }
}
