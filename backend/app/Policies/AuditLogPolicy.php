<?php

namespace App\Policies;

use App\Enums\UserRole;
use App\Models\User;

/** Read-only for staff; moderators see only their own entries (scoped in the resource). */
class AuditLogPolicy extends StaffPolicy
{
    protected array $roles = [UserRole::Admin, UserRole::Moderator];

    public function update(User $user): bool
    {
        return false;
    }
}
