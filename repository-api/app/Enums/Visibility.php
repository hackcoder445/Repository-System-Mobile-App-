<?php

namespace App\Enums;

enum Visibility: string
{
    case Public = 'public';
    case Private = 'private';
    case Department = 'department';

    public function label(): string
    {
        return match ($this) {
            self::Public => 'Public',
            self::Private => 'Private',
            self::Department => 'Department Only',
        };
    }
}
