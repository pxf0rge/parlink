<?php

declare(strict_types=1);

namespace Parlink\Services;

use Parlink\Models\City;
use Parlink\Models\RegistrationSession;
use Parlink\Models\User;
use Parlink\Utils\Validator;
use RuntimeException;

final class AuthService
{
    public function __construct(
        private readonly array $config,
        private readonly User $users,
        private readonly City $cities,
        private readonly OtpService $otp,
        private readonly TokenService $tokens,
        private readonly RegistrationSession $registrationSessions,
        private readonly GoogleIdTokenVerifier $googleVerifier,
        private readonly ?\PDO $db = null
    ) {
    }

    public function sendOtp(array $input): array
    {
        $phone = $this->normalizePhone((string) ($input['phoneNumber'] ?? $input['phone_number'] ?? ''));
        $purpose = (string) ($input['purpose'] ?? 'login');
        if (!in_array($purpose, ['login', 'register', 'link_phone', 'recovery', 'change_phone'], true)) {
            throw new RuntimeException('INVALID_PURPOSE');
        }

        if ($purpose === 'login') {
            $this->assertNotPasswordAccount($phone);
        }

        $this->otp->send($phone, $purpose);
        return ['message' => 'کد تأیید ارسال شد.'];
    }

    public function verifyOtp(array $input): array
    {
        $phone = $this->normalizePhone((string) ($input['phoneNumber'] ?? $input['phone_number'] ?? ''));
        $code = (string) ($input['code'] ?? '');
        $purpose = (string) ($input['purpose'] ?? 'login');

        if ($purpose === 'login') {
            $this->assertNotPasswordAccount($phone);
        }

        $this->otp->verify($phone, $purpose, $code);

        $user = $this->users->findByPhone($phone);
        if ($user !== null && (bool) $user['profile_completed']) {
            return $this->tokens->issueTokens($user);
        }

        $registrationToken = $this->registrationSessions->create([
            'phone_number' => $phone,
        ], (int) $this->config['security']['registration_session_ttl_seconds']);

        return [
            'needsRegistration' => true,
            'registrationToken' => $registrationToken,
            'phoneNumber' => $phone,
            'message' => 'لطفاً اطلاعات ثبت‌نام را تکمیل کنید.',
        ];
    }

    /**
     * ورود ادمین با نام کاربری و رمز عبور — بدون OTP، صدور مستقیم توکن.
     */
    public function loginAdminWithPassword(array $input): array
    {
        $errors = Validator::required($input, ['username', 'password']);
        if ($errors !== []) {
            throw new ValidationException('VALIDATION_FAILED', $errors);
        }

        $username = Validator::normalizeUsername((string) $input['username']);
        if ($username === null) {
            throw new ValidationException('VALIDATION_FAILED', [
                'username' => ['نام کاربری معتبر نیست.'],
            ]);
        }

        $password = (string) $input['password'];
        $user = $this->users->findByUsername($username);
        if ($user === null || empty($user['password_hash'])) {
            throw new RuntimeException('INVALID_CREDENTIALS');
        }
        if (!(bool) ($user['is_active'] ?? 0)) {
            throw new RuntimeException('ACCOUNT_DISABLED');
        }
        if ((string) ($user['role'] ?? '') !== 'admin') {
            throw new RuntimeException('ROLE_NOT_ALLOWED');
        }
        if (!password_verify($password, (string) $user['password_hash'])) {
            throw new RuntimeException('INVALID_CREDENTIALS');
        }

        return $this->tokens->issueTokens($user);
    }

