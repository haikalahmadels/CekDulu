<?php

namespace App\Http\Controllers\Api\V1;

use App\Actions\Guardian\GuardianLinks;
use App\Actions\Guardian\SendGuardianAlert;
use App\Enums\GuardianLinkStatus;
use App\Exceptions\ApiException;
use App\Http\Controllers\Controller;
use App\Http\Resources\V1\GuardianLinkResource;
use App\Models\GuardianAlertRecipient;
use App\Models\GuardianInvite;
use App\Models\GuardianLink;
use App\Models\Modus;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Validation\Rule;

/** API.md §13 Mode Pendamping. protected = person looked after; guardian = pendamping. */
class GuardianController extends Controller
{
    public function overview(Request $request): JsonResponse
    {
        $user = $request->user();
        $links = GuardianLink::with(['protectedUser', 'guardian'])
            ->where('status', '!=', GuardianLinkStatus::Revoked)
            ->where(fn ($q) => $q->where('protected_user_id', $user->id)->orWhere('guardian_user_id', $user->id))
            ->latest('id')->get();
        $view = fn ($set) => $set->map(fn ($l) => new GuardianLinkResource($l, $user))->values();
        $mine = $links->where('protected_user_id', $user->id);
        $invite = GuardianInvite::usable()->where('inviter_id', $user->id)->latest('id')->first();

        return response()->json(['data' => [
            'as_protected' => [
                'alert_threshold' => $user->guardian_alert_threshold->value,
                'paused_until' => $user->guardian_paused_until?->isFuture() ? $user->guardian_paused_until->toIso8601ZuluString() : null,
                'active_invite' => $invite ? ['id' => $invite->id, 'expires_at' => $invite->expires_at->toIso8601ZuluString()] : null,
                'links' => $view($mine->where('status', GuardianLinkStatus::Active)),
                'pending_approvals' => $view($mine->where('status', GuardianLinkStatus::PendingApproval)),
            ],
            'as_guardian' => [
                'links' => $view($links->where('guardian_user_id', $user->id)),
                'unread_alert_count' => $this->alertsFor($user)->whereNull('read_at')->count(),
            ],
            'limits' => ['max_guardians' => GuardianLink::MAX_GUARDIANS, 'max_protected' => GuardianLink::MAX_PROTECTED],
        ]]);
    }

    public function settings(Request $request): JsonResponse
    {
        $data = $request->validate([
            'alert_threshold' => ['sometimes', Rule::in(['danger', 'caution'])],
            'paused_until' => ['sometimes', 'nullable', 'date', 'after:now', 'before_or_equal:'.now()->addDays(7)->toIso8601String()],
        ]);
        $user = $request->user();
        if (array_key_exists('alert_threshold', $data)) {
            $user->guardian_alert_threshold = $data['alert_threshold'];
        }
        if (array_key_exists('paused_until', $data)) {
            $user->guardian_paused_until = $data['paused_until'];
        }
        $user->save();

        return response()->json(['data' => [
            'alert_threshold' => $user->guardian_alert_threshold->value,
            'paused_until' => $user->guardian_paused_until?->toIso8601ZuluString(),
        ]]);
    }

    public function createInvite(Request $request, GuardianLinks $links): JsonResponse
    {
        [$invite, $code] = $links->invite($request->user());

        return response()->json(['data' => [
            'id' => $invite->id,
            'code' => $code,
            'qr_payload' => "cekdulu://guardian/join?t={$invite->qr_token}",
            'expires_at' => $invite->expires_at->toIso8601ZuluString(),
        ]], 201);
    }

    public function cancelInvite(Request $request, int $id): Response
    {
        GuardianInvite::where('inviter_id', $request->user()->id)->where('status', 'active')
            ->findOrFail($id)->update(['status' => 'cancelled']);

        return response()->noContent();
    }

    public function redeem(Request $request, GuardianLinks $links): JsonResponse
    {
        $data = $request->validate([
            'code' => ['required_without:qr_token', 'nullable', 'digits:6'],
            'qr_token' => ['required_without:code', 'nullable', 'uuid'],
        ]);
        $code = $data['code'] ?? null;
        $link = $links->redeem($request->user(), $code, $code === null ? $data['qr_token'] : null);

        return response()->json(['data' => new GuardianLinkResource($link, $request->user())], 201);
    }

