<?php

namespace Database\Seeders;

use App\Models\FinancialInstitution;
use App\Models\Modus;
use App\Services\Rules\RulesPack;
use Illuminate\Database\Seeder;

/** Banks, e-wallets and modus, read from the rules pack so app and server agree. */
class ReferenceDataSeeder extends Seeder
{
    public function run(RulesPack $rules): void
    {
        foreach ($rules->base()['institutions'] as $i) {
            FinancialInstitution::updateOrCreate(['code' => $i['code']], [
                'name' => $i['name'],
                'short_name' => $i['short_name'],
                'type' => $i['type'],
                'account_length_min' => $i['account_length']['min'] ?? null,
                'account_length_max' => $i['account_length']['max'] ?? null,
                'ocr_keywords' => $i['ocr_keywords'],
            ]);
        }
        foreach ($rules->base()['modus'] as $order => $m) {
            Modus::updateOrCreate(['code' => $m['code']], [
                'title' => $m['title'],
                'summary' => $m['summary'],
                'characteristics' => $m['characteristics'] ?? null,
                'prevention' => $m['prevention'] ?? null,
                'if_victim' => $m['if_victim'] ?? null,
                'example_message' => $m['example_message'] ?? null,
                'sort_order' => $order,
            ]);
        }
    }
}
