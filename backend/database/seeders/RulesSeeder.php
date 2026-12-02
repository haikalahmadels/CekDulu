<?php

namespace Database\Seeders;

use App\Models\Modus;
use App\Models\RiskSignal;
use App\Services\Rules\LenderImporter;
use App\Services\Rules\RulesPack;
use App\Services\Rules\RulesPackBuilder;
use Illuminate\Database\Seeder;
use Illuminate\Support\Carbon;

/**
 * Signals and combos (PRD §7.3–7.4) and the OJK lender list into the database,
 * then the first published rules version (ERD §8.2 seeders 3, 8, 11).
 */
class RulesSeeder extends Seeder
{
    public const LENDER_CSV = 'database/data/ojk_lpbbti_2026-08-14.csv';

    public function run(RulesPack $rules, LenderImporter $lenders, RulesPackBuilder $builder): void
    {
        $base = $rules->base();
        $modusIds = Modus::pluck('id', 'code');
        $rows = [
            ...array_map(fn ($s) => $s + ['is_combo' => false], $base['signals']),
            ...array_map(fn ($c) => $c + ['is_combo' => true], $base['combos']),
        ];
        foreach ($rows as $order => $s) {
            $signal = RiskSignal::updateOrCreate(['code' => $s['code']], [
                'category' => $s['is_combo'] ? 'combo' : $s['category'],
                'title' => $s['title'],
                'explanation' => $s['explanation'],
                'technical_note' => $s['technical_note'] ?? null,
                'weight' => $s['weight'],
                'is_override' => $s['override'] ?? false,
                'condition' => $s['is_combo'] ? ['all_of' => $s['all_of']] : null,
                'sort_order' => $order,
            ]);
            $signal->modus()->sync($modusIds->only($s['modus'] ?? [])->values());
        }

        $lenders->import(base_path(self::LENDER_CSV), basename(self::LENDER_CSV), Carbon::parse('2026-08-14'));
        $builder->publish(summary: 'Versi awal dari data bawaan');
    }
}
