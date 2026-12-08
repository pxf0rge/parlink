<?php

declare(strict_types=1);

namespace Parlink\Services;

use PDO;
use RuntimeException;
use Parlink\Models\SharafRole;

final class SharafOtpService
{
    private const PURPOSE = 'login';
    private const TTL_SECONDS = 120;
    private const MAX_ATTEMPTS = 5;

    public function __construct(
        private readonly PDO $db,
        private readonly array $config
    ) {
    }

    public function validatePhone(string $phone): bool
    {
        return (bool) preg_match('/^09[0-9]{9}$/', trim($phone));
    }

    public function sendOtp(string $phone, string $roleId): array
    {
        $phone = trim($phone);
        if (!$this->validatePhone($phone)) {
            throw new RuntimeException('شماره همراه وارد شده نامعتبر است. فرمت صحیح: ۰۹۱۲۳۴۵۶۷۸۹');
        }

        $roleModel = new SharafRole($this->db);
        if (!$roleModel->exists($roleId)) {
            throw new RuntimeException('نقش کاربری انتخاب شده نامعتبر است.');
        }

        // Rate limit check: max 4 requests within 10 minutes
        $stmt = $this->db->prepare(
            'SELECT COUNT(*) FROM otp_verifications 
             WHERE phone_number = :phone AND purpose = :purpose AND created_at > DATE_SUB(NOW(), INTERVAL 10 MINUTE)'
        );
        $stmt->execute(['phone' => $phone, 'purpose' => self::PURPOSE]);
        $recentCount = (int) $stmt->fetchColumn();
        if ($recentCount >= 5) {
            throw new RuntimeException('تعداد درخواست‌های کد بیش از حد مجاز است. لطفاً چند دقیقه دیگر دوباره تلاش کنید.');
        }

        // Generate 5-digit cryptographically secure code
        $code = (string) random_int(10000, 99999);
        $codeHash = hash('sha256', $code);

        // Invalidate old unverified codes for this phone & purpose
        $invStmt = $this->db->prepare(
            'UPDATE otp_verifications SET expires_at = NOW() 
             WHERE phone_number = :phone AND purpose = :purpose AND verified_at IS NULL'
        );
        $invStmt->execute(['phone' => $phone, 'purpose' => self::PURPOSE]);

        // Save new OTP record
        $insStmt = $this->db->prepare(
            'INSERT INTO otp_verifications (phone_number, purpose, code_hash, expires_at, created_at)
             VALUES (:phone, :purpose, :hash, DATE_ADD(NOW(), INTERVAL :ttl SECOND), NOW())'
        );
        $insStmt->execute([
            'phone' => $phone,
            'purpose' => self::PURPOSE,
            'hash' => $codeHash,
            'ttl' => self::TTL_SECONDS,
        ]);

        // Send SMS via configured gateway
        $this->dispatchSms($phone, $code);

        return [
            'expires_in_seconds' => self::TTL_SECONDS,
            // Only exposed if explicitly enabled in local development config
            'debug_code' => ($this->config['security']['otp']['expose_code_in_response'] ?? false) ? $code : null,
        ];
    }

    public function verifyOtp(string $phone, string $code): bool
    {
        $phone = trim($phone);
        $code = trim($code);

        // Normalize Persian/Arabic numerals
        $code = strtr($code, [
            '۰'=>'0','۱'=>'1','۲'=>'2','۳'=>'3','۴'=>'4','۵'=>'5','۶'=>'6','۷'=>'7','۸'=>'8','۹'=>'9',
            '٠'=>'0','١'=>'1','٢'=>'2','٣'=>'3','٤'=>'4','٥'=>'5','٦'=>'6','٧'=>'7','٨'=>'8','٩'=>'9'
        ]);

        $stmt = $this->db->prepare(
            'SELECT * FROM otp_verifications 
             WHERE phone_number = :phone AND purpose = :purpose AND verified_at IS NULL AND expires_at > NOW()
             ORDER BY id DESC LIMIT 1'
        );
        $stmt->execute(['phone' => $phone, 'purpose' => self::PURPOSE]);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);

        if (!$row) {
            throw new RuntimeException('کد تأیید منقضی شده یا درخواست نامعتبر است. لطفاً مجدداً کد دریافت نمایید.');
        }

        // Check attempts limit
        $attempts = (int) ($row['attempts'] ?? 0);
        if ($attempts >= self::MAX_ATTEMPTS) {
            throw new RuntimeException('تعداد دفعات ورود اشتباه کد بیش از حد مجاز بود. لطفاً کد جدید دریافت کنید.');
        }

        $inputHash = hash('sha256', $code);
        if (!hash_equals((string) $row['code_hash'], $inputHash)) {
            $upd = $this->db->prepare('UPDATE otp_verifications SET attempts = attempts + 1 WHERE id = :id');
            $upd->execute(['id' => $row['id']]);
            throw new RuntimeException('کد تأیید وارد شده صحیح نمی‌باشد.');
        }

        // Mark verified
        $vStmt = $this->db->prepare('UPDATE otp_verifications SET verified_at = NOW() WHERE id = :id');
        $vStmt->execute(['id' => $row['id']]);

        return true;
    }

    private function dispatchSms(string $phone, string $code): void
    {
        $smsConfig = $this->config['sms'] ?? [];
        $provider = $smsConfig['provider'] ?? 'mock';

        if ($provider === 'mock') {
            // Local mock/dev environment
            error_log("[SHARAF_SMS] Sent OTP {$code} to {$phone}");
            return;
        }

        // Production SMS HTTP dispatch (e.g. Kavenegar or Magfa template)
        try {
            $apiKey = $smsConfig['api_key'] ?? '';
            $template = $smsConfig['template_id'] ?? '';
            if (!empty($apiKey) && !empty($template)) {
                $url = "https://api.kavenegar.com/v1/{$apiKey}/verify/lookup.json";
                $postData = http_build_query([
                    'receptor' => $phone,
                    'token' => $code,
                    'template' => $template,
                ]);

                $ch = curl_init($url);
                curl_setopt_array($ch, [
                    CURLOPT_POST => true,
                    CURLOPT_POSTFIELDS => $postData,
                    CURLOPT_RETURNTRANSFER => true,
                    CURLOPT_TIMEOUT => 5,
                ]);
                curl_exec($ch);
                curl_close($ch);
            }
        } catch (\Throwable $e) {
            error_log("[SHARAF_SMS_ERROR] " . $e->getMessage());
        }
    }
}
