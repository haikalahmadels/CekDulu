<?php

namespace App\Http\Resources\V1;

use App\Models\Identifier;

/** Masked identifier as shown to reporters (never the raw number). */
final class IdentifierSummary
{
    public static function of(Identifier $identifier): array
    {
        return [
            'type' => $identifier->type->value,
            'institution' => $identifier->institution
                ? ['code' => $identifier->institution->code, 'short_name' => $identifier->institution->short_name]
                : null,
            'masked' => $identifier->value_masked,
            'status' => $identifier->status->value,
        ];
    }
}
