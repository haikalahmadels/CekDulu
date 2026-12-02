<?php

namespace App\Models;

use App\Enums\InstitutionType;
use Illuminate\Database\Eloquent\Model;

class FinancialInstitution extends Model
{
    protected $guarded = ['id'];

    protected function casts(): array
    {
        return ['type' => InstitutionType::class, 'ocr_keywords' => 'array', 'is_active' => 'boolean'];
    }
}
