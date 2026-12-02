<?php

namespace App\Actions\Guardian;

use App\Enums\AlertThreshold;
use App\Enums\GuardianLinkStatus;
use App\Models\GuardianAlert;
use App\Models\GuardianLink;
use App\Models\User;
use App\Services\Push\PushNotifier;
use Illuminate\Support\Facades\DB;

/** API.md §13 POST /guardian/alerts: tells active guardians about a risky check. */
class SendGuardianAlert
{
    public const SCAN_LABELS = [
        'apk' => 'file APK', 'link' => 'link', 'identifier' => 'nomor', 'text' => 'pesan', 'image' => 'screenshot',
    ];

    public function __construct(private readonly PushNotifier $push) {}

    /** @return array{int, array} HTTP status and data */
    public function __invoke(User $user, array $input): array
    {
        if ($old = GuardianAlert::where('client_event_id', $input['client_event_id'])->first()) {
            // Outbox retries are idempotent, but an event id is never another user's.
            abort_if($old->protected_user_id !== $user->id, 409);

            return [200, ['id' => $old->id, 'dispatched' => true, 'recipient_count' => $old->recipients()->count()]];
        }
        if ($user->guardian_paused_until?->isFuture()) {
            return [202, ['dispatched' => false, 'reason' => 'paused']];
        }
        if ($input['level'] === 'caution' && $user->guardian_alert_threshold === AlertThreshold::Danger) {
            return [202, ['dispatched' => false, 'reason' => 'below_threshold']];
        }
        $guardians = GuardianLink::with('guardian')->where('protected_user_id', $user->id)
            ->where('status', GuardianLinkStatus::Active)->get()->pluck('guardian');
        if ($guardians->isEmpty()) {
            return [202, ['dispatched' => false, 'reason' => 'no_guardians']];
        }

        $alert = DB::transaction(function () use ($user, $input, $guardians) {
            $alert = GuardianAlert::create([
                'protected_user_id' => $user->id,
                'client_event_id' => $input['client_event_id'],
                'scan_type' => $input['scan_type'],
                'level' => $input['level'],
                'modus_codes' => array_values($input['modus_codes'] ?? []),
                'occurred_at' => $input['occurred_at'],
            ]);
            foreach ($guardians as $g) {
                $alert->recipients()->create(['guardian_user_id' => $g->id]);
            }

            return $alert;
        });

        $level = $input['level'] === 'danger' ? 'BAHAYA' : 'WASPADA';
        $what = self::SCAN_LABELS[$input['scan_type']];
        foreach ($alert->recipients as $recipient) {
            $guardian = $guardians->firstWhere('id', $recipient->guardian_user_id);
            $sent = $this->push->send($guardian, 'guardian_alert', [
                'alert_id' => $alert->id, 'protected_name' => $user->name,
                'level' => $input['level'], 'scan_type' => $input['scan_type'],
            ], 'Peringatan dari CekDulu', "{$user->name} menemukan {$what} berisiko {$level}. Segera hubungi beliau.");
            $recipient->update([
                'push_status' => $sent ? 'sent' : 'failed',
                'push_attempts' => $recipient->push_attempts + 1,
                'sent_at' => $sent ? now() : null,
            ]);
        }

        return [202, ['id' => $alert->id, 'dispatched' => true, 'recipient_count' => $guardians->count()]];
    }

    public static function message(string $name, string $scanType, string $level): string
    {
        $label = $level === 'danger' ? 'BAHAYA' : 'WASPADA';

        return "{$name} baru saja memeriksa ".self::SCAN_LABELS[$scanType]." dengan risiko {$label}.";
    }
}
