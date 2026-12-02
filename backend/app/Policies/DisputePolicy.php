<?php

namespace App\Policies;

use App\Enums\UserRole;

/** Review queue: admins and moderators. */
class DisputePolicy extends StaffPolicy
{
    protected array $roles = [UserRole::Admin, UserRole::Moderator];
}
