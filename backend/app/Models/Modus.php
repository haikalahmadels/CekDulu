<?php

namespace App\Models;

use App\Models\Concerns\AuditsChanges;
use Illuminate\Database\Eloquent\Model;

class Modus extends Model
{
    use AuditsChanges;

    public const AUDIT_ACTION = 'modus.updated';

    protected $table = 'modus';

    protected $guarded = ['id'];

    protected function casts(): array
    {
        return ['is_published' => 'boolean'];
    }
}
