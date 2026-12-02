<?php

namespace App\Actions\Guardian;

use App\Enums\GuardianLinkStatus as Status;
use App\Exceptions\ApiException;
use App\Models\GuardianInvite;
use App\Models\GuardianLink;
use App\Models\User;
use App\Services\Push\PushNotifier;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

/** Pairing a guardian with the person they look after (PRD F-14, API.md §13). */
class GuardianLinks
{
    public function __construct(private readonly PushNotifier $push) {}

    /** @return array{GuardianInvite, string} the invite and its plain code (shown once) */
    public function invite(User $protected): array
    {
        $this->ensureRoomForGuardian($protected);
        GuardianInvite::where('inviter_id', $protected->id)->where('status', 'active')->update(['status' => 'cancelled']);
        do {
            $code = str_pad((string) random_int(0, 999999), 6, '0', STR_PAD_LEFT);
        } while (GuardianInvite::usable()->where('code_hash', GuardianInvite::hashCode($code))->exists());

        $invite = GuardianInvite::create([
            'inviter_id' => $protected->id,
            'code_hash' => GuardianInvite::hashCode($code),
            'qr_token' => (string) Str::uuid(),
            'expires_at' => now()->addMinutes(GuardianInvite::TTL_MINUTES),
        ]);

        return [$invite, $code];
    }

    public function redeem(User $guardian, ?string $code, ?string $qrToken): GuardianLink
    {
        $link = DB::transaction(function () use ($guardian, $code, $qrToken) {
            $invite = GuardianInvite::usable()
                ->when($code !== null, fn ($q) => $q->where('code_hash', GuardianInvite::hashCode($code)))
                ->when($code === null, fn ($q) => $q->where('qr_token', $qrToken))
                ->lockForUpdate()->first()
                ?? throw new ApiException(410, 'INVITE_INVALID_OR_EXPIRED', 'Kode tidak berlaku atau sudah kedaluwarsa. Minta kode baru.');
            if ($invite->inviter_id === $guardian->id) {
                throw new ApiException(422, 'SELF_GUARDIAN_NOT_ALLOWED', 'Anda tidak bisa menjadi pendamping diri sendiri.');
            }
            $protected = User::findOrFail($invite->inviter_id);
            $existing = GuardianLink::where('protected_user_id', $protected->id)
                ->where('guardian_user_id', $guardian->id)->lockForUpdate()->first();
            if ($existing && $existing->status !== Status::Revoked) {
                throw new ApiException(409, 'ALREADY_LINKED', 'Anda sudah terhubung dengan orang ini.');
            }
            $this->ensureRoomForGuardian($protected);
            if (GuardianLink::where('guardian_user_id', $guardian->id)->where('status', Status::Active)->count() >= GuardianLink::MAX_PROTECTED) {
                throw new ApiException(409, 'GUARDIAN_LIMIT_REACHED', 'Anda sudah mendampingi '.GuardianLink::MAX_PROTECTED.' orang.');
            }

            $invite->update(['status' => 'redeemed', 'redeemed_by' => $guardian->id, 'redeemed_at' => now()]);
            // A revoked link is reused: one row per pair (ERD §4.6).
            $link = $existing ?? new GuardianLink(['protected_user_id' => $protected->id, 'guardian_user_id' => $guardian->id]);
            $link->fill([
                'guardian_invite_id' => $invite->id, 'status' => Status::PendingApproval,
                'approved_at' => null, 'revoked_at' => null, 'revoked_by' => null,
            ])->save();

            return $link;
        });

        $this->push->send($link->protectedUser, 'guardian_link_request',
            ['link_id' => $link->id, 'guardian_name' => $guardian->name],
            'Permintaan pendamping', "{$guardian->name} ingin menjadi pendamping Anda. Buka CekDulu untuk menyetujui.");

        return $link;
    }

    public function approve(User $protected, int $linkId): GuardianLink
    {
        $link = DB::transaction(function () use ($protected, $linkId) {
            $link = $this->pending($protected, $linkId);
            $this->ensureRoomForGuardian($protected);
            $link->update(['status' => Status::Active, 'approved_at' => now()]);

            return $link;
        });
        $this->push->send($link->guardian, 'guardian_link_approved',
            ['link_id' => $link->id, 'protected_name' => $protected->name],
            'Permintaan disetujui', "Anda sekarang pendamping {$protected->name}.");

        return $link;
    }

    public function decline(User $protected, int $linkId): void
    {
        $this->pending($protected, $linkId)
            ->update(['status' => Status::Revoked, 'revoked_at' => now(), 'revoked_by' => $protected->id]);
    }

    /** Either side may end an active link; the other side is told. */
    public function revoke(User $user, int $linkId): void
    {
        $link = GuardianLink::where('status', Status::Active)
            ->where(fn ($q) => $q->where('protected_user_id', $user->id)->orWhere('guardian_user_id', $user->id))
            ->findOrFail($linkId);
        $link->update(['status' => Status::Revoked, 'revoked_at' => now(), 'revoked_by' => $user->id]);
        $other = $link->guardian_user_id === $user->id ? $link->protectedUser : $link->guardian;
        $this->push->send($other, 'guardian_link_revoked', ['link_id' => $link->id, 'by_name' => $user->name],
            'Pendampingan berakhir', "{$user->name} mengakhiri pendampingan.");
    }

    private function pending(User $protected, int $linkId): GuardianLink
    {
        return GuardianLink::where('protected_user_id', $protected->id)
            ->where('status', Status::PendingApproval)->lockForUpdate()->findOrFail($linkId);
    }

    private function ensureRoomForGuardian(User $protected): void
    {
        if (GuardianLink::where('protected_user_id', $protected->id)->where('status', Status::Active)->count() >= GuardianLink::MAX_GUARDIANS) {
            throw new ApiException(409, 'GUARDIAN_LIMIT_REACHED', 'Anda sudah punya '.GuardianLink::MAX_GUARDIANS.' pendamping.');
        }
    }
}
