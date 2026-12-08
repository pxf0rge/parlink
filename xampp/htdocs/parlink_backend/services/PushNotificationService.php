<?php

declare(strict_types=1);

namespace Parlink\Services;

use Parlink\Models\UserDeviceToken;
use Throwable;

final class PushNotificationService
{
    private ?string $cachedAccessToken = null;
    private int $accessTokenExpiresAt = 0;

    public function __construct(
        private readonly UserDeviceToken $deviceTokens,
        private readonly array $config,
        private readonly ?string $serviceAccountPath = null
    ) {
    }

    /**
     * ارسال پوش‌نوتیفیکیشن به تمام دیوایس‌های یک کاربر.
     *
     * @param array<string, string> $data
     * @return array{sent: int, failed: int}
     */
    public function sendToUser(
        int $userId,
        string $title,
        string $body,
        array $data = []
    ): array {
        $tokens = $this->deviceTokens->listTokensForUser($userId);
        if ($tokens === []) {
            return ['sent' => 0, 'failed' => 0];
        }

        $fcmTokens = array_column($tokens, 'fcm_token');
        return $this->sendToTokens($fcmTokens, $title, $body, $data);
    }

    /**
     * ارسال پوش‌نوتیفیکیشن به گروهی از کاربران.
     *
     * @param list<int> $userIds
     * @param array<string, string> $data
     * @return array{sent: int, failed: int}
     */
    public function sendToUsers(
        array $userIds,
        string $title,
        string $body,
        array $data = []
    ): array {
        $rows = $this->deviceTokens->listTokensForUsers($userIds);
        if ($rows === []) {
            return ['sent' => 0, 'failed' => 0];
        }

        $fcmTokens = array_values(array_unique(array_column($rows, 'fcm_token')));
        return $this->sendToTokens($fcmTokens, $title, $body, $data);
    }

    /**
     * ارسال مستقیم به لیستی از توکن‌های FCM.
     *
     * @param list<string> $tokens
     * @param array<string, string> $data
     * @return array{sent: int, failed: int}
     */
    public function sendToTokens(
        array $tokens,
        string $title,
        string $body,
        array $data = []
    ): array {
        $cleanTokens = array_values(array_filter(array_map('trim', $tokens)));
        if ($cleanTokens === []) {
            return ['sent' => 0, 'failed' => 0];
        }

        $sa = $this->loadServiceAccount();
        if ($sa === null) {
            return ['sent' => 0, 'failed' => count($cleanTokens)];
        }

        $accessToken = $this->getAccessToken($sa);
        if ($accessToken === null) {
            return ['sent' => 0, 'failed' => count($cleanTokens)];
        }

        $projectId = (string) ($sa['project_id'] ?? 'parlink-24474');
        $url = "https://fcm.googleapis.com/v1/projects/{$projectId}/messages:send";

        $sent = 0;
        $failed = 0;
        $invalidTokens = [];

        // تبدیل مقادیر دیتا به رشته طبق استاندارد FCM
        $stringData = [];
        foreach ($data as $k => $v) {
            $stringData[(string) $k] = is_scalar($v) ? (string) $v : json_encode($v, JSON_UNESCAPED_UNICODE);
        }
        $stringData['click_action'] = 'FLUTTER_NOTIFICATION_CLICK';

        foreach ($cleanTokens as $token) {
            $payload = [
                'message' => [
                    'token' => $token,
                    'notification' => [
                        'title' => $title,
                        'body' => $body,
                    ],
                    'data' => $stringData,
                    'android' => [
                        'priority' => 'high',
                        'notification' => [
                            'sound' => 'default',
                            'channel_id' => 'parlink_high_importance',
                            'click_action' => 'FLUTTER_NOTIFICATION_CLICK',
                        ],
                    ],
                    'apns' => [
                        'payload' => [
                            'aps' => [
                                'sound' => 'default',
                                'badge' => 1,
                            ],
                        ],
                    ],
                ],
            ];

            $res = $this->httpPostJson($url, $payload, [
                'Authorization: Bearer ' . $accessToken,
                'Content-Type: application/json; UTF-8',
            ]);

            if ($res['status'] >= 200 && $res['status'] < 300) {
                $sent++;
            } else {
                $failed++;
                // اگر توکن نامعتبر یا منقضی شده، برای حذف نشانه‌گذاری کن
                $bodyStr = (string) ($res['body'] ?? '');
                if (
                    str_contains($bodyStr, 'UNREGISTERED') ||
                    str_contains($bodyStr, 'INVALID_ARGUMENT') ||
                    $res['status'] === 404
                ) {
                    $invalidTokens[] = $token;
                }
            }
        }

        if ($invalidTokens !== []) {
            try {
                $this->deviceTokens->removeInvalidTokens($invalidTokens);
            } catch (Throwable) {
            }
        }

        return ['sent' => $sent, 'failed' => $failed];
    }