    /**
     * ورود نماینده با نام کاربری و رمز عبور → ارسال OTP به شماره ثبت‌شده.
     */
    public function loginWithPassword(array $input): array
    {
        $errors = Validator::required($input, ['username', 'password']);
        if ($errors !== []) {
            throw new ValidationException('VALIDATION_FAILED', $errors);
        }

        $username = Validator::normalizeUsername((string) $input['username']);
        if ($username === null) {
            throw new ValidationException('VALIDATION_FAILED', [
                'username' => ['نام کاربری معتبر نیست.'],
            ]);
        }

        $password = (string) $input['password'];
        $user = $this->users->findByUsername($username);
        if ($user === null || empty($user['password_hash'])) {
            throw new RuntimeException('INVALID_CREDENTIALS');
        }
        if (!(bool) ($user['is_active'] ?? 0)) {
            throw new RuntimeException('ACCOUNT_DISABLED');
        }
        if (!password_verify($password, (string) $user['password_hash'])) {
            throw new RuntimeException('INVALID_CREDENTIALS');
        }

        $role = (string) ($user['role'] ?? '');
        if (!in_array($role, ['representative', 'office_chief', 'council_member'], true)) {
            throw new RuntimeException('ROLE_NOT_ALLOWED');
        }

        $phone = (string) ($user['phone_number'] ?? '');
        if ($phone === '') {
            throw new RuntimeException('PHONE_REQUIRED');
        }

        $this->otp->send($phone, 'login');

        return [
            'needsOtp' => true,
            'phoneNumber' => $phone,
            'phoneHint' => $this->maskPhone($phone),
            'username' => $username,
            'message' => 'کد تأیید به شماره موبایل حساب ارسال شد.',
        ];
    }

    /**
     * تأیید OTP پس از ورود با رمز عبور و صدور توکن.
     */
    public function verifyPasswordLoginOtp(array $input): array
    {
        $username = Validator::normalizeUsername((string) ($input['username'] ?? ''));
        $phoneRaw = (string) ($input['phoneNumber'] ?? $input['phone_number'] ?? '');
        $code = (string) ($input['code'] ?? '');

        $user = null;
        if ($username !== null) {
            $user = $this->users->findByUsername($username);
        }
        if ($user === null && $phoneRaw !== '') {
            $phone = $this->normalizePhone($phoneRaw);
            $user = $this->users->findByPhone($phone);
        }
        if ($user === null || empty($user['password_hash'])) {
            throw new RuntimeException('INVALID_CREDENTIALS');
        }
        if (!(bool) ($user['is_active'] ?? 0)) {
            throw new RuntimeException('ACCOUNT_DISABLED');
        }

        $role = (string) ($user['role'] ?? '');
        if (!in_array($role, ['representative', 'office_chief', 'council_member'], true)) {
            throw new RuntimeException('ROLE_NOT_ALLOWED');
        }

        $phone = (string) ($user['phone_number'] ?? '');
        if ($phone === '') {
            throw new RuntimeException('PHONE_REQUIRED');
        }

        $this->otp->verify($phone, 'login', $code);

        return $this->tokens->issueTokens($user);
    }

    public function completeRegistration(array $input): array
    {
        $errors = Validator::required($input, ['registrationToken', 'firstName', 'lastName', 'cityId']);
        if ($errors !== []) {
            throw new ValidationException('VALIDATION_FAILED', $errors);
        }

        $session = $this->registrationSessions->consume((string) $input['registrationToken']);
        if ($session === null) {
            throw new RuntimeException('REGISTRATION_SESSION_INVALID');
        }

        $phone = $session['phone_number'] ?? null;
        if ($phone === null) {
            throw new RuntimeException('PHONE_REQUIRED');
        }

        if (!$this->otp->wasRecentlyVerified($phone, 'login') && !$this->otp->wasRecentlyVerified($phone, 'register')) {
            throw new RuntimeException('OTP_NOT_VERIFIED');
        }

        $city = $this->cities->findById((int) $input['cityId']);
        if ($city === null) {
            throw new RuntimeException('CITY_NOT_FOUND');
        }

        $sharafRole = trim((string) ($input['sharafRole'] ?? $input['role'] ?? ''));

        $existing = $this->users->findByPhone($phone);
        if ($existing !== null) {
            $this->users->updateProfile((int) $existing['id'], [
                'first_name' => trim((string) $input['firstName']),
                'last_name' => trim((string) $input['lastName']),
                'phone_number' => $phone,
                'city_id' => (int) $city['id'],
                'electoral_district' => isset($city['electoral_district']) ? (string) $city['electoral_district'] : null,
                'profile_completed' => 1,
            ]);
            $userId = (int) $existing['id'];
            $user = $this->users->findById($userId);
        } else {
            $userId = $this->users->create([
                'first_name' => trim((string) $input['firstName']),
                'last_name' => trim((string) $input['lastName']),
                'phone_number' => $phone,
                'email' => $session['email'] ?? null,
                'google_sub' => $session['google_sub'] ?? null,
                'city_id' => (int) $city['id'],
                'electoral_district' => isset($city['electoral_district']) ? (string) $city['electoral_district'] : null,
                'profile_completed' => 1,
                'is_active' => 1,
            ]);
            $user = $this->users->findById($userId);
        }

        if ($user === null) {
            throw new RuntimeException('SERVER_ERROR');
        }

        // اگر کاربر نقشی از پارلینک شرف را انتخاب کرده بود، در جدول sharaf_users به صورت دائمی ثبت می‌گردد
        if (!empty($sharafRole) && $sharafRole !== 'citizen' && $this->db !== null) {
            try {
                $sharafUser = new \Parlink\Models\SharafUser($this->db);
                $existingSharaf = $sharafUser->findByPhone($phone);
                $fullName = trim((string) $input['firstName'] . ' ' . (string) $input['lastName']);
                $location = ($city['province_name'] ?? '') . ' - ' . ($city['name'] ?? '');
                $organization = trim((string) ($input['organization'] ?? ''));
                $jobTitle = trim((string) ($input['jobTitle'] ?? ''));
                $focusArea = trim((string) ($input['focusArea'] ?? ''));
                $headline = trim($jobTitle !== '' ? "{$jobTitle} | {$focusArea}" : $focusArea);

                if ($existingSharaf === null) {
                    $sharafUser->create([
                        'user_id' => $userId,
                        'phone' => $phone,
                        'role_id' => $sharafRole,
                        'full_name' => $fullName,
                        'organization' => $organization,
                        'job_title' => $jobTitle,
                        'focus_area' => $focusArea,
                        'headline' => $headline,
                        'location' => $location,
                        'impact_score' => 10,
                    ]);
                }
            } catch (\Throwable) {}
        }

        return $this->tokens->issueTokens($user);
    }

