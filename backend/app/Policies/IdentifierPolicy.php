<?php

namespace App\Policies;

use App\Enums\UserRole;

/** Review queue: admins and moderators. */
class IdentifierPolicy extends StaffPolicy
{
    protected array $roles = [UserRole::Admin, UserRole::Moderator];
}
