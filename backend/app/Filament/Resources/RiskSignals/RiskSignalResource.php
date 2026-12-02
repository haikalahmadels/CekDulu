<?php

namespace App\Filament\Resources\RiskSignals;

use App\Filament\Resources\RiskSignals\Pages\ManageRiskSignals;
use App\Models\RiskSignal;
use App\Services\Rules\RulesPackBuilder;
use BackedEnum;
use Filament\Actions\EditAction;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\Slider;
use Filament\Forms\Components\Textarea;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\Toggle;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\IconColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Columns\ToggleColumn;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;
use UnitEnum;

/**
 * Risk signals and combos (PRD F-16 AC4): weight, on/off and wording. Every save
 * publishes a new rules version the app downloads. Codes are fixed: they are
 * referenced by app and server code, so none are created or deleted here.
 */
class RiskSignalResource extends Resource
{
    protected static ?string $model = RiskSignal::class;

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedAdjustmentsHorizontal;

    protected static string|UnitEnum|null $navigationGroup = 'Aturan';

    protected static ?string $modelLabel = 'sinyal risiko';

    protected static ?string $pluralModelLabel = 'Sinyal risiko';

    public static function form(Schema $schema): Schema
    {
        return $schema->columns(1)->components([
            TextInput::make('code')->label('Kode')->disabled(),
            TextInput::make('title')->label('Judul awam')->required()->maxLength(120),
            Textarea::make('explanation')->label('Penjelasan awam')->required()->maxLength(500),
            Textarea::make('technical_note')->label('Catatan teknis')->maxLength(500),
            Slider::make('weight')->label('Bobot (0–1)')->range(0, 1)->step(0.005)->required()
                ->helperText('Diabaikan bila sinyal ini penentu (override).'),
            Toggle::make('is_override')->label('Penentu: skor minimal 85'),
            Toggle::make('is_active')->label('Aktif'),
            Select::make('modus')->label('Modus terkait')->multiple()
                ->relationship('modus', 'title')->preload(),
        ]);
    }

    public static function table(Table $table): Table
    {
        $publish = fn (RiskSignal $record, string $what) => app(RulesPackBuilder::class)
            ->publish(auth()->user(), "Sinyal {$record->code}: {$what}");

        return $table
            ->defaultSort('sort_order')
            ->columns([
                TextColumn::make('code')->label('Kode')->searchable()->fontFamily('mono'),
                TextColumn::make('category')->label('Kategori')->badge(),
                TextColumn::make('title')->label('Judul')->limit(40)->searchable(),
                TextColumn::make('weight')->label('Bobot')->numeric(3)->sortable(),
                IconColumn::make('is_override')->label('Penentu')->boolean(),
                ToggleColumn::make('is_active')->label('Aktif')
                    ->afterStateUpdated(fn (RiskSignal $record, bool $state) => $publish($record, $state ? 'diaktifkan' : 'dinonaktifkan')),
            ])
            ->filters([
                SelectFilter::make('category')->label('Kategori')->options([
                    'apk' => 'APK', 'link' => 'Link', 'identifier' => 'Nomor', 'text' => 'Teks', 'combo' => 'Kombinasi',
                ]),
            ])
            ->recordActions([
                // Published after the modus relation is saved, so the pack includes it.
                EditAction::make()->after(fn (RiskSignal $record) => $publish($record, 'diubah')),
            ]);
    }

    public static function getPages(): array
    {
        return ['index' => ManageRiskSignals::route('/')];
    }
}
