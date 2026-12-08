<?php

declare(strict_types=1);

namespace Parlink\Services;

use Parlink\Models\City;
use Parlink\Models\User;
use Parlink\Models\UserFeedPreferences;
use RuntimeException;

final class ProfileService
{
    /** موضوعات قابل انتخاب برای «علاقه‌مندی‌های مدنی». */
    public const CIVIC_TOPICS = [
        ['key' => 'housing', 'label' => 'مسکن'],
        ['key' => 'education', 'label' => 'آموزش'],
        ['key' => 'health', 'label' => 'سلامت'],
        ['key' => 'roads', 'label' => 'راه‌ها و حمل‌ونقل'],
        ['key' => 'jobs', 'label' => 'اشتغال'],
        ['key' => 'agriculture', 'label' => 'کشاورزی'],
        ['key' => 'environment', 'label' => 'محیط زیست'],
        ['key' => 'water', 'label' => 'آب و انرژی'],
        ['key' => 'culture', 'label' => 'فرهنگ و هنر'],
        ['key' => 'sports', 'label' => 'ورزش و جوانان'],
        ['key' => 'security', 'label' => 'امنیت و انتظامی'],
        ['key' => 'economy', 'label' => 'اقتصاد و معیشت'],
        ['key' => 'welfare', 'label' => 'حمایت اجتماعی'],
        ['key' => 'urban', 'label' => 'خدمات شهری'],
    ];

    public function __construct(
        private readonly array $config,
        private readonly User $users,
        private readonly City $cities,
        private readonly ?PointsService $points = null,
        private readonly ?UserFeedPreferences $feedPreferences = null,
    ) {
    }

    public function getProfile(int $userId): array
    {
        $user = $this->requireUser($userId);
        return $this->buildPayload($user);
    }

    public function updateProfile(int $userId, array $input): array
    {
        $user = $this->requireUser($userId);

        $firstName = trim((string) ($input['firstName'] ?? $user['first_name']));
        $lastName = trim((string) ($input['lastName'] ?? $user['last_name']));
        if ($firstName === '' || $lastName === '') {
            throw new ValidationException('VALIDATION_FAILED', [
                'firstName' => $firstName === '' ? ['نام الزامی است.'] : [],
                'lastName' => $lastName === '' ? ['نام خانوادگی الزامی است.'] : [],
            ]);
        }

        $cityId = (int) ($input['cityId'] ?? $user['city_id'] ?? 0);
        if ($cityId <= 0) {
            throw new ValidationException('VALIDATION_FAILED', [
                'cityId' => ['انتخاب شهر الزامی است.'],
            ]);
        }

        $city = $this->cities->findById($cityId);
        if ($city === null) {
            throw new RuntimeException('CITY_NOT_FOUND');
        }

        $email = isset($input['email']) ? trim((string) $input['email']) : ($user['email'] ?? null);
        if ($email === '') {
            $email = null;
        }
        if ($email !== null && !filter_var($email, FILTER_VALIDATE_EMAIL)) {
            throw new ValidationException('VALIDATION_FAILED', [
                'email' => ['ایمیل معتبر نیست.'],
            ]);
        }
        if ($email !== null && $this->users->emailExistsForOtherUser($email, $userId)) {
            throw new RuntimeException('EMAIL_ALREADY_EXISTS');
        }

        $gender = $input['gender'] ?? $user['gender'] ?? null;
        if ($gender !== null && !in_array($gender, ['male', 'female', 'other'], true)) {
            throw new ValidationException('VALIDATION_FAILED', [
                'gender' => ['جنسیت نامعتبر است.'],
            ]);
        }

        $birthDate = $input['birthDate'] ?? $user['birth_date'] ?? null;
        if ($birthDate === '') {
            $birthDate = null;
        }
        if ($birthDate !== null && !preg_match('/^\d{4}-\d{2}-\d{2}$/', (string) $birthDate)) {
            throw new ValidationException('VALIDATION_FAILED', [
                'birthDate' => ['تاریخ تولد نامعتبر است.'],
            ]);
        }

        $bio = isset($input['bio']) ? trim((string) $input['bio']) : ($user['bio'] ?? null);
        if ($bio === '') {
            $bio = null;
        }
        if ($bio !== null && mb_strlen($bio) > 500) {
            throw new ValidationException('VALIDATION_FAILED', [
                'bio' => ['بیوگرافی حداکثر ۵۰۰ کاراکتر.'],
            ]);
        }

        $this->users->updateExtendedProfile($userId, [
            'first_name' => $firstName,
            'last_name' => $lastName,
            'city_id' => $cityId,
            'electoral_district' => isset($city['electoral_district']) ? (string) $city['electoral_district'] : null,
            'email' => $email,
            'gender' => $gender,
            'birth_date' => $birthDate,
            'bio' => $bio,
        ]);

        $fresh = $this->requireUser($userId);
        $completion = ProfileCompletion::evaluate($fresh);
        $wasComplete = !empty($user['profile_completed']);
        $this->users->setProfileCompleted($userId, $completion['isComplete']);
        if ($completion['isComplete'] && !$wasComplete && $this->points !== null) {
            try {
                $this->points->creditProfileComplete($userId);
            } catch (\Throwable) {
            }
        }

        return $this->buildPayload($this->requireUser($userId));
    }

