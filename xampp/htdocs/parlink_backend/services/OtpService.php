<?php

declare(strict_types=1);

namespace Parlink\Services;

use Parlink\Models\OtpVerification;
use Parlink\Utils\Hash;
use RuntimeException;

final class OtpService
{
    /** کد تأیید ثابت موقت — ارسال پیامک غیرفعال است. */
    private const FIXED_OTP = '12345';

    public function __construct(
        private readonly array $config,
        private readonly OtpVerification $otpModel,
        private readonly SmsIrService $sms
    ) {
    }

    public function send(string $phone, string $purpose): ?string
    {
        $this->enforceCooldown($phone, $purpose);
        $code = self::FIXED_OTP;
        // ارسال پیامک موقتاً غیرفعال است؛ فقط رکورد OTP ذخیره می‌شود.

        $ttl = (int) $this->config['security']['otp']['ttl_seconds'];
        $this->otpModel->create($phone, $purpose, Hash::token($code), $ttl);

        return null;
    }

    public function verify(string $phone, string $purpose, string $code): void
    {
        $code = preg_replace('/\D+/', '', trim($code)) ?? '';
        if ($code === '') {
            throw new RuntimeException('INVALID_OTP');
        }

        if ($code !== self::FIXED_OTP) {
            throw new RuntimeException('INVALID_OTP');
        }

        $record = $this->otpModel->findActive($phone, $purpose);
        if ($record === null) {
            // اگر ارسال قبلی منقضی شده، با کد صحیح همچنان اجازهٔ ورود بده.
            $ttl = (int) $this->config['security']['otp']['ttl_seconds'];
            $this->otpModel->create($phone, $purpose, Hash::token(self::FIXED_OTP), $ttl);
            $record = $this->otpModel->findActive($phone, $purpose);
            if ($record === null) {
                throw new RuntimeException('OTP_EXPIRED');
            }
        }

        $maxAttempts = (int) $this->config['security']['otp']['max_attempts'];
        if ((int) $record['attempts'] >= $maxAttempts) {
            throw new RuntimeException('OTP_LOCKED');
        }

        $this->otpModel->markVerified((int) $record['id']);
    }

    public function wasRecentlyVerified(string $phone, string $purpose): bool
    {
        return $this->otpModel->wasRecentlyVerified($phone, $purpose);
    }

    private function enforceCooldown(string $phone, string $purpose): void
    {
        $elapsed = $this->otpModel->secondsSinceLastSend($phone, $purpose);
        if ($elapsed === null) {
            return;
        }
        $cooldown = (int) $this->config['security']['otp']['resend_cooldown_seconds'];
        if ($elapsed < $cooldown) {
            throw new RuntimeException('OTP_RATE_LIMITED');
        }
    }
}
