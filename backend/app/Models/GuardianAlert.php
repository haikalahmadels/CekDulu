<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\MassPrunable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

/** Kind and level of a risky check only; never its content (PRD F-14 AC5). */
class GuardianAlert extends Model
{
    use MassPrunable;

    public const UPDATED_AT = null;

    protected $guarded = [];

    protected function casts(): array
    {
        return ['modus_codes' => 'array', 'occurred_at' => 'datetime'];
    }

    public function protectedUser(): BelongsTo
    {
        return $this->belongsTo(User::class, 'protected_user_id');
    }

    public function recipients(): HasMany
    {
        return $this->hasMany(GuardianAlertRecipient::class);
    }

    /** ERD §4.6: alerts are kept 30 days. */
    public function prunable(): Builder
    {
        return static::where('created_at', '<', now()->subDays(30));
    }
}