    public function loginWithGoogle(array $input): array
    {
        $idToken = (string) ($input['idToken'] ?? $input['id_token'] ?? '');
        if ($idToken === '') {
            throw new ValidationException('VALIDATION_FAILED', ['idToken' => ['Required.']]);
        }

        $google = $this->googleVerifier->verify($idToken);
        $user = $this->users->findByGoogleSub($google['sub']);

        if ($user !== null && (bool) $user['profile_completed']) {
            return $this->tokens->issueTokens($user);
        }

        $registrationToken = $this->registrationSessions->create([
            'google_sub' => $google['sub'],
            'email' => $google['email'],
            'first_name' => $google['given_name'] ?: explode(' ', (string) $google['name'])[0] ?? '',
            'last_name' => $google['family_name'] ?: '',
        ], (int) $this->config['security']['registration_session_ttl_seconds']);

        return [
            'needsRegistration' => true,
            'registrationToken' => $registrationToken,
            'prefill' => [
                'firstName' => $google['given_name'] ?: '',
                'lastName' => $google['family_name'] ?: '',
                'email' => $google['email'],
            ],
            'message' => 'لطفاً نام و شهر خود را تکمیل کنید.',
        ];
    }

    public function completeGoogleRegistration(array $input): array
    {
        $errors = Validator::required($input, [
            'registrationToken', 'firstName', 'lastName', 'cityId',
        ]);
        if ($errors !== []) {
            throw new ValidationException('VALIDATION_FAILED', $errors);
        }

        $session = $this->registrationSessions->consume((string) $input['registrationToken']);
        if ($session === null || empty($session['google_sub'])) {
            throw new RuntimeException('REGISTRATION_SESSION_INVALID');
        }

        $city = $this->cities->findById((int) $input['cityId']);
        if ($city === null) {
            throw new RuntimeException('CITY_NOT_FOUND');
        }

        $firstName = trim((string) $input['firstName']);
        $lastName = trim((string) $input['lastName']);
        $googleUser = $this->users->findByGoogleSub((string) $session['google_sub']);
        $electoralDistrict = isset($city['electoral_district']) ? (string) $city['electoral_district'] : null;

        if ($googleUser !== null) {
            $this->users->updateProfile((int) $googleUser['id'], [
                'first_name' => $firstName,
                'last_name' => $lastName,
                'phone_number' => $googleUser['phone_number'] ?? null,
                'city_id' => (int) $city['id'],
                'electoral_district' => $electoralDistrict,
                'profile_completed' => 1,
            ]);
            $user = $this->users->findById((int) $googleUser['id']);
        } else {
            $userId = $this->users->create([
                'first_name' => $firstName,
                'last_name' => $lastName,
                'phone_number' => null,
                'email' => $session['email'] ?? null,
                'google_sub' => $session['google_sub'],
                'city_id' => (int) $city['id'],
                'electoral_district' => $electoralDistrict,
                'profile_completed' => 1,
                'is_active' => 1,
            ]);
            $user = $this->users->findById($userId);
        }

        if ($user === null) {
            throw new RuntimeException('SERVER_ERROR');
        }

        return $this->tokens->issueTokens($user);
    }

