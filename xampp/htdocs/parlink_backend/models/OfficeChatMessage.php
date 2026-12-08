<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

final class OfficeChatMessage
{
    public function __construct(private readonly PDO $db)
    {
    }

    /** @param array{url?:string,name?:string,mime?:string,size?:int}|null $attachment */
    public function create(
        int $citizenUserId,
        int $representativeUserId,
        int $senderUserId,
        string $body,
        ?array $attachment = null,
    ): int {
        $stmt = $this->db->prepare(
            'INSERT INTO office_chat_messages
                (citizen_user_id, representative_user_id, sender_user_id, body,
                 attachment_url, attachment_name, attachment_mime, attachment_size)
             VALUES
                (:citizen_user_id, :representative_user_id, :sender_user_id, :body,
                 :attachment_url, :attachment_name, :attachment_mime, :attachment_size)'
        );
        $stmt->execute([
            'citizen_user_id' => $citizenUserId,
            'representative_user_id' => $representativeUserId,
            'sender_user_id' => $senderUserId,
            'body' => $body,
            'attachment_url' => $attachment['url'] ?? null,
            'attachment_name' => $attachment['name'] ?? null,
            'attachment_mime' => $attachment['mime'] ?? null,
            'attachment_size' => $attachment['size'] ?? null,
        ]);
        return (int) $this->db->lastInsertId();
    }

    public function findById(int $id): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT m.*,
                    u.first_name AS sender_first_name, u.last_name AS sender_last_name, u.role AS sender_role
             FROM office_chat_messages m
             INNER JOIN users u ON u.id = m.sender_user_id
             WHERE m.id = :id
             LIMIT 1'
        );
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch();
        return $row === false ? null : $row;
    }

    /** @return list<array<string, mixed>> */
    public function listThread(
        int $citizenUserId,
        int $representativeUserId,
        ?int $beforeId = null,
        ?int $afterId = null,
        int $limit = 100,
    ): array {
        $where = 'citizen_user_id = :cid AND representative_user_id = :rid';
        $params = [
            'cid' => $citizenUserId,
            'rid' => $representativeUserId,
        ];
        if ($beforeId !== null && $beforeId > 0) {
            $where .= ' AND m.id < :before_id';
            $params['before_id'] = $beforeId;
        }
        if ($afterId !== null && $afterId > 0) {
            $where .= ' AND m.id > :after_id';
            $params['after_id'] = $afterId;
        }
        $limit = max(1, min(200, $limit));
        $stmt = $this->db->prepare(
            "SELECT m.*,
                    u.first_name AS sender_first_name, u.last_name AS sender_last_name, u.role AS sender_role
             FROM office_chat_messages m
             INNER JOIN users u ON u.id = m.sender_user_id
             WHERE {$where}
             ORDER BY m.id ASC
             LIMIT {$limit}"
        );
        $stmt->execute($params);
        return $stmt->fetchAll() ?: [];
    }

    /**
     * ثبت مشاهده شدن (سین شدن) پیام‌های طرف مقابل توسط کاربر مشاهده‌کننده.
     */
    public function markSeen(int $citizenUserId, int $representativeUserId, int $viewerUserId): int
    {
        $stmt = $this->db->prepare(
            'UPDATE office_chat_messages
             SET seen_at = CURRENT_TIMESTAMP
             WHERE citizen_user_id = :cid
               AND representative_user_id = :rid
               AND sender_user_id <> :viewer_id
               AND seen_at IS NULL'
        );
        $stmt->execute([
            'cid' => $citizenUserId,
            'rid' => $representativeUserId,
            'viewer_id' => $viewerUserId,
        ]);
        return $stmt->rowCount();
    }

    /**
     * آخرین پیام هر شهروند برای صف دفتر نماینده (صندوق مردم).
     *
     * @return list<array<string, mixed>>
     */
    public function inboxForRepresentative(int $representativeUserId, int $limit = 80): array
    {
        $limit = max(1, min(200, $limit));
        $stmt = $this->db->prepare(
            "SELECT m.*,
                    c.first_name AS citizen_first_name, c.last_name AS citizen_last_name,
                    c.phone_number AS citizen_phone,
                    c.electoral_district AS citizen_district,
                    ct.name AS citizen_city_name,
                    pv.name AS citizen_province_name,
                    (SELECT COUNT(*) FROM office_chat_messages x
                     WHERE x.citizen_user_id = m.citizen_user_id
                       AND x.representative_user_id = m.representative_user_id
                       AND x.sender_user_id = m.citizen_user_id
                       AND x.seen_at IS NULL
                    ) AS unread_from_citizen
             FROM office_chat_messages m
             INNER JOIN users c ON c.id = m.citizen_user_id
             LEFT JOIN cities ct ON ct.id = c.city_id
             LEFT JOIN provinces pv ON pv.id = ct.province_id
             INNER JOIN (
                SELECT citizen_user_id, MAX(id) AS max_id
                FROM office_chat_messages
                WHERE representative_user_id = :rid
                GROUP BY citizen_user_id
             ) latest ON latest.max_id = m.id
             WHERE m.representative_user_id = :rid2
             ORDER BY m.id DESC
             LIMIT {$limit}"
        );
        $stmt->execute([
            'rid' => $representativeUserId,
            'rid2' => $representativeUserId,
        ]);
        return $stmt->fetchAll() ?: [];
    }
}
