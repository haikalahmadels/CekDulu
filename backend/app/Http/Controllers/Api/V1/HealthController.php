<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use Illuminate\Http\JsonResponse;

class HealthController extends Controller
{
    public function __invoke(): JsonResponse
    {
        return response()->json([
            'data' => [
                'status' => 'ok',
                'time' => now()->utc()->toIso8601ZuluString(),
                // shortcut: no rules pack until M1, so null; RulesPackBuilder fills it then.
                'rules_version' => null,
                'fake_externals' => config('cekdulu.fake_externals'),
            ],
        ]);
    }
}
