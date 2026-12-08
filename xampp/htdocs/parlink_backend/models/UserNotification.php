<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

final class UserNotification
{
    public function __construct(private readonly PDO $db)
    {
    }

    /** @return list<array<string, mixed>> */
    public function listForUser(int $userId, int $limit = 80): array
    {
        $stmt = $this->db->prepare(
            'SELECT * FROM user_notifications
             WHERE user_id = :uid
             ORDER BY is_read ASC, id DESC
             LIMIT :limit'
        );
        $stmt->bindValue('uid', $userId, PDO::PARAM_INT);
        $stmt->bindValue('limit', $limit, PDO::PARAM_INT);
        $stmt->execute();
        return $stmt->fetchAll() ?: [];
    }

    public function unreadCount(int $userId): int
    {
        $stmt = $this->db->prepare(
            'SELECT COUNT(*) FROM user_notifications WHERE user_id = :uid AND is_read = 0'
        );
        $stmt->execute(['uid' => $userId]);
        return (int) $stmt->fetchColumn();
    }

    /** @param array<string, mixed> $data */
    public function upsertDedupe(array $data): void
    {
        $stmt = $this->db->prepare(
            'INSERT INTO user_notifications
                (user_id, category, title, body, ref_kind, ref_id, dedupe_key, is_read)
             VALUES
                (:user_id, :category, :title, :body, :ref_kind, :ref_id, :dedupe_key, 0)
             ON DUPLICATE KEY UPDATE
                title = VALUES(title),
                body = VALUES(body),
                category = VALUES(category)'
        );
        $stmt->execute([
            'user_id' => $data['userId'],
            'category' => $data['category'],
            'title' => $data['title'],
            'body' => $data['body'],
            'ref_kind' => $data['refKind'] ?? null,
            'ref_id' => $data['refId'] ?? null,
            'dedupe_key' => $data['dedupeKey'],
        ]);
    }

    public function markRead(int $userId, int $id): bool
    {
        $stmt = $this->db->prepare(
            'UPDATE user_notifications SET is_read = 1
             WHERE id = :id AND user_id = :uid AND is_read = 0'
        );
        $stmt->execute(['id' => $id, 'uid' => $userId]);
        return $stmt->rowCount() > 0;
    }

    public function markAllRead(int $userId): int
    {
        $stmt = $this->db->prepare(
            'UPDATE user_notifications SET is_read = 1
             WHERE user_id = :uid AND is_read = 0'
        );
        $stmt->execute(['uid' => $userId]);
        return $stmt->rowCount();
    }

    public function findByIdForUser(int $userId, int $id): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT * FROM user_notifications WHERE id = :id AND user_id = :uid LIMIT 1'
        );
        $stmt->execute(['id' => $id, 'uid' => $userId]);
        $row = $stmt->fetch();
        return $row === false ? null : $row;
    }

    /** @return list<array<string, mixed>> */
    public function listRecent(int $limit = 50): array
    {
        $limit = max(1, min(100, $limit));
        $stmt = $this->db->prepare(
            'SELECT un.*,
                    TRIM(CONCAT(COALESCE(u.first_name, \'\'), \' \', COALESCE(u.last_name, \'\'))) AS full_name,
                    u.phone_number,
                    u.role
             FROM user_notifications un
             LEFT JOIN users u ON u.id = un.user_id
             ORDER BY un.id DESC
             LIMIT :limit'
        );
        $stmt->bindValue('limit', $limit, PDO::PARAM_INT);
        $stmt->execute();
        return $stmt->fetchAll() ?: [];
    }
}

