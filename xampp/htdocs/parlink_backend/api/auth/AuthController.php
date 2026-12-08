<?php

declare(strict_types=1);

namespace Parlink\Api\Auth;

use Parlink\Core\Response;
use Parlink\Services\AuthService;
use Parlink\Services\ValidationException;
use Parlink\Utils\Request;
use RuntimeException;

final class AuthController
{
    public function __construct(private readonly AuthService $auth)
    {
    }

    public function sendOtp(): void
    {
        try {
            Response::success($this->auth->sendOtp(Request::jsonBody()));
        } catch (ValidationException $e) {
            $msg = $e->errors()['phoneNumber'][0] ?? $e->errors()['phone_number'][0] ?? 'شماره تلفن وارد شده معتبر نمی باشد، لطفا با فرمت 09xxxxxxxxx وارد کنید.';
            Response::error($e->errorCode(), $msg, 422, $e->errors());
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function verifyOtp(): void
    {
        try {
            Response::success($this->auth->verifyOtp(Request::jsonBody()));
        } catch (ValidationException $e) {
            Response::error($e->errorCode(), 'Validation failed.', 422, $e->errors());
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function completeRegistration(): void
    {
        try {
            Response::success($this->auth->completeRegistration(Request::jsonBody()));
        } catch (ValidationException $e) {
            Response::error($e->errorCode(), 'Validation failed.', 422, $e->errors());
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function passwordLogin(): void
    {
        try {
            Response::success($this->auth->loginWithPassword(Request::jsonBody()));
        } catch (ValidationException $e) {
            Response::error($e->errorCode(), 'Validation failed.', 422, $e->errors());
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function adminPasswordLogin(): void
    {
        try {
            Response::success($this->auth->loginAdminWithPassword(Request::jsonBody()));
        } catch (ValidationException $e) {
            Response::error($e->errorCode(), 'Validation failed.', 422, $e->errors());
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function passwordVerifyOtp(): void
    {
        try {
            Response::success($this->auth->verifyPasswordLoginOtp(Request::jsonBody()));
        } catch (ValidationException $e) {
            Response::error($e->errorCode(), 'Validation failed.', 422, $e->errors());
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function google(): void
    {
        try {
            Response::success($this->auth->loginWithGoogle(Request::jsonBody()));
        } catch (ValidationException $e) {
            Response::error($e->errorCode(), 'Validation failed.', 422, $e->errors());
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function googleComplete(): void
    {
        try {
            Response::success($this->auth->completeGoogleRegistration(Request::jsonBody()));
        } catch (ValidationException $e) {
            Response::error($e->errorCode(), 'Validation failed.', 422, $e->errors());
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function sendLinkPhone(array $user): void
    {
        try {
            Response::success($this->auth->sendLinkPhoneOtp((int) $user['id'], Request::jsonBody()));
        } catch (ValidationException $e) {
            Response::error($e->errorCode(), 'Validation failed.', 422, $e->errors());
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function verifyLinkPhone(array $user): void
    {
        try {
            Response::success($this->auth->verifyLinkPhone((int) $user['id'], Request::jsonBody()));
        } catch (ValidationException $e) {
            Response::error($e->errorCode(), 'Validation failed.', 422, $e->errors());
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function sendChangePhone(array $user): void
    {
        try {
            Response::success($this->auth->sendChangePhoneOtp((int) $user['id'], Request::jsonBody()));
        } catch (ValidationException $e) {
            Response::error($e->errorCode(), 'Validation failed.', 422, $e->errors());
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function verifyChangePhone(array $user): void
    {
        try {
            Response::success($this->auth->verifyChangePhone((int) $user['id'], Request::jsonBody()));
        } catch (ValidationException $e) {
            Response::error($e->errorCode(), 'Validation failed.', 422, $e->errors());
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function changePassword(array $user): void
    {
        try {
            Response::success($this->auth->changePassword((int) $user['id'], Request::jsonBody()));
        } catch (ValidationException $e) {
            Response::error($e->errorCode(), 'Validation failed.', 422, $e->errors());
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function me(array $user): void
    {
        try {
            Response::success(['user' => $this->auth->me((int) $user['id'])]);
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function refresh(): void
    {
        $body = Request::jsonBody();
        $token = (string) ($body['refreshToken'] ?? $body['refresh_token'] ?? '');
        try {
            Response::success($this->auth->refresh($token));
        } catch (RuntimeException) {
            Response::error('INVALID_REFRESH_TOKEN', 'Invalid refresh token.', 401);
        }
    }

    public function logout(): void
    {
        $body = Request::jsonBody();
        $this->auth->logout($body['refreshToken'] ?? $body['refresh_token'] ?? null);
        Response::success(['message' => 'Logged out.']);
    }

    public function deleteAccount(array $user): void
    {
        $this->auth->deleteAccount((int) $user['id']);
        Response::success(['message' => 'Account deleted.']);
    }

    private function handle(RuntimeException $e): void
    {
        // PDOException extends RuntimeException — never leak SQL to the client.
        if ($e instanceof \PDOException || str_starts_with($e->getMessage(), 'SQLSTATE[')) {
            if (str_contains($e->getMessage(), 'uq_users_email')) {
                Response::error('EMAIL_ALREADY_EXISTS', 'این ایمیل قبلاً استفاده شده است.', 409);
                return;
            }
            Response::error('SERVER_ERROR', 'خطای سرور.', 500);
            return;
        }

        $map = [
            'INVALID_OTP' => [400, 'کد تأیید نامعتبر است.'],
            'OTP_EXPIRED' => [400, 'کد تأیید منقضی شده است.'],
            'OTP_LOCKED' => [429, 'تلاش‌های زیاد. بعداً تلاش کنید.'],
            'OTP_RATE_LIMITED' => [429, 'لطفاً کمی صبر کنید و دوباره درخواست دهید.'],
            'OTP_NOT_VERIFIED' => [400, 'ابتدا شماره موبایل را تأیید کنید.'],
            'INVALID_CREDENTIALS' => [401, 'نام کاربری یا رمز عبور نادرست است.'],
            'ACCOUNT_DISABLED' => [403, 'این حساب غیرفعال است.'],
            'ROLE_NOT_ALLOWED' => [403, 'این حساب مجاز به ورود از این مسیر نیست.'],
            'PASSWORD_LOGIN_REQUIRED' => [400, 'برای این حساب از نام کاربری و رمز عبور استفاده کنید.'],
            'PASSWORD_NOT_SET' => [400, 'برای این حساب رمزی تعریف نشده است.'],
            'PHONE_ALREADY_EXISTS' => [409, 'این شماره قبلاً ثبت شده است.'],
            'EMAIL_ALREADY_EXISTS' => [409, 'این ایمیل قبلاً استفاده شده است.'],
            'PHONE_ALREADY_LINKED' => [409, 'شماره موبایل قبلاً برای این حساب ثبت شده است.'],
            'PHONE_UNCHANGED' => [400, 'شماره جدید با شماره فعلی یکسان است.'],
            'PHONE_REQUIRED' => [400, 'شماره موبایل برای این حساب ثبت نشده است.'],
            'USER_NOT_FOUND' => [404, 'کاربر یافت نشد.'],
            'CITY_NOT_FOUND' => [404, 'شهر انتخاب‌شده معتبر نیست.'],
            'REGISTRATION_SESSION_INVALID' => [400, 'نشست ثبت‌نام منقضی شده است.'],
            'GOOGLE_SIGN_IN_UNSUPPORTED' => [501, 'ورود با گوگل هنوز پیکربندی نشده است.'],
            'GOOGLE_TOKEN_INVALID' => [401, 'توکن گوگل نامعتبر است.'],
            'GOOGLE_TOKEN_EXPIRED' => [401, 'توکن گوگل منقضی شده است.'],
            'GOOGLE_TOKEN_AUDIENCE_MISMATCH' => [401, 'توکن گوگل نامعتبر است.'],
            'SMS_SEND_FAILED' => [502, 'ارسال پیامک ناموفق بود.'],
            'SMS_AUTH_FAILED' => [502, 'پیکربندی سرویس پیامک نامعتبر است.'],
            'SMS_RATE_LIMITED' => [429, 'محدودیت ارسال پیامک. لطفاً بعداً تلاش کنید.'],
            'SMS_INSUFFICIENT_CREDIT' => [502, 'اعتبار پیامک کافی نیست.'],
            'SMS_TEMPLATE_NOT_FOUND' => [502, 'قالب پیامک یافت نشد.'],
            'SMS_TEMPLATE_NOT_CONFIGURED' => [502, 'قالب پیامک پیکربندی نشده است.'],
            'SMS_INVALID_INPUT' => [400, 'شماره موبایل برای ارسال پیامک نامعتبر است.'],
            'SERVER_ERROR' => [500, 'خطای سرور.'],
        ];
        [$status, $message] = $map[$e->getMessage()] ?? [400, 'درخواست ناموفق بود.'];
        Response::error($e->getMessage(), $message, $status);
    }
}
