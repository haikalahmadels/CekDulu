<?php

namespace App\Http\Requests\Api\V1;

use Illuminate\Foundation\Http\FormRequest;

/** POST /signals/batch (API.md §8). Item-count limits are enforced as 413 in the controller. */
class SignalBatchRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'urls' => ['array', 'required_without_all:apk_hashes'],
            'urls.*.ref' => ['required', 'string', 'max:20', 'distinct'],
            'urls.*.url' => ['required', 'string', 'max:2048'],
            'apk_hashes' => ['array', 'required_without_all:urls'],
            'apk_hashes.*.ref' => ['required', 'string', 'max:20', 'distinct'],
            'apk_hashes.*.sha256' => ['required', 'string', 'regex:/^[a-fA-F0-9]{64}$/'],
        ];
    }

    public function messages(): array
    {
        return [
            'required_without_all' => 'Kirim minimal satu link atau hash APK.',
            'apk_hashes.*.sha256.regex' => 'SHA-256 harus 64 karakter heksadesimal.',
        ];
    }
}
