<?php

namespace App\Filament\Resources\Users\Pages;

use App\Filament\Resources\Users\UserResource;
use App\Models\AuditLog;
use App\Models\User;
use Filament\Actions\CreateAction;
use Filament\Resources\Pages\ManageRecords;

class ManageUsers extends ManageRecords
{
    protected static string $resource = UserResource::class;

    protected function getHeaderActions(): array
    {
        return [
            CreateAction::make()->label('Tambah akun staf')
                ->using(fn (array $data) => User::forceCreate($data))
                ->after(fn (User $record) => AuditLog::record('user.created', $record, ['after' => ['role' => $record->role->value]])),
        ];
    }
}
