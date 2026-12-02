<?php

namespace App\Http\Requests\Api\V1;

use App\Enums\IdentifierType;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

/** POST /signals/batch (API.md §8). Item-count limits are enforced as 413 in the controller. */
class SignalBatchRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'urls' => ['array', 'required_without_all:apk_hashes,identifiers'],
            'urls.*.ref' => ['required', 'string', 'max:20', 'distinct'],
            'urls.*.url' => ['required', 'string', 'max:2048'],
            'apk_hashes' => ['array', 'required_without_all:urls,identifiers'],
            'apk_hashes.*.ref' => ['required', 'string', 'max:20', 'distinct'],
            'apk_hashes.*.sha256' => ['required', 'string', 'regex:/^[a-fA-F0-9]{64}$/'],
            'identifiers' => ['array', 'required_without_all:urls,apk_hashes'],
            'identifiers.*.ref' => ['required', 'string', 'max:20', 'distinct'],
            'identifiers.*.type' => ['required', Rule::enum(IdentifierType::class)],
            'identifiers.*.value' => ['required', 'string', 'max:30'],
            'identifiers.*.institution_code' => [
                'nullable', 'required_unless:identifiers.*.type,phone', 'string',
                Rule::exists('financial_institutions', 'code')->where('is_active', true),
            ],
        ];
    }

    public function messages(): array
    {
        return [
            'required_without_all' => 'Kirim minimal satu link, nomor, atau hash APK.',
            'identifiers.*.institution_code.required_unless' => 'Pilih bank atau e-wallet untuk nomor ini.',
            'identifiers.*.institution_code.exists' => 'Bank atau e-wallet tidak dikenal.',
            'apk_hashes.*.sha256.regex' => 'SHA-256 harus 64 karakter heksadesimal.',
        ];
    }
}
