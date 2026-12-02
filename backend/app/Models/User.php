<?php

namespace App\Models;

use App\Enums\AlertThreshold;
use App\Enums\UserRole;
use Database\Factories\UserFactory;
use Filament\Models\Contracts\FilamentUser;
use Filament\Panel;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Attributes\Hidden;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Illuminate\Support\Carbon;
use Laravel\Sanctum\HasApiTokens;

#[Fillable(['name', 'email', 'password', 'contact_phone_encrypted'])]
#[Hidden(['password', 'remember_token', 'contact_phone_encrypted'])]
class User extends Authenticatable implements FilamentUser
{
    /** @use HasFactory<UserFactory> */
    use HasApiTokens, HasFactory, Notifiable;

    /** PRD F-13 AC2: new accounts wait 24 hours before reporting (anti-abuse). */
    public const REPORT_COOLDOWN_HOURS = 24;

    /** Same defaults as the columns, so a model fresh from create() is complete. */
    protected $attributes = ['role' => 'user', 'is_active' => true, 'guardian_alert_threshold' => 'danger'];

    protected function casts(): array
    {
        return [
            'email_verified_at' => 'datetime',
            'password' => 'hashed',
            'role' => UserRole::class,
            'is_active' => 'boolean',
            'contact_phone_encrypted' => 'encrypted',
            'guardian_alert_threshold' => AlertThreshold::class,
            'guardian_paused_until' => 'datetime',
            'last_login_at' => 'datetime',
        ];
    }

    /** Only active admins and moderators reach the dashboard (PRD F-16 AC1). */
    public function canAccessPanel(Panel $panel): bool
    {
        return $this->is_active && in_array($this->role, [UserRole::Admin, UserRole::Moderator], true);
    }

    public function reports(): HasMany
    {
        return $this->hasMany(Report::class);
    }

    public function disputes(): HasMany
    {
        return $this->hasMany(Dispute::class);
    }

    public function canReportAt(): Carbon
    {
        return $this->created_at->copy()->addHours(self::REPORT_COOLDOWN_HOURS);
    }

    public function canReport(): bool
    {
        return $this->canReportAt()->isPast();
    }
}
