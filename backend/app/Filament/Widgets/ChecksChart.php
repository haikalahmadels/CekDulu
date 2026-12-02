<?php

namespace App\Filament\Widgets;

use Filament\Widgets\ChartWidget;
use Illuminate\Support\Facades\DB;

/** Checks per day and level from anonymous telemetry (PRD F-16 AC6). */
class ChecksChart extends ChartWidget
{
    protected ?string $heading = 'Pemeriksaan per hari, 14 hari terakhir';

    protected static ?int $sort = 3;

    protected function getType(): string
    {
        return 'bar';
    }

    protected function getData(): array
    {
        $days = collect(range(13, 0))->map(fn ($n) => now()->subDays($n)->toDateString());
        $rows = DB::table('telemetry_daily')->where('day', '>=', $days->first())
            ->selectRaw('day, level, sum(count) as n')->groupBy('day', 'level')->get()
            ->groupBy('level')->map(fn ($r) => $r->mapWithKeys(fn ($x) => [substr((string) $x->day, 0, 10) => (int) $x->n]));
        $levels = ['danger' => ['Bahaya', '#B3261E'], 'caution' => ['Waspada', '#B26A00'], 'safe' => ['Belum ada tanda bahaya', '#2E7D32']];

        return [
            'datasets' => collect($levels)->map(fn ($meta, $level) => [
                'label' => $meta[0],
                'backgroundColor' => $meta[1],
                'data' => $days->map(fn ($d) => $rows[$level][$d] ?? 0)->all(),
            ])->values()->all(),
            'labels' => $days->map(fn ($d) => substr($d, 5))->all(),
        ];
    }

    protected function getOptions(): array
    {
        return ['scales' => ['x' => ['stacked' => true], 'y' => ['stacked' => true]]];
    }
}
