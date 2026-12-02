<?php

namespace App\Models;

use App\Enums\GuardianLinkStatus;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class GuardianLink extends Model
{
    public const MAX_GUARDIANS = 3;

    public const MAX_PROTECTED = 5;

    protected $guarded = [];

    protected function casts(): array
    {
        return [
            'status' => GuardianLinkStatus::class,
            'approved_at' => 'datetime',
            'revoked_at' => 'datetime',
        ];
    }

    public function protectedUser(): BelongsTo
    {
        return $this->belongsTo(User::class, 'protected_user_id');
    }

    public function guardian(): BelongsTo
    {
        return $this->belongsTo(User::class, 'guardian_user_id');
    }
}