    /**
     * دریافت و کش کردن توکن دسترسی OAuth2 از گوگل با Service Account.
     *
     * @param array<string, mixed> $sa
     */
    public function getAccessToken(array $sa): ?string
    {
        $now = time();
        if ($this->cachedAccessToken !== null && $this->accessTokenExpiresAt > ($now + 60)) {
            return $this->cachedAccessToken;
        }

        $privateKey = (string) ($sa['private_key'] ?? '');
        $clientEmail = (string) ($sa['client_email'] ?? '');
        $tokenUri = (string) ($sa['token_uri'] ?? 'https://oauth2.googleapis.com/token');

        if ($privateKey === '' || $clientEmail === '') {
            return null;
        }

        $header = ['alg' => 'RS256', 'typ' => 'JWT'];
        $claims = [
            'iss' => $clientEmail,
            'scope' => 'https://www.googleapis.com/auth/firebase.messaging',
            'aud' => $tokenUri,
            'iat' => $now,
            'exp' => $now + 3600,
        ];

        $b64Header = $this->base64UrlEncode(json_encode($header, JSON_THROW_ON_ERROR));
        $b64Claims = $this->base64UrlEncode(json_encode($claims, JSON_THROW_ON_ERROR));
        $signatureInput = $b64Header . '.' . $b64Claims;

        $binarySignature = '';
        $success = openssl_sign(
            $signatureInput,
            $binarySignature,
            $privateKey,
            OPENSSL_ALGO_SHA256
        );

        if (!$success) {
            return null;
        }

        $jwt = $signatureInput . '.' . $this->base64UrlEncode($binarySignature);

        $response = $this->httpPostForm($tokenUri, [
            'grant_type' => 'urn:ietf:params:oauth:grant-type:jwt-bearer',
            'assertion' => $jwt,
        ]);

        if ($response['status'] !== 200) {
            return null;
        }

        try {
            $json = json_decode((string) $response['body'], true, 512, JSON_THROW_ON_ERROR);
            if (isset($json['access_token']) && is_string($json['access_token'])) {
                $this->cachedAccessToken = $json['access_token'];
                $expiresIn = isset($json['expires_in']) ? (int) $json['expires_in'] : 3600;
                $this->accessTokenExpiresAt = $now + $expiresIn;
                return $this->cachedAccessToken;
            }
        } catch (Throwable) {
            return null;
        }

        return null;
    }

    /** @return array<string, mixed>|null */
    public function loadServiceAccount(): ?array
    {
        $path = $this->serviceAccountPath;
        if ($path === null || !file_exists($path)) {
            $defaultPath = __DIR__ . '/../config/firebase-service-account.json';
            if (file_exists($defaultPath)) {
                $path = $defaultPath;
            }
        }

        if ($path === null || !file_exists($path)) {
            return null;
        }

        try {
            $content = file_get_contents($path);
            if ($content === false) {
                return null;
            }
            /** @var array<string, mixed> $data */
            $data = json_decode($content, true, 512, JSON_THROW_ON_ERROR);
            return $data;
        } catch (Throwable) {
            return null;
        }
    }

    private function base64UrlEncode(string $data): string
    {
        return rtrim(strtr(base64_encode($data), '+/', '-_'), '=');
    }

    /**
     * @param array<string, mixed> $payload
     * @param list<string> $headers
     * @return array{status: int, body: string}
     */
    private function httpPostJson(string $url, array $payload, array $headers): array
    {
        $ch = curl_init($url);
        curl_setopt($ch, CURLOPT_POST, true);
        curl_setopt($ch, CURLOPT_POSTFIELDS, json_encode($payload, JSON_UNESCAPED_UNICODE));
        curl_setopt($ch, CURLOPT_HTTPHEADER, $headers);
        curl_setopt($ch, CURLOPT_RETURNTRANSFER, true);
        curl_setopt($ch, CURLOPT_TIMEOUT, 6);
        curl_setopt($ch, CURLOPT_CONNECTTIMEOUT, 4);

        $body = (string) curl_exec($ch);
        $status = (int) curl_getinfo($ch, CURLINFO_HTTP_CODE);
        curl_close($ch);

        return ['status' => $status, 'body' => $body];
    }

    /**
     * @param array<string, string> $form
     * @return array{status: int, body: string}
     */
    private function httpPostForm(string $url, array $form): array
    {
        $ch = curl_init($url);
        curl_setopt($ch, CURLOPT_POST, true);
        curl_setopt($ch, CURLOPT_POSTFIELDS, http_build_query($form));
        curl_setopt($ch, CURLOPT_HTTPHEADER, ['Content-Type: application/x-www-form-urlencoded']);
        curl_setopt($ch, CURLOPT_RETURNTRANSFER, true);
        curl_setopt($ch, CURLOPT_TIMEOUT, 6);
        curl_setopt($ch, CURLOPT_CONNECTTIMEOUT, 4);

        $body = (string) curl_exec($ch);
        $status = (int) curl_getinfo($ch, CURLINFO_HTTP_CODE);
        curl_close($ch);

        return ['status' => $status, 'body' => $body];
    }
}
