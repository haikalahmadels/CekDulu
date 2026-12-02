<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

/** API.md §14: anonymous counts for the admin dashboard (PRD F-17 AC6). */
class TelemetryController extends Controller
{
    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'events' => ['required', 'array', 'min:1', 'max:50'],
            'events.*.day' => ['required', 'date_format:Y-m-d', 'after_or_equal:'.now()->subDays(7)->toDateString(), 'before_or_equal:'.now()->addDay()->toDateString()],
            'events.*.scan_type' => ['required', Rule::in(['apk', 'link', 'identifier', 'text', 'image'])],
            'events.*.level' => ['required', Rule::in(['safe', 'caution', 'danger'])],
            'events.*.confidence' => ['required', Rule::in(['low', 'medium', 'high'])],
            'events.*.offline' => ['required', 'boolean'],
            'events.*.modus_codes' => ['sometimes', 'array', 'max:2'],
            'events.*.modus_codes.*' => ['string', 'max:40', 'regex:/^MOD_[A-Z0-9_]+$/'],
        ]);

        // Only validated fields are read, so anything extra the client sent is dropped.
        $daily = [];
        $modus = [];
        foreach ($data['events'] as $e) {
            $key = [$e['day'], $e['scan_type'], $e['level'], $e['confidence'], (bool) $e['offline']];
            $daily[implode('|', $key)] = [...$key, ($daily[implode('|', $key)][5] ?? 0) + 1];
            foreach (array_unique($e['modus_codes'] ?? []) as $code) {
                $modus["{$e['day']}|{$code}"] = [$e['day'], $code, ($modus["{$e['day']}|{$code}"][2] ?? 0) + 1];
            }
        }

        DB::transaction(function () use ($daily, $modus) {
            foreach ($daily as [$day, $type, $level, $confidence, $offline, $n]) {
                $row = ['day' => $day, 'scan_type' => $type, 'level' => $level, 'confidence' => $confidence, 'offline' => $offline];
                DB::table('telemetry_daily')->insertOrIgnore($row + ['count' => 0]);
                DB::table('telemetry_daily')->where($row)->increment('count', $n);
            }
            foreach ($modus as [$day, $code, $n]) {
                DB::table('telemetry_modus_daily')->insertOrIgnore(['day' => $day, 'modus_code' => $code, 'count' => 0]);
                DB::table('telemetry_modus_daily')->where(['day' => $day, 'modus_code' => $code])->increment('count', $n);
            }
        });

        return response()->json(['data' => ['accepted' => count($data['events'])]], 202);
    }
}
