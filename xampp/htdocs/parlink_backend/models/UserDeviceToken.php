<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

final class UserDeviceToken
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function upsertToken(
        int $userId,
        string $fcmToken,
        string $platform = 'android',
        ?string $deviceModel = null
    ): void {
        $fcmToken = trim($fcmToken);
        if ($userId <= 0 || $fcmToken === '') {
            return;
        }

        $platform = strtolower(trim($platform));
        if (!in_array($platform, ['android', 'ios', 'web'], true)) {
            $platform = 'android';
        }

        $stmt = $this->db->prepare(
            'INSERT INTO user_device_tokens (user_id, fcm_token, platform, device_model, updated_at)
             VALUES (:uid, :token, :platform, :model, NOW())
             ON DUPLICATE KEY UPDATE
                 platform = VALUES(platform),
                 device_model = VALUES(device_model),
                 updated_at = NOW()'
        );

        $stmt->execute([
            'uid' => $userId,
            'token' => $fcmToken,
            'platform' => $platform,
            'model' => $deviceModel !== null ? mb_substr(trim($deviceModel), 0, 100) : null,
        ]);
    }

    public function removeToken(int $userId, string $fcmToken): void
    {
        $fcmToken = trim($fcmToken);
        if ($userId <= 0 || $fcmToken === '') {
            return;
        }

        $stmt = $this->db->prepare(
            'DELETE FROM user_device_tokens WHERE user_id = :uid AND fcm_token = :token'
        );
        $stmt->execute(['uid' => $userId, 'token' => $fcmToken]);
    }

    /**
     * حذف توکن‌های نامعتبر یا منقضی شده که از سمت FCM خطا برگردانده‌اند.
     *
     * @param list<string> $tokens
     */
    public function removeInvalidTokens(array $tokens): void
    {
        $clean = array_values(array_filter(array_map('trim', $tokens)));
        if ($clean === []) {
            return;
        }

        $placeholders = implode(',', array_fill(0, count($clean), '?'));
        $stmt = $this->db->prepare(
            "DELETE FROM user_device_tokens WHERE fcm_token IN ($placeholders)"
        );
        $stmt->execute($clean);
    }

    /**
     * دریافت لیست توکن‌های فعال یک کاربر.
     *
     * @return list<array{fcm_token: string, platform: string, device_model: ?string}>
     */
    public function listTokensForUser(int $userId): array
    {
        if ($userId <= 0) {
            return [];
        }

        $stmt = $this->db->prepare(
            'SELECT fcm_token, platform, device_model
             FROM user_device_tokens
             WHERE user_id = :uid
             ORDER BY updated_at DESC
             LIMIT 10'
        );
        $stmt->execute(['uid' => $userId]);

        /** @var list<array{fcm_token: string, platform: string, device_model: ?string}> */
        return $stmt->fetchAll(PDO::FETCH_ASSOC) ?: [];
    }

    /**
     * دریافت توکن‌های چند کاربر (برای اعلان‌های گروهی یا دفتر).
     *
     * @param list<int> $userIds
     * @return list<array{user_id: int, fcm_token: string, platform: string}>
     */
    public function listTokensForUsers(array $userIds): array
    {
        $ids = array_values(array_filter(array_map('intval', $userIds), static fn (int $i): bool => $i > 0));
        if ($ids === []) {
            return [];
        }

        $placeholders = implode(',', array_fill(0, count($ids), '?'));
        $stmt = $this->db->prepare(
            "SELECT user_id, fcm_token, platform
             FROM user_device_tokens
             WHERE user_id IN ($placeholders)
             ORDER BY updated_at DESC"
        );
        $stmt->execute($ids);

        /** @var list<array{user_id: int, fcm_token: string, platform: string}> */
        return $stmt->fetchAll(PDO::FETCH_ASSOC) ?: [];
    }
}
