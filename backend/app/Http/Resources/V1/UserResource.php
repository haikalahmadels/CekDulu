<?php

namespace App\Http\Resources\V1;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** API.md §9 objek User. */
class UserResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'name' => $this->name,
            'email' => $this->email,
            'contact_phone' => $this->contact_phone_encrypted,
            'role' => $this->role->value,
            'created_at' => $this->created_at->toIso8601ZuluString(),
            'can_report' => $this->canReport(),
            'can_report_at' => $this->canReport() ? null : $this->canReportAt()->toIso8601ZuluString(),
            'guardian' => [
                'alert_threshold' => $this->guardian_alert_threshold->value,
                'paused_until' => $this->guardian_paused_until?->toIso8601ZuluString(),
            ],
        ];
    }
}
