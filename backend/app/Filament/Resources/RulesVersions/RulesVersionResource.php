<?php

namespace App\Filament\Resources\RulesVersions;

use App\Filament\Resources\RulesVersions\Pages\ManageRulesVersions;
use App\Models\RulesVersion;
use BackedEnum;
use Filament\Actions\Action;
use Filament\Resources\Resource;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;
use UnitEnum;

/** Published rules packs, newest first (DESIGN §12 "Versi aturan"). Read-only. */
class RulesVersionResource extends Resource
{
    protected static ?string $model = RulesVersion::class;

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedArchiveBox;

    protected static string|UnitEnum|null $navigationGroup = 'Aturan';

    protected static ?string $modelLabel = 'versi aturan';

    protected static ?string $pluralModelLabel = 'Versi aturan';

    public static function table(Table $table): Table
    {
        return $table
            ->defaultSort('id', 'desc')
            ->columns([
                TextColumn::make('version')->label('Versi')->fontFamily('mono'),
                TextColumn::make('change_summary')->label('Perubahan')->wrap()->placeholder('-'),
                TextColumn::make('triggeredBy.name')->label('Oleh')->placeholder('Sistem'),
                TextColumn::make('created_at')->label('Terbit')->dateTime('j M Y H:i'),
            ])
            ->recordActions([
                Action::make('download')->label('Unduh JSON')->icon(Heroicon::OutlinedArrowDownTray)
                    ->authorize('view')
                    ->action(fn (RulesVersion $record) => response()->streamDownload(
                        fn () => print ($record->pack_json),
                        "cekdulu-rules-{$record->version}.json",
                        ['Content-Type' => 'application/json'],
                    )),
            ]);
    }

    public static function getPages(): array
    {
        return ['index' => ManageRulesVersions::route('/')];
    }
}
