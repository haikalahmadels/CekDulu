<?php

namespace App\Filament\Widgets;

use Filament\Widgets\StatsOverviewWidget;
use Filament\Widgets\StatsOverviewWidget\Stat;
use Illuminate\Support\Facades\DB;

/** Checks per kind over 30 days, and how many found danger (PRD F-16 AC6). */
class ChecksByType extends StatsOverviewWidget
{
    protected static ?int $sort = 4;

    protected function getStats(): array
    {
        $rows = DB::table('telemetry_daily')->where('day', '>=', now()->subDays(30)->toDateString())
            ->selectRaw("scan_type, sum(count) as total, sum(case when level = 'danger' then count else 0 end) as danger")
            ->groupBy('scan_type')->get()->keyBy('scan_type');
        $labels = ['apk' => 'File APK', 'link' => 'Link', 'text' => 'Pesan', 'identifier' => 'Nomor', 'image' => 'Screenshot'];

        return collect($labels)->map(fn ($label, $type) => Stat::make(
            "{$label} (30 hari)",
            (int) ($rows[$type]->total ?? 0),
        )->description(((int) ($rows[$type]->danger ?? 0)).' berbahaya'))->values()->all();
    }
}
