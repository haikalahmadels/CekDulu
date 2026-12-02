<?php

namespace App\Filament\Resources\Users;

use App\Enums\UserRole;
use App\Filament\Resources\Users\Pages\ManageUsers;
use App\Models\AuditLog;
use App\Models\User;
use BackedEnum;
use Filament\Actions\EditAction;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\Toggle;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\IconColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;
use UnitEnum;

/** Accounts: role and activation (PRD F-16 AC7). */
class UserResource extends Resource
{
    protected static ?string $model = User::class;

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedUsers;

    protected static string|UnitEnum|null $navigationGroup = 'Sistem';

    protected static ?string $modelLabel = 'pengguna';

    protected static ?string $pluralModelLabel = 'Pengguna';

    public const ROLES = ['user' => 'Pengguna', 'moderator' => 'Moderator', 'admin' => 'Admin'];

    public static function form(Schema $schema): Schema
    {
        return $schema->columns(1)->components([
            TextInput::make('name')->label('Nama')->required()->maxLength(100),
            TextInput::make('email')->label('Email')->email()->required()->unique(ignoreRecord: true)->disabledOn('edit'),
            TextInput::make('password')->label('Kata sandi awal')->password()->required()->minLength(8)
                ->visibleOn('create'),
            Select::make('role')->label('Peran')->options(self::ROLES)->required()->default('moderator'),
            Toggle::make('is_active')->label('Aktif')->default(true)
                // An admin cannot lock themselves out.
                ->disabled(fn (?User $record) => $record?->is(auth()->user())),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->defaultSort('created_at', 'desc')
            ->modifyQueryUsing(fn ($query) => $query->withCount('reports'))
            ->columns([
                TextColumn::make('name')->label('Nama')->searchable(),
                TextColumn::make('email')->searchable(),
                TextColumn::make('role')->label('Peran')->badge()
                    ->formatStateUsing(fn ($state) => self::ROLES[$state instanceof UserRole ? $state->value : $state] ?? $state),
                IconColumn::make('is_active')->label('Aktif')->boolean(),
                TextColumn::make('reports_count')->label('Laporan')->sortable(),
                TextColumn::make('created_at')->label('Daftar')->since()->sortable(),
            ])
            ->filters([SelectFilter::make('role')->label('Peran')->options(self::ROLES)])
            ->recordActions([
                EditAction::make()
                    ->before(function (User $record, array $data) {
                        $after = array_intersect_key($data, array_flip(['role', 'is_active']));
                        $before = ['role' => $record->role->value, 'is_active' => $record->is_active];
                        if ($after != $before) {
                            AuditLog::record(($after['is_active'] ?? true) ? 'user.updated' : 'user.deactivated', $record,
                                ['before' => $before, 'after' => $after]);
                        }
                    })
                    ->after(function (User $record) {
                        // A deactivated account loses its app sessions at once.
                        if (! $record->is_active) {
                            $record->tokens()->delete();
                        }
                    }),
            ]);
    }

    public static function getPages(): array
    {
        return ['index' => ManageUsers::route('/')];
    }
}
