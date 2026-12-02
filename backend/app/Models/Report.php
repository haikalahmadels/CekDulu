<?php

namespace App\Models;

use App\Enums\ReportStatus;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\MorphMany;

class Report extends Model
{
    use HasUuids;

    protected $guarded = ['id'];

    // Moderator note stays internal (API.md §11).
    protected $hidden = ['review_note'];

    protected static function booted(): void
    {
        static::deleting(fn (Report $r) => $r->evidences->each->delete());
    }

    public function uniqueIds(): array
    {
        return ['uuid'];
    }

    public function getRouteKeyName(): string
    {
        return 'uuid';
    }

    protected function casts(): array
    {
        return [
            'status' => ReportStatus::class,
            'incident_date' => 'date',
            'evidence_consent' => 'boolean',
            'reviewed_at' => 'datetime',
            'evidence_purge_at' => 'datetime',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function identifier(): BelongsTo
    {
        return $this->belongsTo(Identifier::class);
    }

    public function modus(): BelongsTo
    {
        return $this->belongsTo(Modus::class);
    }

    public function evidences(): MorphMany
    {
        return $this->morphMany(Evidence::class, 'evidenceable');
    }
}
