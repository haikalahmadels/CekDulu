<?php

namespace App\Http\Requests\Api\V1;

use App\Enums\IdentifierType;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

/** POST /reports (API.md §11). Business checks run in SubmitReport. */
class ReportRequest extends FormRequest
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
            'modus_code' => ['required', 'string', Rule::exists('modus', 'code')],
            'chronology' => ['required', 'string', 'min:20', 'max:2000'],
            'incident_date' => ['nullable', 'date', 'before_or_equal:today'],
            'evidence' => ['nullable', 'array', 'max:3'],
            'evidence.*' => ['file', 'mimes:jpg,jpeg,png,webp', 'max:5120'],
            // PRD F-13 AC1: explicit consent before any proof is stored.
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
            'chronology.min' => 'Ceritakan kejadiannya minimal 20 karakter.',
            'evidence_consent.accepted_if' => 'Centang persetujuan untuk mengirim bukti.',
            'evidence_consent.required_with' => 'Centang persetujuan untuk mengirim bukti.',
            'institution_code.required_unless' => 'Pilih bank atau e-wallet.',
        ];
    }
}
