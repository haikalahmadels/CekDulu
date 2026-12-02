<?php

namespace App\Models;

use App\Enums\IdentifierStatus;
use App\Enums\IdentifierType;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

/** A reported number. Looked up only by blind_index; the raw value is encrypted (ARCHITECTURE §10.4). */
class Identifier extends Model
{
    protected $guarded = ['id'];

    // Never serialize the number itself.
    protected $hidden = ['value_encrypted', 'blind_index'];

    protected function casts(): array
    {
        return [
            'type' => IdentifierType::class,
            'status' => IdentifierStatus::class,
            'value_encrypted' => 'encrypted',
            'status_locked' => 'boolean',
            'last_reported_at' => 'datetime',
            'verified_at' => 'datetime',
        ];
    }

    public function institution(): BelongsTo
    {
        return $this->belongsTo(FinancialInstitution::class, 'financial_institution_id');
    }

    public function topModus(): BelongsTo
    {
        return $this->belongsTo(Modus::class, 'top_modus_id');
    }

    public function reports(): HasMany
    {
        return $this->hasMany(Report::class);
    }

    public function disputes(): HasMany
    {
        return $this->hasMany(Dispute::class);
    }
}
