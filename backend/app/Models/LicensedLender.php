<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class LicensedLender extends Model
{
    protected $guarded = ['id'];

    protected function casts(): array
    {
        return ['is_active' => 'boolean'];
    }

    /** Same idea as the app's LenderMatcher.normalize: letters only, look-alike digits mapped. */
    public static function normalize(string $name): string
    {
        $swapped = strtr(strtolower($name), ['0' => 'o', '1' => 'i', '3' => 'e', '4' => 'a', '5' => 's', '7' => 't', '8' => 'b']);

        return preg_replace('/[^a-z]/', '', $swapped);
    }
}
