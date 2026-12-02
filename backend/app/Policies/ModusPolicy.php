<?php

namespace App\Policies;

/** Admins only; admins may add new records. */
class ModusPolicy extends StaffPolicy
{
    protected bool $canCreate = true;
}
