<?php

namespace App\Policies;

/** Admins only; admins may add new records. */
class UserPolicy extends StaffPolicy
{
    protected bool $canCreate = true;
}
