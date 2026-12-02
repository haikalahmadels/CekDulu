<?php

namespace App\Services\Rules;

use App\Models\AuditLog;
use App\Models\LenderImport;
use App\Models\LicensedLender;
use App\Models\User;
use Carbon\CarbonInterface;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

/**
 * Imports the OJK licensed-lender list from CSV (PRD F-07 AC1, ERD §4.4).
 * Columns (header row, any order): platform, company, website [, license].
 * Lenders missing from the new file are deactivated, not deleted.
 */
class LenderImporter
{
    public function __construct(private readonly RulesPackBuilder $builder) {}

    /** @return list<array{platform: string, company: ?string, website: ?string, license: ?string}> */
    public function parse(string $path): array
    {
        $handle = fopen($path, 'r');
        $header = array_map(fn ($h) => strtolower(trim((string) $h, " \t\n\r\0\x0B\xEF\xBB\xBF")), fgetcsv($handle) ?: []);
        if (! in_array('platform', $header, true)) {
            throw ValidationException::withMessages(['file' => 'CSV harus punya kolom "platform" (nama platform).']);
        }
        $rows = [];
        while (($line = fgetcsv($handle)) !== false) {
            $row = array_combine($header, array_pad($line, count($header), null));
            $name = trim((string) ($row['platform'] ?? ''));
            if ($name === '') {
                continue;
            }
            $rows[] = [
                'platform' => mb_substr($name, 0, 150),
                'company' => trim((string) ($row['company'] ?? '')) ?: null,
                'website' => trim((string) ($row['website'] ?? '')) ?: null,
                'license' => trim((string) ($row['license'] ?? '')) ?: null,
            ];
        }
        fclose($handle);
        if ($rows === []) {
            throw ValidationException::withMessages(['file' => 'CSV tidak berisi baris data.']);
        }

        return $rows;
    }

    public function import(string $path, string $filename, CarbonInterface $sourceDate, ?User $by = null): LenderImport
    {
        $rows = $this->parse($path);

        $import = DB::transaction(function () use ($rows, $filename, $sourceDate, $by) {
            $import = LenderImport::create([
                'original_filename' => mb_substr($filename, 0, 191),
                'source_date' => $sourceDate,
                'rows_imported' => count($rows),
                'imported_by' => $by?->id,
            ]);
            $seen = [];
            foreach ($rows as $row) {
                $key = LicensedLender::normalize($row['platform']);
                $seen[] = $key;
                LicensedLender::updateOrCreate(['normalized_name' => $key], [
                    'lender_import_id' => $import->id,
                    'name' => $row['platform'],
                    'company_name' => $row['company'],
                    'website' => $row['website'],
                    'license_status' => 'berizin',
                    'is_active' => true,
                ]);
            }
            LicensedLender::whereNotIn('normalized_name', $seen)->update(['is_active' => false]);

            return $import;
        });

        AuditLog::record('lenders.imported', $import, ['after' => ['rows' => count($rows), 'source_date' => $sourceDate->toDateString()]]);
        $this->builder->publish($by, "Impor pinjol berizin: {$import->rows_imported} baris (data {$sourceDate->toDateString()})");

        return $import;
    }
}
