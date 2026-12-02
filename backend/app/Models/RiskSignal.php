<?php

namespace App\Models;

use App\Models\Concerns\AuditsChanges;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;

class RiskSignal extends Model
{
    use AuditsChanges;

    public const AUDIT_ACTION = 'rule.updated';

    protected $guarded = ['id'];

    protected function casts(): array
    {
        return ['weight' => 'float', 'is_override' => 'boolean', 'is_active' => 'boolean', 'condition' => 'array'];
    }

    public function modus(): BelongsToMany
    {
        return $this->belongsToMany(Modus::class, 'signal_modus');
    }
}
