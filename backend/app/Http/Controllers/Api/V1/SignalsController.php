<?php

namespace App\Http\Controllers\Api\V1;

use App\Enums\IdentifierType;
use App\Http\Controllers\Controller;
use App\Http\Requests\Api\V1\SignalBatchRequest;
use App\Services\Signals\HashSignalService;
use App\Services\Signals\IdentifierSignalService;
use App\Services\Signals\LinkSignalService;
use Illuminate\Http\JsonResponse;

class SignalsController extends Controller
{
    private const MAX_URLS = 10;

    private const MAX_HASHES = 3;

    private const MAX_IDENTIFIERS = 10;

    private const BUDGET_SECONDS = 10;

    public function batch(
        SignalBatchRequest $request,
        LinkSignalService $links,
        HashSignalService $hashes,
        IdentifierSignalService $identifiers,
    ): JsonResponse {
        $urls = $request->input('urls', []);
        $apkHashes = $request->input('apk_hashes', []);
        $ids = $request->input('identifiers', []);
        if (count($urls) > self::MAX_URLS || count($apkHashes) > self::MAX_HASHES || count($ids) > self::MAX_IDENTIFIERS) {
            return response()->json(['error' => [
                'code' => 'PAYLOAD_TOO_LARGE',
                'message' => 'Terlalu banyak item. Maksimal 10 link, 10 nomor, dan 3 file per pemeriksaan.',
            ]], 413);
        }

        // shortcut: items run one after another inside a 10 s budget; most messages
        // carry 1–2 links. Run them concurrently if real messages need more.
        $deadline = microtime(true) + self::BUDGET_SECONDS;
        $results = [];
        // Local database only: always fast, so not budgeted.
        foreach ($ids as $item) {
            $results[] = ['ref' => $item['ref']] + $identifiers->check(
                IdentifierType::from($item['type']), $item['value'], $item['institution_code'] ?? null,
            );
        }
        foreach ($apkHashes as $item) {
            $results[] = ['ref' => $item['ref']] + (microtime(true) < $deadline
                ? $hashes->check($item['sha256'])
                : self::timedOut('apk_hash'));
        }
        foreach ($urls as $item) {
            $results[] = ['ref' => $item['ref']] + (microtime(true) < $deadline
                ? $links->check($item['url'])
                : self::timedOut('url'));
        }

        return response()->json(['data' => ['results' => $results]]);
    }

    private static function timedOut(string $kind): array
    {
        return ['kind' => $kind, 'status' => 'timeout', 'cached' => false, 'signals' => [], 'sources' => (object) []];
    }
}