    public function sendLinkPhoneOtp(int $userId, array $input): array
    {
        $user = $this->users->findById($userId);
        if ($user === null) {
            throw new RuntimeException('USER_NOT_FOUND');
        }
        if (!empty($user['phone_number'])) {
            return $this->sendChangePhoneOtp($userId, $input);
        }

        $phone = $this->normalizePhone((string) ($input['phoneNumber'] ?? $input['phone_number'] ?? ''));
        $taken = $this->users->findByPhone($phone);
        if ($taken !== null) {
            throw new RuntimeException('PHONE_ALREADY_EXISTS');
        }

        $this->otp->send($phone, 'link_phone');
        return ['message' => 'کد تأیید ارسال شد.', 'phoneNumber' => $phone];
    }

    public function verifyLinkPhone(int $userId, array $input): array
    {
        $user = $this->users->findById($userId);
        if ($user === null) {
            throw new RuntimeException('USER_NOT_FOUND');
        }
        if (!empty($user['phone_number'])) {
            $result = $this->verifyChangePhone($userId, $input);
            $fresh = $this->users->findById($userId);
            if ($fresh === null) {
                throw new RuntimeException('SERVER_ERROR');
            }
            $completion = ProfileCompletion::evaluate($fresh);
            return [
                'message' => $result['message'],
                'user' => $result['user'],
                'profileCompletionPercentage' => $completion['percentage'],
                'missingProfileFields' => $completion['missingFields'],
                'profileCompleted' => $completion['isComplete'],
            ];
        }

        $phone = $this->normalizePhone((string) ($input['phoneNumber'] ?? $input['phone_number'] ?? ''));
        $code = (string) ($input['code'] ?? '');

        $this->otp->verify($phone, 'link_phone', $code);

        $taken = $this->users->findByPhone($phone);
        if ($taken !== null) {
            throw new RuntimeException('PHONE_ALREADY_EXISTS');
        }

        if (!$this->users->setPhoneNumber($userId, $phone)) {
            throw new RuntimeException('PHONE_ALREADY_LINKED');
        }

        $fresh = $this->users->findById($userId);
        if ($fresh === null) {
            throw new RuntimeException('SERVER_ERROR');
        }

        $completion = ProfileCompletion::evaluate($fresh);

        return [
            'message' => 'شماره موبایل با موفقیت تأیید شد.',
            'user' => $this->users->toPublic($fresh),
            'profileCompletionPercentage' => $completion['percentage'],
            'missingProfileFields' => $completion['missingFields'],
            'profileCompleted' => $completion['isComplete'],
        ];
    }

    /** ارسال OTP برای تغییر شماره موبایل (حسابی که قبلاً شماره دارد). */
    public function sendChangePhoneOtp(int $userId, array $input): array
    {
        $user = $this->users->findById($userId);
        if ($user === null) {
            throw new RuntimeException('USER_NOT_FOUND');
        }

        $phone = $this->normalizePhone((string) ($input['phoneNumber'] ?? $input['phone_number'] ?? ''));
        $current = (string) ($user['phone_number'] ?? '');
        if ($current !== '' && $current === $phone) {
            throw new RuntimeException('PHONE_UNCHANGED');
        }

        $taken = $this->users->findByPhone($phone);
        if ($taken !== null && (int) $taken['id'] !== $userId) {
            throw new RuntimeException('PHONE_ALREADY_EXISTS');
        }

        $this->otp->send($phone, 'change_phone');
        return ['message' => 'کد تأیید ارسال شد.', 'phoneNumber' => $phone];
    }

