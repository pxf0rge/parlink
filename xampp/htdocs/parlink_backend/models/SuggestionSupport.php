<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

/**
 * حمایت شهروندان از پیشنهادها — هر کاربر فقط یک حمایت برای هر پیشنهاد.
 */
final class SuggestionSupport
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function add(int $suggestionId, int $userId): bool
    {
        $stmt = $this->db->prepare(
            'INSERT IGNORE INTO suggestion_supports (suggestion_id, user_id)
             VALUES (:suggestion_id, :user_id)'
        );
        $stmt->execute(['suggestion_id' => $suggestionId, 'user_id' => $userId]);
        return $stmt->rowCount() > 0;
    }

    public function remove(int $suggestionId, int $userId): bool
    {
        $stmt = $this->db->prepare(
            'DELETE FROM suggestion_supports WHERE suggestion_id = :suggestion_id AND user_id = :user_id'
        );
        $stmt->execute(['suggestion_id' => $suggestionId, 'user_id' => $userId]);
        return $stmt->rowCount() > 0;
    }

    public function exists(int $suggestionId, int $userId): bool
    {
        $stmt = $this->db->prepare(
            'SELECT 1 FROM suggestion_supports WHERE suggestion_id = :suggestion_id AND user_id = :user_id LIMIT 1'
        );
        $stmt->execute(['suggestion_id' => $suggestionId, 'user_id' => $userId]);
        return $stmt->fetchColumn() !== false;
    }

    public function supporters(int $suggestionId, int $limit = 60): array
    {
        $stmt = $this->db->prepare(
            'SELECT u.id, u.first_name, u.last_name, c.name AS city_name
             FROM suggestion_supports ss
             INNER JOIN users u ON u.id = ss.user_id
             LEFT JOIN cities c ON c.id = u.city_id
             WHERE ss.suggestion_id = :suggestion_id
             ORDER BY ss.id ASC
             LIMIT :limit'
        );
        $stmt->bindValue('suggestion_id', $suggestionId, PDO::PARAM_INT);
        $stmt->bindValue('limit', $limit, PDO::PARAM_INT);
        $stmt->execute();
        return $stmt->fetchAll();
    }
}
