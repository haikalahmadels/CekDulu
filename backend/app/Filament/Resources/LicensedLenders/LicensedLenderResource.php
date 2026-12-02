<?php

namespace App\Filament\Resources\LicensedLenders;

use App\Filament\Resources\LicensedLenders\Pages\ManageLicensedLenders;
use App\Models\LicensedLender;
use BackedEnum;
use Filament\Resources\Resource;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\IconColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\TernaryFilter;
use Filament\Tables\Table;
use UnitEnum;

/** OJK licensed lenders; changed only by CSV import (PRD F-07 AC1, F-16 AC5). */
class LicensedLenderResource extends Resource
{
    protected static ?string $model = LicensedLender::class;

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedBuildingLibrary;

    protected static string|UnitEnum|null $navigationGroup = 'Konten';

    protected static ?string $modelLabel = 'pinjol berizin';

    protected static ?string $pluralModelLabel = 'Pinjol berizin';

    public static function table(Table $table): Table
    {
        return $table
            ->defaultSort('name')
            ->columns([
                TextColumn::make('name')->label('Platform')->searchable()->sortable(),
                TextColumn::make('company_name')->label('Perusahaan')->searchable(),
                TextColumn::make('website')->label('Situs')->url(fn ($state) => $state, true)->limit(35),
                IconColumn::make('is_active')->label('Aktif')->boolean(),
            ])
            ->filters([TernaryFilter::make('is_active')->label('Aktif')->default(true)]);
    }

    public static function getPages(): array
    {
        return ['index' => ManageLicensedLenders::route('/')];
    }
}