    /**
     * تغییر رمز عبور حساب (نماینده / مسئول دفتر / شهروند دارای رمز).
     *
     * @param array{currentPassword?:string,newPassword?:string,current_password?:string,new_password?:string} $input
     * @return array{message:string}
     */
    public function changePassword(int $userId, array $input): array
    {
        $user = $this->users->findById($userId);
        if ($user === null) {
            throw new RuntimeException('USER_NOT_FOUND');
        }
        if (empty($user['password_hash'])) {
            throw new RuntimeException('PASSWORD_NOT_SET');
        }

        $current = (string) ($input['currentPassword'] ?? $input['current_password'] ?? '');
        $next = (string) ($input['newPassword'] ?? $input['new_password'] ?? '');
        if ($current === '' || $next === '') {
            throw new ValidationException('VALIDATION_FAILED', [
                'currentPassword' => $current === '' ? ['رمز فعلی الزامی است.'] : [],
                'newPassword' => $next === '' ? ['رمز جدید الزامی است.'] : [],
            ]);
        }
        if (mb_strlen($next) < 6) {
            throw new ValidationException('VALIDATION_FAILED', [
                'newPassword' => ['رمز جدید باید حداقل ۶ کاراکتر باشد.'],
            ]);
        }
        if (!password_verify($current, (string) $user['password_hash'])) {
            throw new RuntimeException('INVALID_CREDENTIALS');
        }

        $this->users->setPasswordHash($userId, password_hash($next, PASSWORD_DEFAULT));
        return ['message' => 'رمز عبور با موفقیت تغییر کرد.'];
    }

    public function verifyChangePhone(int $userId, array $input): array
    {
        $user = $this->users->findById($userId);
        if ($user === null) {
            throw new RuntimeException('USER_NOT_FOUND');
        }

        $phone = $this->normalizePhone((string) ($input['phoneNumber'] ?? $input['phone_number'] ?? ''));
        $code = (string) ($input['code'] ?? '');
        $current = (string) ($user['phone_number'] ?? '');
        if ($current !== '' && $current === $phone) {
            throw new RuntimeException('PHONE_UNCHANGED');
        }

        $this->otp->verify($phone, 'change_phone', $code);

        $taken = $this->users->findByPhone($phone);
        if ($taken !== null && (int) $taken['id'] !== $userId) {
            throw new RuntimeException('PHONE_ALREADY_EXISTS');
        }

        if (!$this->users->replacePhoneNumber($userId, $phone)) {
            throw new RuntimeException('SERVER_ERROR');
        }

        $fresh = $this->users->findById($userId);
        if ($fresh === null) {
            throw new RuntimeException('SERVER_ERROR');
        }

        return [
            'message' => 'شماره موبایل با موفقیت تغییر کرد.',
            'user' => $this->users->toPublic($fresh),
        ];
    }

    public function me(int $userId): array
    {
        $user = $this->users->findById($userId);
        if ($user === null) {
            throw new RuntimeException('USER_NOT_FOUND');
        }
        return $this->users->toPublic($user);
    }

    public function refresh(string $refreshToken): array
    {
        return $this->tokens->refresh($refreshToken);
    }

    public function logout(?string $refreshToken): void
    {
        if ($refreshToken !== null) {
            $this->tokens->revokeRefresh($refreshToken);
        }
    }

    public function deleteAccount(int $userId): void
    {
        $this->users->softDelete($userId);
    }

    private function normalizePhone(string $phone): string
    {
        $normalized = Validator::normalizeIranPhone($phone);
        if ($normalized === null) {
            throw new ValidationException('VALIDATION_FAILED', [
                'phoneNumber' => ['شماره موبایل معتبر نیست.'],
            ]);
        }
        return $normalized;
    }

    /** حساب‌های نماینده با رمز عبور فقط از مسیر username/password وارد می‌شوند. */
    private function assertNotPasswordAccount(string $phone): void
    {
        $user = $this->users->findByPhone($phone);
        if ($user === null || empty($user['password_hash'])) {
            return;
        }
        $role = (string) ($user['role'] ?? '');
        if (in_array($role, ['representative', 'office_chief'], true)) {
            throw new RuntimeException('PASSWORD_LOGIN_REQUIRED');
        }
    }

    private function maskPhone(string $phone): string
    {
        if (strlen($phone) < 7) {
            return $phone;
        }
        return substr($phone, 0, 4) . '***' . substr($phone, -2);
    }
}
