<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

/** FCM token per (user, device) (API.md §10). */
class DeviceToken extends Model
{
    protected $guarded = [];

    protected function casts(): array
    {
        return ['last_seen_at' => 'datetime'];
    }
}