    public function uploadAvatar(int $userId, array $file): array
    {
        $this->requireUser($userId);

        if (($file['error'] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_OK) {
            throw new RuntimeException('AVATAR_UPLOAD_FAILED');
        }

        $tmpPath = (string) ($file['tmp_name'] ?? '');
        if ($tmpPath === '' || !is_uploaded_file($tmpPath)) {
            throw new RuntimeException('AVATAR_UPLOAD_FAILED');
        }

        $maxBytes = 5 * 1024 * 1024;
        if ((int) ($file['size'] ?? 0) > $maxBytes) {
            throw new RuntimeException('AVATAR_TOO_LARGE');
        }

        $finfo = new \finfo(FILEINFO_MIME_TYPE);
        $mime = $finfo->file($tmpPath) ?: '';
        $ext = match ($mime) {
            'image/jpeg' => 'jpg',
            'image/png' => 'png',
            'image/webp' => 'webp',
            default => throw new RuntimeException('AVATAR_INVALID_TYPE'),
        };

        $uploadDir = dirname(__DIR__) . '/uploads/avatars';
        if (!is_dir($uploadDir) && !mkdir($uploadDir, 0775, true) && !is_dir($uploadDir)) {
            throw new RuntimeException('AVATAR_UPLOAD_FAILED');
        }

        $filename = 'user_' . $userId . '_' . time() . '.' . $ext;
        $target = $uploadDir . DIRECTORY_SEPARATOR . $filename;
        if (!move_uploaded_file($tmpPath, $target)) {
            throw new RuntimeException('AVATAR_UPLOAD_FAILED');
        }

        $baseUrl = rtrim((string) ($this->config['public']['base_url'] ?? ''), '/');
        $mountPath = rtrim((string) ($this->config['public']['mount_path'] ?? ''), '/');
        $avatarUrl = $baseUrl . '/uploads/avatars/' . $filename;

        $before = $this->requireUser($userId);
        $this->users->updateAvatar($userId, $avatarUrl);

        $fresh = $this->requireUser($userId);
        $completion = ProfileCompletion::evaluate($fresh);
        $wasComplete = !empty($before['profile_completed']);
        $this->users->setProfileCompleted($userId, $completion['isComplete']);
        if ($completion['isComplete'] && !$wasComplete && $this->points !== null) {
            try {
                $this->points->creditProfileComplete($userId);
            } catch (\Throwable) {
            }
        }

        return $this->buildPayload($fresh);
    }

    /** @return list<array{key:string,label:string}> */
    private function availableCivicTopics(): array
    {
        $rows = $this->feedPreferences?->listActiveCivicTopics() ?? [];
        return $rows !== [] ? $rows : self::CIVIC_TOPICS;
    }

    /** حوزه انتخابیه + موضوعات پیگیری شهروند. */
    public function getInterests(int $userId): array
    {
        $user = $this->requireUser($userId);
        $public = $this->users->toPublic($user);
        $available = $this->availableCivicTopics();
        $selected = $this->feedPreferences?->getInterestTopics($userId) ?? [];
        $allowed = array_column($available, 'key');
        $selected = array_values(array_filter(
            $selected,
            static fn (string $k) => in_array($k, $allowed, true)
        ));

        return [
            'cityId' => $public['cityId'] ?? null,
            'cityName' => $public['cityName'] ?? null,
            'provinceId' => $public['provinceId'] ?? null,
            'province' => $public['province'] ?? null,
            'electoralDistrict' => $public['electoralDistrict'] ?? null,
            'topics' => $selected,
            'availableTopics' => $available,
        ];
    }

    /** @param array<string, mixed> $input cityId?, topics?: list<string> */
    public function updateInterests(int $userId, array $input): array
    {
        $this->requireUser($userId);

        if (array_key_exists('cityId', $input)) {
            $cityId = (int) $input['cityId'];
            if ($cityId <= 0) {
                throw new ValidationException('VALIDATION_FAILED', [
                    'cityId' => ['انتخاب شهر الزامی است.'],
                ]);
            }
            $city = $this->cities->findById($cityId);
            if ($city === null) {
                throw new RuntimeException('CITY_NOT_FOUND');
            }
            $user = $this->requireUser($userId);
            $this->users->updateExtendedProfile($userId, [
                'first_name' => $user['first_name'],
                'last_name' => $user['last_name'],
                'city_id' => $cityId,
                'electoral_district' => isset($city['electoral_district'])
                    ? (string) $city['electoral_district']
                    : null,
                'email' => $user['email'] ?? null,
                'gender' => $user['gender'] ?? null,
                'birth_date' => $user['birth_date'] ?? null,
                'bio' => $user['bio'] ?? null,
            ]);
            $fresh = $this->requireUser($userId);
            $completion = ProfileCompletion::evaluate($fresh);
            $wasComplete = !empty($user['profile_completed']);
            $this->users->setProfileCompleted($userId, $completion['isComplete']);
            if ($completion['isComplete'] && !$wasComplete && $this->points !== null) {
                try {
                    $this->points->creditProfileComplete($userId);
                } catch (\Throwable) {
                }
            }
        }

        if (array_key_exists('topics', $input)) {
            if ($this->feedPreferences === null) {
                throw new RuntimeException('INTERESTS_UNAVAILABLE');
            }
            $raw = $input['topics'];
            if (!is_array($raw)) {
                throw new ValidationException('VALIDATION_FAILED', [
                    'topics' => ['فهرست موضوعات نامعتبر است.'],
                ]);
            }
            $allowed = array_column($this->availableCivicTopics(), 'key');
            $topics = [];
            foreach ($raw as $item) {
                $key = trim((string) $item);
                if ($key !== '' && in_array($key, $allowed, true)) {
                    $topics[] = $key;
                }
                if (count($topics) >= 12) {
                    break;
                }
            }
            $this->feedPreferences->setInterestTopics($userId, array_values(array_unique($topics)));
        }

        return $this->getInterests($userId);
    }

    private function buildPayload(array $user): array
    {
        $public = $this->users->toPublic($user);
        $completion = ProfileCompletion::evaluate($user);

        return [
            'profile' => array_merge($public, [
                'gender' => $user['gender'] ?? null,
                'birthDate' => $user['birth_date'] ?? null,
                'bio' => $user['bio'] ?? null,
                'avatarUrl' => $user['avatar_url'] ?? null,
                'profileCompletionPercentage' => $completion['percentage'],
                'missingProfileFields' => $completion['missingFields'],
                'showProfileCompletionCard' => !$completion['isComplete'],
                'profileCompleted' => $completion['isComplete'],
            ]),
        ];
    }

    private function requireUser(int $userId): array
    {
        $user = $this->users->findById($userId);
        if ($user === null) {
            throw new RuntimeException('USER_NOT_FOUND');
        }
        return $user;
    }
}
