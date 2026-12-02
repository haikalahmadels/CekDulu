<?php

namespace App\Filament\Resources\Identifiers;

use App\Actions\Moderation\ReviewCase;
use App\Enums\IdentifierStatus;
use App\Filament\Resources\Identifiers\Pages\ManageIdentifiers;
use App\Filament\Support\Review;
use App\Models\Identifier;
use BackedEnum;
use Filament\Actions\Action;
use Filament\Forms\Components\Select;
use Filament\Resources\Resource;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\IconColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;
use UnitEnum;

/** Reported numbers with a manual, locked status (ARCHITECTURE §7.4). */
class IdentifierResource extends Resource
{
    protected static ?string $model = Identifier::class;

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedHashtag;

    protected static string|UnitEnum|null $navigationGroup = 'Peninjauan';

    protected static ?int $navigationSort = 2;

    protected static ?string $modelLabel = 'nomor';

    protected static ?string $pluralModelLabel = 'Nomor dilaporkan';

    public static function table(Table $table): Table
    {
        return $table
            ->modifyQueryUsing(fn ($query) => $query->with('institution')->withCount(['reports', 'disputes']))
            ->defaultSort('reporter_count', 'desc')
            ->columns([
                TextColumn::make('value_masked')->label('Nomor'),
                TextColumn::make('type')->label('Jenis')
                    ->formatStateUsing(fn ($state) => Review::label(Review::IDENTIFIER_TYPE, $state)),
                TextColumn::make('institution.short_name')->label('Bank / e-wallet')->placeholder('-'),
                TextColumn::make('status')->badge()
                    ->formatStateUsing(fn ($state) => Review::label(Review::IDENTIFIER_STATUS, $state))
                    ->color(fn ($state) => Review::statusColor($state)),
                IconColumn::make('status_locked')->label('Dikunci')->boolean(),
                TextColumn::make('reporter_count')->label('Pelapor (90 hari)')->sortable(),
                TextColumn::make('reports_count')->label('Laporan'),
                TextColumn::make('disputes_count')->label('Sanggahan'),
                TextColumn::make('last_reported_at')->label('Laporan terakhir')->since()->sortable(),
            ])
            ->filters([
                SelectFilter::make('status')->options(Review::IDENTIFIER_STATUS),
            ])
            ->recordActions([
                Action::make('lock')->label('Tetapkan status')->icon(Heroicon::OutlinedLockClosed)
                    ->authorize('update')
                    ->schema([
                        Select::make('status')->label('Status')->required()
                            ->options(Review::IDENTIFIER_STATUS),
                    ])
                    ->modalDescription('Status yang ditetapkan moderator dikunci dan tidak diubah aturan otomatis.')
                    ->action(fn (Identifier $record, array $data) => app(ReviewCase::class)
                        ->lock($record, IdentifierStatus::from($data['status']), auth()->user())),
                Action::make('unlock')->label('Buka kunci')->icon(Heroicon::OutlinedLockOpen)->color('gray')
                    ->authorize('update')
                    ->requiresConfirmation()
                    ->visible(fn (Identifier $record) => $record->status_locked)
                    ->action(fn (Identifier $record) => app(ReviewCase::class)->unlock($record)),
                Review::revealAction(fn (Identifier $i) => $i),
            ]);
    }

    public static function getPages(): array
    {
        return ['index' => ManageIdentifiers::route('/')];
    }
}
