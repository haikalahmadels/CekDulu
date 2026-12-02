<?php

use App\Enums\IdentifierType;
use App\Models\FinancialInstitution;
use App\Services\Identifier\IdentifierNormalizer;

// Same cases as the Dart normalizer (API.md §16 requires identical results).
$cases = json_decode(file_get_contents(__DIR__.'/../../../tools/fixtures/identifier_normalization.json'), true)['cases'];

// forceFill: no database needed in a unit test.
$institution = fn (array $attrs) => (new FinancialInstitution)->forceFill($attrs);
$institutions = [
    '014' => $institution(['code' => '014', 'account_length_min' => 10, 'account_length_max' => 10]),
    '002' => $institution(['code' => '002', 'account_length_min' => 15, 'account_length_max' => 15]),
    'EW_DANA' => $institution(['code' => 'EW_DANA']),
];

it('normalizes, masks and flags foreign numbers like the app', function (array $case) use ($institutions) {
    $type = IdentifierType::from($case['type']);
    $normalized = IdentifierNormalizer::normalize($type, $case['input'], $institutions[$case['institution'] ?? ''] ?? null);

    expect($normalized)->toBe($case['normalized']);
    if ($normalized !== null && isset($case['masked'])) {
        expect(IdentifierNormalizer::mask($type, $normalized))->toBe($case['masked']);
    }
    if (isset($case['foreign'])) {
        expect(IdentifierNormalizer::isForeign($normalized))->toBe($case['foreign']);
    }
})->with(fn () => array_map(fn ($c) => [$c], $cases));
