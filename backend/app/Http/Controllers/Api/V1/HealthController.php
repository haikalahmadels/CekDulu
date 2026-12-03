<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\RulesVersion;
use Illuminate\Http\JsonResponse;

class HealthController extends Controller
{
    public function __invoke(): JsonResponse
    {
        return response()->json([
            'data' => [
                'status' => 'ok',
                'time' => now()->utc()->toIso8601ZuluString(),
                'rules_version' => RulesVersion::latestPublished()?->version,
                'fake_externals' => config('cekdulu.fake_externals'),
            ],
        ]);
    }
}
