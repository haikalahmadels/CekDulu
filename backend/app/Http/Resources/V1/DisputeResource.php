<?php

namespace App\Http\Resources\V1;

use App\Enums\DisputeStatus;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** API.md §12 objek Dispute. */
class DisputeResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'uuid' => $this->uuid,
            'identifier' => IdentifierSummary::of($this->identifier),
            'reason' => $this->reason,
            'status' => $this->status->value,
            'status_label' => match ($this->status) {
                DisputeStatus::Pending => 'Sedang ditinjau',
                DisputeStatus::Accepted => 'Diterima — nomor dibersihkan',
                DisputeStatus::Rejected => 'Ditolak',
            },
            'evidence_count' => $this->evidences()->count(),
            'created_at' => $this->created_at->toIso8601ZuluString(),
            'reviewed_at' => $this->reviewed_at?->toIso8601ZuluString(),
        ];
    }
}
