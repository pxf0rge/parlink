<?php

declare(strict_types=1);

namespace Parlink\Utils;

final class Validator
{
    public static function normalizeIranPhone(string $phone): ?string
    {
        $digits = preg_replace('/\D+/', '', $phone) ?? '';
        if (str_starts_with($digits, '98') && strlen($digits) === 12) {
            $digits = '0' . substr($digits, 2);
        }
        if (str_starts_with($digits, '9') && strlen($digits) === 10) {
            $digits = '0' . $digits;
        }
        if (preg_match('/^09\d{9}$/', $digits) !== 1) {
            return null;
        }
        return $digits;
    }

    public static function required(array $input, array $fields): array
    {
        $errors = [];
        foreach ($fields as $field) {
            if (!isset($input[$field]) || trim((string) $input[$field]) === '') {
                $errors[$field] = ['This field is required.'];
            }
        }
        return $errors;
    }

    /** نام کاربری پارلینک: ۳ تا ۳۲ کاراکتر، حروف/عدد/_/- */
    public static function normalizeUsername(string $username): ?string
    {
        $username = strtolower(trim($username));
        if (preg_match('/^[a-z0-9][a-z0-9_-]{2,31}$/', $username) !== 1) {
            return null;
        }
        return $username;
    }

    /** رمز ساده و قابل تحویل: ۸–۲۴ کاراکتر، بدون فاصله */
    public static function isAcceptablePassword(string $password): bool
    {
        $len = strlen($password);
        return $len >= 6 && $len <= 64 && !preg_match('/\s/', $password);
    }

    public static function generateSimplePassword(int $length = 8): string
    {
        $length = max(6, min(16, $length));
        $alphabet = 'abcdefghijkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789';
        $out = '';
        $max = strlen($alphabet) - 1;
        for ($i = 0; $i < $length; $i++) {
            $out .= $alphabet[random_int(0, $max)];
        }
        return $out;
    }
}
