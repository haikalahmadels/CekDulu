<?php

namespace App\Filament\Resources\Moduses\Pages;

use App\Filament\Resources\Moduses\ModusResource;
use App\Models\Modus;
use App\Services\Rules\RulesPackBuilder;
use Filament\Actions\CreateAction;
use Filament\Resources\Pages\ManageRecords;

class ManageModuses extends ManageRecords
{
    protected static string $resource = ModusResource::class;

    protected function getHeaderActions(): array
    {
        return [
            CreateAction::make()->after(fn (Modus $record) => app(RulesPackBuilder::class)
                ->publish(auth()->user(), "Modus {$record->code} ditambahkan")),
        ];
    }
}
