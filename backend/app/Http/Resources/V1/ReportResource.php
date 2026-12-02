<?php

namespace App\Http\Resources\V1;

use App\Enums\IdentifierStatus;
use App\Enums\ReportStatus;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** API.md §11 objek Report. */
class ReportResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $verified = $this->identifier->status === IdentifierStatus::Verified;

        return [
            'uuid' => $this->uuid,
            'identifier' => IdentifierSummary::of($this->identifier),
            'modus' => $this->modus ? ['code' => $this->modus->code, 'title' => $this->modus->title] : null,
            'chronology' => $this->chronology,
            'incident_date' => $this->incident_date?->toDateString(),
            'status' => $this->status->value,
            'status_label' => match (true) {
                $this->status === ReportStatus::Rejected => 'Ditolak',
                $this->status === ReportStatus::Archived => 'Diarsipkan (nomor telah disanggah)',
                $verified => 'Terverifikasi',
                $this->status === ReportStatus::Accepted => 'Diterima',
                default => 'Menunggu peninjauan',
            },
            'evidence_count' => $this->evidences()->count(),
            'created_at' => $this->created_at->toIso8601ZuluString(),
            'reviewed_at' => $this->reviewed_at?->toIso8601ZuluString(),
        ];
    }
}
