<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

/** A published rules pack snapshot (ERD §4.3). */
class RulesVersion extends Model
{
    public const UPDATED_AT = null;

    protected $guarded = ['id'];

    public function triggeredBy(): BelongsTo
    {
        return $this->belongsTo(User::class, 'triggered_by');
    }

    public static function latestPublished(): ?self
    {
        return static::latest('id')->first();
    }
}
