<?php

namespace App\Enums;

enum IdentifierStatus: string
{
    case None = 'none';
    case Reported = 'reported';
    case Verified = 'verified';
    case UnderReview = 'under_review';
    case Cleared = 'cleared';
}
