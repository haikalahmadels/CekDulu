<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\MorphTo;
use Illuminate\Support\Facades\Storage;

/** A proof image on the private disk (ARCHITECTURE §10.5). */
class Evidence extends Model
{
    protected $table = 'evidences';

    protected $guarded = ['id'];

    public const UPDATED_AT = null;

    protected static function booted(): void
    {
        // Polymorphic FKs have no DB cascade: remove the file with the row.
        static::deleting(fn (Evidence $e) => Storage::disk($e->disk)->delete($e->path));
    }

    public function evidenceable(): MorphTo
    {
        return $this->morphTo();
    }
}
