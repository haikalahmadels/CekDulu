<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\RulesVersion;
use App\Services\Rules\RulesPackBuilder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Response;

/** API.md §7: the app checks the version on start and downloads the pack only when it changed. */
class RulesController extends Controller
{
    public function version(RulesPackBuilder $builder): JsonResponse
    {
        $v = $this->current($builder);

        return response()->json(['data' => [
            'version' => $v->version,
            'checksum' => $v->checksum,
            'published_at' => $v->created_at->toIso8601ZuluString(),
        ]]);
    }

    public function pack(Request $request, RulesPackBuilder $builder): Response
    {
        $v = $this->current($builder);
        $etag = "\"{$v->checksum}\"";
        if (trim((string) $request->header('If-None-Match')) === $etag) {
            return response('', 304)->header('ETag', $etag);
        }

        // Not wrapped in "data", so the app can store it as is.
        return response($v->pack_json, 200, ['Content-Type' => 'application/json', 'ETag' => $etag]);
    }

    private function current(RulesPackBuilder $builder): RulesVersion
    {
        return RulesVersion::latestPublished() ?? $builder->publish(summary: 'Versi awal');
    }
}
