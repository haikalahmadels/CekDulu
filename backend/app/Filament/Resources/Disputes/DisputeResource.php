<?php

namespace App\Filament\Resources\Disputes;

use App\Actions\Moderation\ReviewCase;
use App\Enums\DisputeStatus;
use App\Filament\Resources\Disputes\Pages\ManageDisputes;
use App\Filament\Support\Review;
use App\Models\Dispute;
use BackedEnum;
use Filament\Actions\Action;
use Filament\Actions\ActionGroup;
use Filament\Actions\ViewAction;
use Filament\Forms\Components\Textarea;
use Filament\Infolists\Components\TextEntry;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;
use UnitEnum;

/** Sanggahan (PRD F-13, F-16 AC2). Accepting clears the number and archives its reports. */
class DisputeResource extends Resource
{
    protected static ?string $model = Dispute::class;

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedScale;

    protected static string|UnitEnum|null $navigationGroup = 'Peninjauan';

    protected static ?int $navigationSort = 3;

    protected static ?string $modelLabel = 'sanggahan';

    protected static ?string $pluralModelLabel = 'Sanggahan';

    public static function getNavigationBadge(): ?string
    {
        return (string) (Dispute::where('status', DisputeStatus::Pending)->count() ?: '') ?: null;
    }

    public static function infolist(Schema $schema): Schema
    {
        return $schema->columns(2)->components([
            TextEntry::make('identifier.value_masked')->label('Nomor (tersamar)'),
            TextEntry::make('identifier.type')->label('Jenis')
                ->formatStateUsing(fn ($state) => Review::label(Review::IDENTIFIER_TYPE, $state)),
            TextEntry::make('identifier.reporter_count')->label('Pelapor unik (90 hari)'),
            TextEntry::make('identifier.status')->label('Status nomor')->badge()
                ->formatStateUsing(fn ($state) => Review::label(Review::IDENTIFIER_STATUS, $state))
                ->color(fn ($state) => Review::statusColor($state)),
            TextEntry::make('reason')->label('Alasan')->columnSpanFull(),
            TextEntry::make('contact_note')->label('Kontak')->placeholder('-'),
            TextEntry::make('evidences')->label('Bukti')
                ->state(fn (Dispute $record) => Review::evidenceLinks($record)),
            TextEntry::make('review_note')->label('Catatan peninjau (internal)')->placeholder('-'),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->modifyQueryUsing(fn ($query) => $query->with(['identifier', 'evidences']))
            ->defaultSort('created_at')
            ->columns([
                TextColumn::make('identifier.value_masked')->label('Nomor'),
                TextColumn::make('identifier.reporter_count')->label('Pelapor'),
                TextColumn::make('reason')->label('Alasan')->limit(90)->wrap(),
                TextColumn::make('status')->badge()
                    ->formatStateUsing(fn ($state) => Review::label(Review::CASE_STATUS, $state))
                    ->color(fn ($state) => Review::statusColor($state)),
                TextColumn::make('created_at')->label('Umur')->since()->sortable(),
            ])
            ->filters([
                SelectFilter::make('status')->options(array_slice(Review::CASE_STATUS, 0, 3, true))->default('pending'),
            ])
            ->recordAction('view')
            ->recordActions([
                self::decide('accept', 'Terima', DisputeStatus::Accepted, 'success', Heroicon::OutlinedCheck)
                    ->tooltip('Nomor dibersihkan dari status dilaporkan')
                    ->modalDescription('Nomor ini akan dibersihkan dari status dilaporkan.'),
                self::decide('reject', 'Tolak', DisputeStatus::Rejected, 'danger', Heroicon::OutlinedXMark),
                ActionGroup::make([
                    ViewAction::make(),
                    Review::revealAction(fn (Dispute $d) => $d->identifier),
                ]),
            ]);
    }

    private static function decide(string $name, string $label, DisputeStatus $status, string $color, Heroicon $icon): Action
    {
        return Action::make($name)->label($label)->color($color)->icon($icon)
            ->authorize('update')
            ->requiresConfirmation()
            ->visible(fn (Dispute $record) => $record->status === DisputeStatus::Pending)
            ->schema([Textarea::make('note')->label('Catatan internal (opsional)')->maxLength(500)])
            ->action(fn (Dispute $record, array $data) => app(ReviewCase::class)
                ->dispute($record, $status, auth()->user(), $data['note'] ?? null))
            ->successNotificationTitle('Sanggahan diperbarui');
    }

    public static function getPages(): array
    {
        return ['index' => ManageDisputes::route('/')];
    }
}
