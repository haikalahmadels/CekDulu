<?php

namespace App\Policies;

use App\Enums\UserRole;
use App\Models\User;

/**
 * Admin panel permissions (ARCHITECTURE §7.6). Subclasses pick who may do what;
 * anything not granted is denied.
 */
abstract class StaffPolicy
{
    /** Roles allowed to list, view and act on records. */
    protected array $roles = [UserRole::Admin];

    protected bool $canCreate = false;

    public function viewAny(User $user): bool
    {
        return $this->allowed($user);
    }

    public function view(User $user): bool
    {
        return $this->allowed($user);
    }

    public function update(User $user): bool
    {
        return $this->allowed($user);
    }

    public function create(User $user): bool
    {
        return $this->canCreate && $this->allowed($user);
    }

    // Records are never deleted from the panel: history must stay traceable.
    public function delete(): bool
    {
        return false;
    }

    public function deleteAny(): bool
    {
        return false;
    }

    protected function allowed(User $user): bool
    {
        return $user->is_active && in_array($user->role, $this->roles, true);
    }
}
