<?php

namespace App\Http\Controllers\Api\V1;

use App\Actions\Reports\RecomputeIdentifierStatus;
use App\Actions\Reports\SubmitReport;
use App\Enums\ReportStatus;
use App\Http\Controllers\Controller;
use App\Http\Requests\Api\V1\ReportRequest;
use App\Http\Resources\V1\ReportResource;
use App\Models\Report;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Http\Response;
use Illuminate\Validation\ValidationException;

/** API.md §11 */
class ReportController extends Controller
{
    public function store(ReportRequest $request, SubmitReport $submit): JsonResponse
    {
        return (new ReportResource($submit($request->user(), $request->validated())))->response()->setStatusCode(201);
    }

    public function mine(Request $request): AnonymousResourceCollection
    {
        $reports = $request->user()->reports()
            ->with(['identifier.institution', 'modus'])
            ->when($request->query('status'), fn ($q, $s) => $q->where('status', $s))
            ->latest()
            ->paginate(min((int) $request->query('per_page', 20), 50));

        return ReportResource::collection($reports);
    }

    public function show(Request $request, string $uuid): ReportResource
    {
        return new ReportResource($this->own($request, $uuid));
    }

    public function destroy(Request $request, string $uuid, RecomputeIdentifierStatus $recompute): Response
    {
        $report = $this->own($request, $uuid);
        if ($report->status !== ReportStatus::Pending) {
            throw ValidationException::withMessages(['report' => 'Laporan yang sudah ditinjau tidak dapat ditarik.']);
        }
        $identifierId = $report->identifier_id;
        $report->delete();
        $recompute($identifierId);

        return response()->noContent();
    }

    /** Someone else's report is a 404 too, so existence is not revealed. */
    private function own(Request $request, string $uuid): Report
    {
        return $request->user()->reports()->with(['identifier.institution', 'modus'])
            ->where('uuid', $uuid)->firstOrFail();
    }
}
