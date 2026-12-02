<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;

/** A 10-minute invite made by the person who wants a guardian (ERD §4.6). */
class GuardianInvite extends Model
{
    public const TTL_MINUTES = 10;

    protected $guarded = [];

    protected function casts(): array
    {
        return ['expires_at' => 'datetime', 'redeemed_at' => 'datetime'];
    }

    public static function hashCode(string $code): string
    {
        return hash('sha256', $code);
    }

    public function scopeUsable(Builder $query): void
    {
        $query->where('status', 'active')->where('expires_at', '>', now());
    }
}
