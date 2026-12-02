<?php

namespace App\Http\Controllers;

use App\Enums\UserRole;
use App\Models\AuditLog;
use App\Models\Evidence;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Symfony\Component\HttpFoundation\StreamedResponse;

/** Serves a proof image to staff through a short-lived signed link (ARCHITECTURE §10.5). */
class EvidenceController extends Controller
{
    public function __invoke(Request $request, Evidence $evidence): StreamedResponse
    {
        $user = $request->user();
        abort_unless($user?->is_active && in_array($user->role, [UserRole::Admin, UserRole::Moderator], true), 403);

        AuditLog::record('evidence.viewed', $evidence);

        return Storage::disk($evidence->disk)->response($evidence->path, null, [
            'Content-Type' => $evidence->mime,
            'Cache-Control' => 'no-store, private',
        ]);
    }
}
