<?php

namespace App\Http\Requests\Api\V1;

use App\Enums\IdentifierType;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

/** POST /disputes (API.md §12). */
class DisputeRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'identifier_type' => ['required', Rule::enum(IdentifierType::class)],
            'identifier_value' => ['required', 'string', 'max:30'],
            'institution_code' => [
                'nullable', 'required_unless:identifier_type,phone', 'string',
                Rule::exists('financial_institutions', 'code')->where('is_active', true),
            ],
            'reason' => ['required', 'string', 'min:20', 'max:2000'],
            'contact_note' => ['nullable', 'string', 'max:255'],
            'evidence' => ['nullable', 'array', 'max:3'],
            'evidence.*' => ['file', 'mimes:jpg,jpeg,png,webp', 'max:5120'],
            'evidence_consent' => ['required_with:evidence', 'boolean', 'accepted_if:evidence_present,1'],
        ];
    }

    protected function prepareForValidation(): void
    {
        $this->merge(['evidence_present' => $this->hasFile('evidence') ? 1 : 0]);
    }

    public function messages(): array
    {
        return [
            'reason.min' => 'Jelaskan alasannya minimal 20 karakter.',
            'evidence_consent.accepted_if' => 'Centang persetujuan untuk mengirim bukti.',
            'evidence_consent.required_with' => 'Centang persetujuan untuk mengirim bukti.',
        ];
    }
}
