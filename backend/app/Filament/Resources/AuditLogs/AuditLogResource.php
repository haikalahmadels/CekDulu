<?php

namespace App\Filament\Resources\AuditLogs;

use App\Enums\UserRole;
use App\Filament\Resources\AuditLogs\Pages\ManageAuditLogs;
use App\Models\AuditLog;
use BackedEnum;
use Filament\Resources\Resource;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;
use Illuminate\Database\Eloquent\Builder;
use UnitEnum;

/** Read-only audit trail (ERD §4.8); moderators see only their own entries. */
class AuditLogResource extends Resource
{
    protected static ?string $model = AuditLog::class;

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedClipboardDocumentList;

    protected static string|UnitEnum|null $navigationGroup = 'Sistem';

    protected static ?string $modelLabel = 'log audit';

    protected static ?string $pluralModelLabel = 'Log audit';

    public static function getEloquentQuery(): Builder
    {
        $query = parent::getEloquentQuery()->with('actor');
        $user = auth()->user();

        return $user?->role === UserRole::Admin ? $query : $query->where('actor_id', $user?->id);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->defaultSort('id', 'desc')
            ->columns([
                TextColumn::make('created_at')->label('Waktu')->dateTime('j M Y H:i:s'),
                TextColumn::make('actor.name')->label('Pelaku')->placeholder('Sistem'),
                TextColumn::make('actor_role')->label('Peran')->placeholder('-'),
                TextColumn::make('action')->label('Aksi')->badge()->searchable(),
                TextColumn::make('subject_type')->label('Objek')->formatStateUsing(fn ($state, AuditLog $record) => class_basename($state)."#{$record->subject_id}"),
                TextColumn::make('changes')->label('Perubahan')->limit(60)
                    ->formatStateUsing(fn ($state) => is_array($state) ? json_encode($state, JSON_UNESCAPED_UNICODE) : $state),
                TextColumn::make('ip_address')->label('IP')->toggleable(isToggledHiddenByDefault: true),
            ])
            ->filters([
                SelectFilter::make('action')->label('Aksi')
                    ->options(fn () => AuditLog::query()->distinct()->orderBy('action')->pluck('action', 'action')->all()),
            ]);
    }

    public static function getPages(): array
    {
        return ['index' => ManageAuditLogs::route('/')];
    }
}
