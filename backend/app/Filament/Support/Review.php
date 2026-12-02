<?php

namespace App\Filament\Support;

use App\Models\AuditLog;
use App\Models\Evidence;
use App\Models\Identifier;
use Closure;
use Filament\Actions\Action;
use Filament\Support\Icons\Heroicon;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Facades\URL;
use Illuminate\Support\HtmlString;

/** Pieces shared by the review screens (DESIGN §12, ARCHITECTURE §7.6). */
final class Review
{
    public const IDENTIFIER_STATUS = [
        'none' => 'Belum ada laporan',
        'reported' => 'Dilaporkan',
        'verified' => 'Terverifikasi',
        'under_review' => 'Ditinjau ulang',
        'cleared' => 'Dibersihkan',
    ];

    public const CASE_STATUS = [
        'pending' => 'Menunggu',
        'accepted' => 'Diterima',
        'rejected' => 'Ditolak',
        'archived' => 'Diarsipkan',
    ];

    public const IDENTIFIER_TYPE = [
        'phone' => 'Nomor HP',
        'bank_account' => 'Rekening',
        'ewallet' => 'E-wallet',
    ];

    public static function label(array $map, mixed $state): string
    {
        $value = $state instanceof \BackedEnum ? $state->value : (string) $state;

        return $map[$value] ?? $value;
    }

    public static function statusColor(mixed $state): string
    {
        return match ($state instanceof \BackedEnum ? $state->value : $state) {
            'verified', 'rejected' => 'danger',
            'reported', 'pending', 'under_review' => 'warning',
            'accepted', 'cleared' => 'success',
            default => 'gray',
        };
    }

    /**
     * Shows the full number. Decrypted only when the modal opens, and every
     * opening is written to the audit log (PRD F-16 AC3).
     *
     * @param  Closure(Model): Identifier  $identifierOf
     */
    public static function revealAction(Closure $identifierOf): Action
    {
        return Action::make('reveal')
            ->label('Tampilkan nomor lengkap')
            ->icon(Heroicon::OutlinedEye)
            ->color('gray')
            ->authorize('view')
            ->modalHeading('Nomor lengkap')
            ->modalDescription('Tampilan ini tercatat di log audit.')
            ->modalSubmitAction(false)
            ->modalCancelActionLabel('Tutup')
            ->modalContent(function (Model $record) use ($identifierOf) {
                $identifier = $identifierOf($record);
                AuditLog::record('identifier.revealed', $identifier);

                return new HtmlString('<p style="font-size:1.5rem;font-family:monospace">'.e($identifier->value_encrypted).'</p>');
            });
    }

    /** Links to proof images, each a 5-minute signed URL (ARCHITECTURE §10.5). */
    public static function evidenceLinks(Model $owner): HtmlString
    {
        $links = $owner->evidences->values()->map(fn (Evidence $e, int $i) => sprintf(
            '<a href="%s" target="_blank" rel="noopener" style="text-decoration:underline">Bukti %d</a>',
            e(URL::temporarySignedRoute('evidence.show', now()->addMinutes(5), ['evidence' => $e->id])),
            $i + 1,
        ));

        return new HtmlString($links->isEmpty() ? 'Tidak ada bukti' : $links->implode(' · '));
    }
}
