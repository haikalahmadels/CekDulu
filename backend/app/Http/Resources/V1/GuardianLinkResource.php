<?php

namespace App\Http\Resources\V1;

use App\Enums\GuardianLinkStatus;
use App\Models\GuardianLink;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** API.md §13 GuardianLink, seen by one of its two sides. */
class GuardianLinkResource extends JsonResource
{
    public function __construct(GuardianLink $link, private readonly User $viewer)
    {
        parent::__construct($link);
    }

    public function toArray(Request $request): array
    {
        $isGuardian = $this->guardian_user_id === $this->viewer->id;
        $other = $isGuardian ? $this->protectedUser : $this->guardian;

        return [
            'id' => $this->id,
            'status' => $this->status->value,
            'role' => $isGuardian ? 'guardian' : 'protected',
            'counterpart' => [
                'id' => $other->id,
                'name' => $other->name,
                // Only a guardian of an active link may call or message the person.
                'contact_phone' => $isGuardian && $this->status === GuardianLinkStatus::Active
                    ? $other->contact_phone_encrypted : null,
            ],
            'approved_at' => $this->approved_at?->toIso8601ZuluString(),
            'created_at' => $this->created_at->toIso8601ZuluString(),
        ];
    }
}
