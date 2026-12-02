<?php

namespace App\Enums;

enum IdentifierType: string
{
    case Phone = 'phone';
    case BankAccount = 'bank_account';
    case Ewallet = 'ewallet';
}
