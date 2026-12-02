<?php

namespace App\Filament\Widgets;

use App\Models\Modus;
use App\Models\Report;
use Filament\Widgets\ChartWidget;

/** Top scam types reported in the last 7 days (DESIGN §12). */
// shortcut: check-volume charts need the anonymous telemetry endpoint (F-17); add them with it.
class ReportsByModusChart extends ChartWidget
{
    protected ?string $heading = 'Laporan per modus, 7 hari terakhir';

    protected static ?int $sort = 2;

    protected function getType(): string
    {
        return 'bar';
    }

    protected function getData(): array
    {
        $counts = Report::where('created_at', '>=', now()->subDays(7))->whereNotNull('modus_id')
            ->selectRaw('modus_id, count(*) as n')->groupBy('modus_id')->orderByDesc('n')->limit(8)
            ->pluck('n', 'modus_id');
        $titles = Modus::whereIn('id', $counts->keys())->pluck('title', 'id');

        return [
            'datasets' => [['label' => 'Laporan', 'data' => $counts->values()->all(), 'backgroundColor' => '#0B5D57']],
            'labels' => $counts->keys()->map(fn ($id) => $titles[$id] ?? '-')->all(),
        ];
    }
}