    public function approve(Request $request, GuardianLinks $links, int $id): JsonResponse
    {
        return response()->json(['data' => new GuardianLinkResource($links->approve($request->user(), $id), $request->user())]);
    }

    public function decline(Request $request, GuardianLinks $links, int $id): Response
    {
        $links->decline($request->user(), $id);

        return response()->noContent();
    }

    public function revoke(Request $request, GuardianLinks $links, int $id): Response
    {
        $links->revoke($request->user(), $id);

        return response()->noContent();
    }

    public function storeAlert(Request $request, SendGuardianAlert $send): JsonResponse
    {
        $allowed = ['client_event_id', 'scan_type', 'level', 'modus_codes', 'occurred_at'];
        // PRD F-14 AC5: no message text, numbers, links or file names may ride along.
        if ($extra = array_diff(array_keys($request->all()), $allowed)) {
            throw new ApiException(422, 'VALIDATION_FAILED', 'Data yang dikirim belum valid.',
                ['fields' => array_fill_keys(array_values($extra), ['Field ini tidak diizinkan.'])]);
        }
        $data = $request->validate([
            'client_event_id' => ['required', 'uuid'],
            'scan_type' => ['required', Rule::in(array_keys(SendGuardianAlert::SCAN_LABELS))],
            'level' => ['required', Rule::in(['caution', 'danger'])],
            'modus_codes' => ['sometimes', 'array', 'max:2'],
            'modus_codes.*' => ['string', Rule::exists('modus', 'code')],
            'occurred_at' => ['required', 'date', 'before_or_equal:'.now()->addMinute()->toIso8601String(), 'after_or_equal:'.now()->subDay()->toIso8601String()],
        ]);
        [$status, $body] = $send($request->user(), $data);

        return response()->json(['data' => $body], $status);
    }

    public function alerts(Request $request): JsonResponse
    {
        $request->validate(['protected_user_id' => ['sometimes', 'integer']]);
        $page = $this->alertsFor($request->user())
            ->with('alert.protectedUser')
            ->when($request->boolean('unread_only'), fn ($q) => $q->whereNull('read_at'))
            ->when($request->query('protected_user_id'), fn ($q, $id) => $q->whereHas('alert', fn ($a) => $a->where('protected_user_id', $id)))
            ->orderByDesc('guardian_alert_id')
            ->paginate(min((int) $request->query('per_page', 20), 50));
        $titles = Modus::pluck('title', 'code');

        return response()->json([
            'data' => $page->getCollection()->map(function (GuardianAlertRecipient $r) use ($titles) {
                $a = $r->alert;
                $p = $a->protectedUser;

                return [
                    'id' => $a->id,
                    'protected_user' => ['id' => $p->id, 'name' => $p->name, 'contact_phone' => $p->contact_phone_encrypted],
                    'scan_type' => $a->scan_type,
                    'level' => $a->level,
                    'modus' => collect($a->modus_codes)->map(fn ($c) => ['code' => $c, 'title' => $titles[$c] ?? $c])->values(),
                    'message' => SendGuardianAlert::message($p->name, $a->scan_type, $a->level),
                    'occurred_at' => $a->occurred_at->toIso8601ZuluString(),
                    'read_at' => $r->read_at?->toIso8601ZuluString(),
                ];
            }),
            'meta' => [
                'current_page' => $page->currentPage(), 'per_page' => $page->perPage(),
                'total' => $page->total(), 'last_page' => $page->lastPage(),
            ],
        ]);
    }

    public function readAlert(Request $request, int $id): Response
    {
        $this->alertsFor($request->user())->where('guardian_alert_id', $id)->firstOrFail()
            ->update(['read_at' => now()]);

        return response()->noContent();
    }

    /** Alerts for this guardian, only from people they still look after. */
    private function alertsFor(User $guardian)
    {
        return GuardianAlertRecipient::where('guardian_user_id', $guardian->id)
            ->whereHas('alert', fn ($a) => $a->whereIn('protected_user_id', GuardianLink::where('guardian_user_id', $guardian->id)
                ->where('status', GuardianLinkStatus::Active)->select('protected_user_id')));
    }
}
