<?php

namespace App\Actions\Disputes;

use App\Actions\Reports\RecomputeIdentifierStatus;
use App\Enums\DisputeStatus;
use App\Enums\IdentifierStatus;
use App\Enums\IdentifierType;
use App\Exceptions\ApiException;
use App\Models\Dispute;
use App\Models\Identifier;
use App\Models\User;
use App\Services\Identifier\EvidenceStore;
use App\Services\Identifier\IdentifierResolver;
use Illuminate\Support\Facades\DB;

/** PRD F-13 (sanggahan): puts a reported number under review. */
class SubmitDispute
{
    public function __construct(
        private readonly IdentifierResolver $identifiers,
        private readonly EvidenceStore $evidence,
        private readonly RecomputeIdentifierStatus $recompute,
    ) {}

    public function __invoke(User $user, array $data): Dispute
    {
        if (! $user->is_active) {
            throw new ApiException(403, 'ACCOUNT_INACTIVE', 'Akun Anda dinonaktifkan.');
        }
        $found = $this->identifiers->find(
            IdentifierType::from($data['identifier_type']), $data['identifier_value'], $data['institution_code'] ?? null,
        );
        // under_review still counts as reported, so a second dispute gets the clearer 409 below.
        $reported = [IdentifierStatus::Reported, IdentifierStatus::Verified, IdentifierStatus::UnderReview];
        if ($found === null || ! in_array($found->status, $reported, true)) {
            throw new ApiException(404, 'NOT_FOUND', 'Nomor ini belum pernah dilaporkan.');
        }

        $dispute = DB::transaction(function () use ($user, $data, $found) {
            // ERD §4.2: one pending dispute per number; the row lock makes the check atomic.
            Identifier::lockForUpdate()->find($found->id);
            if ($found->disputes()->where('status', DisputeStatus::Pending)->exists()) {
                throw new ApiException(409, 'DISPUTE_ALREADY_PENDING', 'Sudah ada sanggahan yang sedang ditinjau untuk nomor ini.');
            }
            $dispute = $user->disputes()->create([
                'identifier_id' => $found->id,
                'reason' => $data['reason'],
                'contact_note' => $data['contact_note'] ?? null,
            ]);
            foreach ($data['evidence'] ?? [] as $file) {
                $this->evidence->store($dispute, $file);
            }

            return $dispute;
        });

        ($this->recompute)($dispute->identifier_id);

        return $dispute->fresh(['identifier.institution']);
    }
}
