<?php

declare(strict_types=1);

namespace Parlink\Services;

use RuntimeException;

final class SmsIrService
{
    public function __construct(private readonly array $config)
    {
    }

    public function sendOtp(string $phone, string $code): void
    {
        $sms = $this->config['sms'] ?? [];
        $apiKey = trim((string) ($sms['api_key'] ?? ''));
        if ($apiKey === '' || ($sms['provider'] ?? 'mock') === 'mock') {
            return;
        }

        $mobile = $this->formatMobile($phone);
        $templateId = (int) ($sms['template_id'] ?? 0);
        $paramName = (string) ($sms['parameter_name'] ?? 'Code');
        $url = (string) ($sms['api_url'] ?? 'https://api.sms.ir/v1/send/verify');

        if ($templateId <= 0) {
            throw new RuntimeException('SMS_TEMPLATE_NOT_CONFIGURED');
        }

        $payload = json_encode([
            'mobile' => $mobile,
            'templateId' => $templateId,
            'parameters' => [
                ['name' => $paramName, 'value' => $code],
            ],
        ], JSON_UNESCAPED_UNICODE);

        if ($payload === false) {
            throw new RuntimeException('SMS_SEND_FAILED');
        }

        $ch = curl_init($url);
        curl_setopt_array($ch, [
            CURLOPT_RETURNTRANSFER => true,
            CURLOPT_POST => true,
            CURLOPT_POSTFIELDS => $payload,
            CURLOPT_HTTPHEADER => [
                'Content-Type: application/json',
                'Accept: application/json',
                'X-API-KEY: ' . $apiKey,
            ],
            CURLOPT_TIMEOUT => 20,
            CURLOPT_CONNECTTIMEOUT => 10,
        ]);

        $responseBody = curl_exec($ch);
        $httpCode = (int) curl_getinfo($ch, CURLINFO_HTTP_CODE);
        $curlError = curl_error($ch);
        curl_close($ch);

        if ($responseBody === false || $curlError !== '') {
            error_log('[SmsIr] curl error: ' . $curlError);
            throw new RuntimeException('SMS_SEND_FAILED');
        }

        $decoded = json_decode($responseBody, true);
        if (!is_array($decoded)) {
            error_log('[SmsIr] invalid response: ' . $responseBody);
            throw new RuntimeException('SMS_SEND_FAILED');
        }

        $status = (int) ($decoded['status'] ?? 0);
        if ($httpCode >= 400 || $status !== 1) {
            $message = (string) ($decoded['message'] ?? 'SMS failed');
            error_log('[SmsIr] failed http=' . $httpCode . ' status=' . $status . ' mobile=' . $mobile . ' msg=' . $message);
            throw new RuntimeException($this->mapErrorCode($status, $httpCode));
        }
    }

    private function formatMobile(string $phone): string
    {
        $digits = preg_replace('/\D+/', '', $phone) ?? '';
        if (str_starts_with($digits, '98') && strlen($digits) === 12) {
            $digits = substr($digits, 2);
        }
        if (str_starts_with($digits, '0')) {
            $digits = substr($digits, 1);
        }
        if (!preg_match('/^9\d{9}$/', $digits)) {
            throw new RuntimeException('SMS_INVALID_INPUT');
        }
        return $digits;
    }

    private function mapErrorCode(int $status, int $httpCode): string
    {
        return match (true) {
            $httpCode === 401 || $status === 10, $status === 11 => 'SMS_AUTH_FAILED',
            $httpCode === 429 || $status === 20 => 'SMS_RATE_LIMITED',
            $status === 16 => 'SMS_INVALID_INPUT',
            $status === 102 => 'SMS_INSUFFICIENT_CREDIT',
            $status === 113 => 'SMS_TEMPLATE_NOT_FOUND',
            default => 'SMS_SEND_FAILED',
        };
    }
}
