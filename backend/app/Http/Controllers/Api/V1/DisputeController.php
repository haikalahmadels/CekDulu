<?php

namespace App\Http\Controllers\Api\V1;

use App\Actions\Disputes\SubmitDispute;
use App\Http\Controllers\Controller;
use App\Http\Requests\Api\V1\DisputeRequest;
use App\Http\Resources\V1\DisputeResource;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

/** API.md §12 */
class DisputeController extends Controller
{
    public function store(DisputeRequest $request, SubmitDispute $submit): JsonResponse
    {
        return (new DisputeResource($submit($request->user(), $request->validated())))->response()->setStatusCode(201);
    }

    public function mine(Request $request): AnonymousResourceCollection
    {
        return DisputeResource::collection(
            $request->user()->disputes()->with('identifier.institution')->latest()
                ->paginate(min((int) $request->query('per_page', 20), 50)),
        );
    }

    public function show(Request $request, string $uuid): DisputeResource
    {
        return new DisputeResource(
            $request->user()->disputes()->with('identifier.institution')->where('uuid', $uuid)->firstOrFail(),
        );
    }
}
