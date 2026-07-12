<?php

namespace App\Enums;

enum UserRole: string
{
    case Student = 'student';
    case Lecturer = 'lecturer';
    case Admin = 'admin';

    public function label(): string
    {
        return match ($this) {
            self::Student => 'Student',
            self::Lecturer => 'Lecturer',
            self::Admin => 'Administrator',
        };
    }

    public function canReview(): bool
    {
        return in_array($this, [self::Lecturer, self::Admin], true);
    }

    public function isAdmin(): bool
    {
        return $this === self::Admin;
    }
}
