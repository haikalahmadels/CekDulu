<?php

namespace App\Services\Rules;

use App\Models\LenderImport;
use App\Models\LicensedLender;
use App\Models\Modus;
use App\Models\RiskSignal;
use App\Models\RulesVersion;
use App\Models\User;

/**
 * Builds the rules pack the app downloads (ARCHITECTURE §8.4): the base file plus
 * what admins manage in the database (signals and combos, modus, licensed lenders).
 */
class RulesPackBuilder
{
    public function __construct(private readonly string $basePath) {}

    public function build(): array
    {
        $pack = json_decode(file_get_contents($this->basePath), true, flags: JSON_THROW_ON_ERROR);
        unset($pack['version'], $pack['checksum']);

        $signals = RiskSignal::with('modus:id,code')->where('is_active', true)
            ->orderBy('sort_order')->orderBy('id')->get();
        if ($signals->isNotEmpty()) {
            $modusOf = fn (RiskSignal $s) => $s->modus->sortBy('id')->pluck('code')->values()->all();
            $pack['signals'] = $signals->where('category', '!=', 'combo')->map(fn (RiskSignal $s) => [
                'code' => $s->code,
                'category' => $s->category,
                'weight' => round($s->weight, 3),
                'override' => $s->is_override,
                'title' => $s->title,
                'explanation' => $s->explanation,
                'technical_note' => $s->technical_note,
                'modus' => $modusOf($s),
            ])->values()->all();
            $pack['combos'] = $signals->where('category', 'combo')->map(fn (RiskSignal $s) => [
                'code' => $s->code,
                'weight' => round($s->weight, 3),
                'title' => $s->title,
                'explanation' => $s->explanation,
                'all_of' => $s->condition['all_of'] ?? [],
                'modus' => $modusOf($s),
            ])->values()->all();
        }

        $modus = Modus::where('is_published', true)->orderBy('sort_order')->orderBy('id')->get();
        if ($modus->isNotEmpty()) {
            $pack['modus'] = $modus->map(fn (Modus $m) => array_filter([
                'code' => $m->code,
                'title' => $m->title,
                'summary' => $m->summary,
                'characteristics' => $m->characteristics,
                'prevention' => $m->prevention,
                'if_victim' => $m->if_victim,
                'example_message' => $m->example_message,
                'icon' => $m->icon,
            ], fn ($v) => $v !== null))->values()->all();
        }

        $import = LenderImport::latest('id')->first();
        if ($import) {
            $pack['lenders'] = [
                'source_date' => $import->source_date->toDateString(),
                'sample' => false,
                'source' => $pack['lenders']['source'] ?? null,
                'source_url' => $pack['lenders']['source_url'] ?? null,
                'items' => LicensedLender::where('is_active', true)->orderBy('id')->get()
                    ->map(fn (LicensedLender $l) => [
                        'name' => $l->name,
                        'company_name' => $l->company_name,
                        'status' => $l->license_status,
                        'website' => $l->website,
                    ])->all(),
            ];
        }

        return $pack;
    }

    /** Publishes a new version only when the content changed (ERD §6.4). */
    public function publish(?User $by = null, ?string $summary = null): RulesVersion
    {
        $pack = $this->build();
        $checksum = hash('sha256', json_encode($pack, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES));
        $latest = RulesVersion::latestPublished();
        if ($latest && $latest->checksum === $checksum) {
            return $latest;
        }

        $today = now()->format('Y.m.d');
        $n = RulesVersion::where('version', 'like', "{$today}-%")->count() + 1;
        $version = "{$today}-{$n}";

        $created = RulesVersion::create([
            'version' => $version,
            'checksum' => $checksum,
            'pack_json' => json_encode(
                ['version' => $version, 'checksum' => $checksum] + $pack,
                JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES,
            ),
            'triggered_by' => $by?->id,
            'change_summary' => $summary ? mb_substr($summary, 0, 255) : null,
        ]);
        app(RulesPack::class)->forget(); // checks in this process use the new rules at once

        return $created;
    }
}
