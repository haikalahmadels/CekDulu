<?php

namespace App\Policies;

use App\Enums\UserRole;

/** Review queue: admins and moderators. */
class ReportPolicy extends StaffPolicy
{
    protected array $roles = [UserRole::Admin, UserRole::Moderator];
}
