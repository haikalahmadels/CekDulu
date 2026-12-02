<?php

namespace App\Filament\Resources\Moduses;

use App\Filament\Resources\Moduses\Pages\ManageModuses;
use App\Models\Modus;
use App\Services\Rules\RulesPackBuilder;
use BackedEnum;
use Filament\Actions\EditAction;
use Filament\Forms\Components\Textarea;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\Toggle;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\IconColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;
use UnitEnum;

/** Scam types shown in results and the modus library (PRD F-15, F-16 AC5). */
class ModusResource extends Resource
{
    protected static ?string $model = Modus::class;

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedBookOpen;

    protected static string|UnitEnum|null $navigationGroup = 'Konten';

    protected static ?string $modelLabel = 'modus';

    protected static ?string $pluralModelLabel = 'Modus penipuan';

    public static function form(Schema $schema): Schema
    {
        return $schema->columns(1)->components([
            TextInput::make('code')->label('Kode')->required()->maxLength(40)
                ->regex('/^MOD_[A-Z0-9_]+$/')->unique(ignoreRecord: true)
                ->disabledOn('edit')->helperText('Contoh: MOD_APK_UNDANGAN'),
            TextInput::make('title')->label('Judul')->required()->maxLength(120),
            Textarea::make('summary')->label('Ringkasan')->required()->maxLength(300),
            Textarea::make('characteristics')->label('Ciri-ciri')->rows(4),
            Textarea::make('prevention')->label('Cara menghindari')->rows(4),
            Textarea::make('if_victim')->label('Jika telanjur menjadi korban')->rows(4),
            Textarea::make('example_message')->label('Contoh pesan (fiktif)')->rows(3),
            Toggle::make('is_published')->label('Ditampilkan di aplikasi')->default(true),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->defaultSort('sort_order')
            ->columns([
                TextColumn::make('code')->label('Kode')->fontFamily('mono'),
                TextColumn::make('title')->label('Judul')->searchable(),
                IconColumn::make('is_published')->label('Tampil')->boolean(),
            ])
            ->recordActions([
                EditAction::make()->after(fn (Modus $record) => app(RulesPackBuilder::class)
                    ->publish(auth()->user(), "Modus {$record->code} diubah")),
            ]);
    }

    public static function getPages(): array
    {
        return ['index' => ManageModuses::route('/')];
    }
}
