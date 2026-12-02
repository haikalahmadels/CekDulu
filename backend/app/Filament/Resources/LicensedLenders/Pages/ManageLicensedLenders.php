<?php

namespace App\Filament\Resources\LicensedLenders\Pages;

use App\Filament\Resources\LicensedLenders\LicensedLenderResource;
use App\Models\LenderImport;
use App\Models\LicensedLender;
use App\Services\Rules\LenderImporter;
use Filament\Actions\Action;
use Filament\Forms\Components\DatePicker;
use Filament\Forms\Components\FileUpload;
use Filament\Notifications\Notification;
use Filament\Resources\Pages\ManageRecords;
use Filament\Support\Icons\Heroicon;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Storage;

class ManageLicensedLenders extends ManageRecords
{
    protected static string $resource = LicensedLenderResource::class;

    public function getSubheading(): ?string
    {
        $last = LenderImport::latest('id')->first();

        return $last ? "Data OJK per {$last->source_date->translatedFormat('j F Y')} · {$last->rows_imported} penyelenggara" : null;
    }

    protected function getHeaderActions(): array
    {
        return [
            Action::make('import')->label('Impor CSV')->icon(Heroicon::OutlinedArrowUpTray)
                ->visible(fn () => auth()->user()?->can('update', LicensedLender::class))
                ->modalDescription('Kolom wajib: platform. Opsional: company, website. Pinjol yang tidak ada di file baru dinonaktifkan.')
                ->schema([
                    FileUpload::make('file')->label('File CSV')->required()
                        ->acceptedFileTypes(['text/csv', 'text/plain', 'application/vnd.ms-excel'])
                        ->maxSize(2048)->disk('local')->directory('lender-imports')->storeFileNamesIn('original_name'),
                    DatePicker::make('source_date')->label('Tanggal data OJK')->required()->maxDate(now()),
                ])
                ->action(function (array $data) {
                    $path = Storage::disk('local')->path($data['file']);
                    try {
                        $import = app(LenderImporter::class)->import(
                            $path, $data['original_name'] ?? basename($path), Carbon::parse($data['source_date']), auth()->user(),
                        );
                    } finally {
                        Storage::disk('local')->delete($data['file']);
                    }
                    Notification::make()->success()
                        ->title("{$import->rows_imported} pinjol diimpor; aturan versi baru diterbitkan.")->send();
                }),
        ];
    }
}
