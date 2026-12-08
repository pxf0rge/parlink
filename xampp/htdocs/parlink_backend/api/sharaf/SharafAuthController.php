<?php

declare(strict_types=1);

namespace Parlink\Api\Sharaf;

use PDO;
use Throwable;
use RuntimeException;
use Parlink\Core\Response;
use Parlink\Utils\Request;
use Parlink\Utils\Jwt;
use Parlink\Models\SharafUser;
use Parlink\Models\SharafRole;
use Parlink\Services\SharafOtpService;

final class SharafAuthController
{
    private readonly SharafOtpService $otpService;
    private readonly SharafUser $userModel;
    private readonly SharafRole $roleModel;

    public function __construct(
        private readonly PDO $db,
        private readonly array $config
    ) {
        $this->otpService = new SharafOtpService($this->db, $this->config);
        $this->userModel = new SharafUser($this->db);
        $this->roleModel = new SharafRole($this->db);
    }

    private function normalizeRoleId(string $roleId): string
    {
        return match ($roleId) {
            'university_prof', 'prof' => 'academia',
            'specialist' => 'expert',
            'young_innovator' => 'innovation',
            'civic_lead' => 'ngo',
            'press_rep' => 'media',
            'mp_rep' => 'mp_office',
            default => $roleId,
        };
    }

    public function sendOtp(): void
    {
        $body = Request::jsonBody();
        $phone = trim((string) ($body['phone'] ?? ''));
        $roleId = trim((string) ($body['role_id'] ?? ''));

        if ($phone === '') {
            Response::error('VALIDATION_ERROR', 'شماره همراه الزامی است.', 422);
        }

        $existingUser = $this->userModel->findByPhone($phone);
        $isNewUser = false;

        if ($existingUser) {
            // کاربر قبلاً ثبت‌نام کرده است؛ نقش ذخیره‌شده دائمی از دیتابیس فراخوانی می‌شود
            $roleId = (string) $existingUser['role_id'];
        } else {
            // کاربر جدید در حال ثبت‌نام است؛ نقش انتخابی بررسی و تثبیت می‌گردد
            $isNewUser = true;
            if ($roleId === '') {
                $roleId = 'specialist';
            }
            $targetRole = $this->roleModel->exists($roleId) ? $roleId : $this->normalizeRoleId($roleId);
            if (!$this->roleModel->exists($targetRole)) {
                Response::error('VALIDATION_ERROR', 'نقش کاربری انتخاب شده نامعتبر است.', 422);
            }
            $roleId = $targetRole;
        }

        try {
            $effectiveOtpRole = $this->roleModel->exists($roleId) ? $roleId : $this->normalizeRoleId($roleId);
            $result = $this->otpService->sendOtp($phone, $effectiveOtpRole);
            Response::success([
                'message' => 'کد ورود به شماره همراه ارسال شد.',
                'expires_in_seconds' => $result['expires_in_seconds'],
                'is_new_user' => $isNewUser,
                'role_id' => $roleId,
                'debug_code' => $result['debug_code'] ?? null,
            ]);
        } catch (Throwable $e) {
            Response::error('OTP_SEND_FAILED', $e->getMessage(), 400);
        }
    }

    public function verifyOtp(): void
    {
        $body = Request::jsonBody();
        $phone = trim((string) ($body['phone'] ?? ''));
        $code = trim((string) ($body['code'] ?? ''));
        $roleId = trim((string) ($body['role_id'] ?? ''));

        if ($phone === '' || $code === '') {
            Response::error('VALIDATION_ERROR', 'شماره همراه و کد تأیید الزامی است.', 422);
        }

        $user = $this->userModel->findByPhone($phone);
        $isNewUser = false;

        if (!$user) {
            if ($roleId === '') {
                $roleId = 'specialist';
            }
            $targetRole = $this->roleModel->exists($roleId) ? $roleId : $this->normalizeRoleId($roleId);
            if (!$this->roleModel->exists($targetRole)) {
                Response::error('VALIDATION_ERROR', 'نقش کاربری انتخاب شده نامعتبر است.', 422);
            }
            $roleId = $targetRole;
        }

        try {
            $this->otpService->verifyOtp($phone, $code);
        } catch (Throwable $e) {
            Response::error('INVALID_OTP', $e->getMessage(), 400);
        }

        if (!$user) {
            // کاربر جدید: نقش دائمی انتخابی در دیتابیس برای همیشه ثبت می‌شود
            $userId = $this->userModel->create([
                'phone' => $phone,
                'role_id' => $roleId,
                'full_name' => '',
                'organization' => '',
                'job_title' => '',
                'focus_area' => '',
            ]);
            $user = $this->userModel->findById($userId);
            $isNewUser = true;
        } else {
            // کاربر قبلاً ثبت‌نام کرده: نقش دائمی قبلی در دیتابیس حفظ می‌شود و هیچ تغییری نمی‌کند
        }

        $secret = (string) ($this->config['jwt']['secret'] ?? 'parlink-secret');
        $payload = [
            'sub' => (int) $user['id'],
            'role' => (string) $user['role_id'],
            'phone' => (string) $user['phone'],
            'iat' => time(),
            'exp' => time() + (86400 * 30), // 30 days
        ];

        $token = Jwt::encode($payload, $secret);

        Response::success([
            'token' => $token,
            'is_new_user' => $isNewUser,
            'needs_onboarding' => empty($user['full_name']),
            'user' => $this->userModel->formatForViewer($user, 'owner'),
        ]);
    }

    public function onboard(array $user): void
    {
        $body = Request::jsonBody();
        $fullName = trim((string) ($body['full_name'] ?? ''));
        $organization = trim((string) ($body['organization'] ?? ''));
        $jobTitle = trim((string) ($body['job_title'] ?? $body['title'] ?? ''));
        $focusArea = trim((string) ($body['focus_area'] ?? $body['expertise_area'] ?? ''));
        $roleId = trim((string) ($body['role_id'] ?? ''));

        if ($fullName === '') {
            Response::error('VALIDATION_ERROR', 'نام و نام خانوادگی الزامی است.', 422);
        }

        $headline = trim($jobTitle !== '' ? "{$jobTitle} | {$focusArea}" : $focusArea);

        $updateData = [
            'full_name' => $fullName,
            'organization' => $organization,
            'job_title' => $jobTitle,
            'focus_area' => $focusArea,
            'headline' => $headline,
        ];

        // در صورتی که کاربر به هر دلیلی هنوز نقش نداشت، نقش ثبت‌شده نهایی می‌گردد
        if (!empty($roleId) && empty($user['role_id'])) {
            $targetRole = $this->roleModel->exists($roleId) ? $roleId : $this->normalizeRoleId($roleId);
            $updateData['role_id'] = $targetRole;
        }

        $this->userModel->updateProfile((int) $user['id'], $updateData);

        // اعطای امتیاز آغازین آنبوردینگ در اولین ورود
        if ((int) ($user['impact_score'] ?? 0) === 0) {
            $this->userModel->addImpactPoints((int) $user['id'], 10);
        }

        $updated = $this->userModel->findById((int) $user['id']);

        Response::success([
            'message' => 'پروفایل اولیه با موفقیت تکمیل شد.',
            'user' => $this->userModel->formatForViewer($updated, 'owner'),
        ]);
    }

    public function me(array $user): void
    {
        Response::success([
            'user' => $this->userModel->formatForViewer($user, 'owner'),
        ]);
    }
}
