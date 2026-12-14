<?php

namespace App\Filament\Resources\Reports;

use App\Actions\Moderation\ReviewCase;
use App\Enums\ReportStatus;
use App\Filament\Resources\Reports\Pages\ManageReports;
use App\Filament\Support\Review;
use App\Models\Report;
use BackedEnum;
use Filament\Actions\Action;
use Filament\Actions\BulkAction;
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
use Illuminate\Database\Eloquent\Collection;
use UnitEnum;

/** Antrean laporan (DESIGN §12, PRD F-16 AC2). */
class ReportResource extends Resource
{
    protected static ?string $model = Report::class;

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedFlag;

    protected static string|UnitEnum|null $navigationGroup = 'Peninjauan';

    protected static ?int $navigationSort = 1;

    protected static ?string $modelLabel = 'laporan';

    protected static ?string $pluralModelLabel = 'Laporan';

    public static function getNavigationBadge(): ?string
    {
        return (string) (Report::where('status', ReportStatus::Pending)->count() ?: '') ?: null;
    }

    public static function infolist(Schema $schema): Schema
    {
        return $schema->columns(2)->components([
            TextEntry::make('identifier.value_masked')->label('Nomor (tersamar)'),
            TextEntry::make('identifier.type')->label('Jenis')
                ->formatStateUsing(fn ($state) => Review::label(Review::IDENTIFIER_TYPE, $state)),
            TextEntry::make('identifier.institution.short_name')->label('Bank / e-wallet')->placeholder('-'),
            TextEntry::make('identifier.status')->label('Status nomor')->badge()
                ->formatStateUsing(fn ($state) => Review::label(Review::IDENTIFIER_STATUS, $state))
                ->color(fn ($state) => Review::statusColor($state)),
            TextEntry::make('identifier.reporter_count')->label('Pelapor unik (90 hari)'),
            TextEntry::make('identifier.report_count_total')->label('Total laporan untuk nomor ini'),
            TextEntry::make('modus.title')->label('Modus')->placeholder('-'),
            TextEntry::make('incident_date')->label('Tanggal kejadian')->date('j M Y')->placeholder('-'),
            TextEntry::make('chronology')->label('Kronologi')->columnSpanFull(),
            TextEntry::make('evidences')->label('Bukti')->columnSpanFull()
                ->state(fn (Report $record) => Review::evidenceLinks($record)),
            TextEntry::make('status')->label('Status laporan')->badge()
                ->formatStateUsing(fn ($state) => Review::label(Review::CASE_STATUS, $state))
                ->color(fn ($state) => Review::statusColor($state)),
            TextEntry::make('review_note')->label('Catatan peninjau (internal)')->placeholder('-'),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->modifyQueryUsing(fn ($query) => $query->with(['identifier.institution', 'modus', 'evidences']))
            ->defaultSort('created_at')
            ->columns([
                // Type under the number, so the actions fit at 1366-1440 px.
                TextColumn::make('identifier.value_masked')->label('Nomor')
                    ->description(fn (Report $r) => Review::label(Review::IDENTIFIER_TYPE, $r->identifier->type)),
                TextColumn::make('identifier.reporter_count')->label('Pelapor'),
                TextColumn::make('modus.title')->label('Modus')->wrap()->placeholder('-'),
                TextColumn::make('evidences_count')->counts('evidences')->label('Bukti'),
                TextColumn::make('status')->badge()
                    ->formatStateUsing(fn ($state) => Review::label(Review::CASE_STATUS, $state))
                    ->color(fn ($state) => Review::statusColor($state)),
                TextColumn::make('created_at')->label('Umur')->since()->sortable(),
            ])
            ->filters([
                SelectFilter::make('status')->options(Review::CASE_STATUS)->default('pending'),
            ])
            // Four inline actions overflowed the table; the decisions stay
            // visible, the rest go under ⋯ and a row click opens the report.
            ->recordAction('view')
            ->recordActions([
                self::decide('accept', 'Terima', ReportStatus::Accepted, 'success', Heroicon::OutlinedCheck),
                self::decide('reject', 'Tolak', ReportStatus::Rejected, 'danger', Heroicon::OutlinedXMark),
                ActionGroup::make([
                    ViewAction::make(),
                    Review::revealAction(fn (Report $r) => $r->identifier),
                ]),
            ])
            ->toolbarActions([
                self::decideMany('acceptSelected', 'Terima terpilih', ReportStatus::Accepted, 'success'),
                self::decideMany('rejectSelected', 'Tolak terpilih', ReportStatus::Rejected, 'danger'),
            ]);
    }

    private static function decide(string $name, string $label, ReportStatus $status, string $color, Heroicon $icon): Action
    {
        return Action::make($name)->label($label)->color($color)->icon($icon)
            ->authorize('update')
            ->visible(fn (Report $record) => $record->status === ReportStatus::Pending)
            ->schema([Textarea::make('note')->label('Catatan internal (opsional)')->maxLength(500)])
            ->action(fn (Report $record, array $data) => app(ReviewCase::class)
                ->report($record, $status, auth()->user(), $data['note'] ?? null))
            ->successNotificationTitle('Laporan diperbarui');
    }

    private static function decideMany(string $name, string $label, ReportStatus $status, string $color): BulkAction
    {
        return BulkAction::make($name)->label($label)->color($color)
            ->requiresConfirmation()
            ->authorize('update')
            ->action(fn (Collection $records) => $records
                ->where('status', ReportStatus::Pending)
                ->each(fn (Report $r) => app(ReviewCase::class)->report($r, $status, auth()->user())))
            ->deselectRecordsAfterCompletion();
    }

    public static function getPages(): array
    {
        return ['index' => ManageReports::route('/')];
    }
}
