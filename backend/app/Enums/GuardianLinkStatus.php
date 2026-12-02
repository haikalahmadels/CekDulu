<?php

namespace App\Enums;

enum GuardianLinkStatus: string
{
    case PendingApproval = 'pending_approval';
    case Active = 'active';
    case Revoked = 'revoked';
}
