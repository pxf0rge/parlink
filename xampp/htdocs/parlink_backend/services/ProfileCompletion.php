<?php

declare(strict_types=1);

namespace Parlink\Services;

final class ProfileCompletion
{
    /** @return array{percentage:int,missingFields:list<string>,isComplete:bool} */
    public static function evaluate(array $user): array
    {
        $fields = [
            'firstName' => self::filled($user['first_name'] ?? ''),
            'lastName' => self::filled($user['last_name'] ?? ''),
            'phoneNumber' => !empty($user['phone_number']),
            'city' => !empty($user['city_id']),
            'avatar' => !empty($user['avatar_url']),
            'email' => !empty($user['email']),
            'gender' => !empty($user['gender']),
            'birthDate' => !empty($user['birth_date']),
        ];

        $weights = [
            'firstName' => 12,
            'lastName' => 12,
            'phoneNumber' => 12,
            'city' => 14,
            'avatar' => 20,
            'email' => 14,
            'gender' => 8,
            'birthDate' => 8,
        ];

        $score = 0;
        $missing = [];
        foreach ($fields as $key => $done) {
            if ($done) {
                $score += $weights[$key];
            } else {
                $missing[] = $key;
            }
        }

        $requiredComplete = $fields['firstName']
            && $fields['lastName']
            && $fields['phoneNumber']
            && $fields['city']
            && $fields['avatar'];

        return [
            'percentage' => min(100, $score),
            'missingFields' => $missing,
            'isComplete' => $requiredComplete && $score >= 100,
        ];
    }

    private static function filled(string $value): bool
    {
        return trim($value) !== '';
    }
}
