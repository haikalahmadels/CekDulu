<?php

namespace App\Filament\Widgets;

use App\Enums\DisputeStatus;
use App\Enums\IdentifierStatus;
use App\Enums\ReportStatus;
use App\Models\Dispute;
use App\Models\Identifier;
use App\Models\Report;
use Filament\Widgets\StatsOverviewWidget;
use Filament\Widgets\StatsOverviewWidget\Stat;

/** Review queue and turnaround (PRD F-16 AC6, DESIGN §12 Dasbor). */
class ReviewStats extends StatsOverviewWidget
{
    protected static ?int $sort = 1;

    protected function getStats(): array
    {
        $reviewed = Report::whereNotNull('reviewed_at')->where('reviewed_at', '>=', now()->subDays(30))
            ->get(['created_at', 'reviewed_at']);
        $minutes = $reviewed->avg(fn (Report $r) => $r->created_at->diffInMinutes($r->reviewed_at));
        $turnaround = match (true) {
            $minutes === null => '-',
            $minutes < 60 => round($minutes).' menit', // "0 jam" read like a bug
            default => number_format($minutes / 60, 1, ',', '.').' jam',
        };

        return [
            Stat::make('Laporan menunggu', Report::where('status', ReportStatus::Pending)->count()),
            Stat::make('Sanggahan menunggu', Dispute::where('status', DisputeStatus::Pending)->count()),
            Stat::make('Nomor terverifikasi', Identifier::where('status', IdentifierStatus::Verified)->count()),
            Stat::make('Rata-rata waktu tinjau (30 hari)', $turnaround),
        ];
    }
}
