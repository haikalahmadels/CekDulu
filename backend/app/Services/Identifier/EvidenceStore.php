<?php

namespace App\Services\Identifier;

use App\Models\Dispute;
use App\Models\Report;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use RuntimeException;

/**
 * Saves proof images privately with a random name and without metadata
 * (ARCHITECTURE §10.5): re-encoding with GD drops EXIF such as GPS location.
 */
class EvidenceStore
{
    public function store(Report|Dispute $owner, UploadedFile $file): void
    {
        $mime = $file->getMimeType();
        $image = match ($mime) {
            'image/jpeg' => @imagecreatefromjpeg($file->getRealPath()),
            'image/png' => @imagecreatefrompng($file->getRealPath()),
            'image/webp' => @imagecreatefromwebp($file->getRealPath()),
            default => false,
        };
        if ($image === false) {
            throw new RuntimeException('unreadable image');
        }

        ob_start();
        match ($mime) {
            'image/png' => imagepng($image),
            'image/webp' => imagewebp($image, null, 90),
            default => imagejpeg($image, null, 90),
        };
        $bytes = ob_get_clean();
        imagedestroy($image);

        $type = $owner instanceof Report ? 'report' : 'dispute';
        $ext = ['image/png' => 'png', 'image/webp' => 'webp'][$mime] ?? 'jpg';
        $path = "evidence/{$type}/{$owner->id}/".Str::uuid().".{$ext}";
        Storage::disk('local')->put($path, $bytes);

        $owner->evidences()->create([
            'disk' => 'local',
            'path' => $path,
            'mime' => $mime,
            'size_bytes' => strlen($bytes),
            'sha256' => hash('sha256', $bytes),
        ]);
    }
}
