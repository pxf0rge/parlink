<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

final class NetworkMessage
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function findByPollId(int $pollId, int $roomId): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT m.*,
                    u.first_name AS author_first_name,
                    u.last_name AS author_last_name,
                    u.avatar_url AS author_avatar_url,
                    c.name AS author_city_name
             FROM network_messages m
             INNER JOIN users u ON u.id = m.author_id
             LEFT JOIN cities c ON c.id = u.city_id
             WHERE m.poll_id = :poll_id AND m.room_id = :room_id AND m.deleted_at IS NULL
             LIMIT 1'
        );
        $stmt->execute(['poll_id' => $pollId, 'room_id' => $roomId]);
        $row = $stmt->fetch();
        return $row === false ? null : $row;
    }

    public function findBySuggestionId(int $suggestionId): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT m.*,
                    u.first_name AS author_first_name,
                    u.last_name AS author_last_name,
                    u.avatar_url AS author_avatar_url,
                    c.name AS author_city_name
             FROM network_messages m
             INNER JOIN users u ON u.id = m.author_id
             LEFT JOIN cities c ON c.id = u.city_id
             WHERE m.suggestion_id = :suggestion_id
               AND m.type = \'suggestion\'
               AND m.deleted_at IS NULL
             ORDER BY m.id DESC
             LIMIT 1'
        );
        $stmt->execute(['suggestion_id' => $suggestionId]);
        $row = $stmt->fetch();
        return $row === false ? null : $row;
    }

    public function create(array $data): int
    {
        $stmt = $this->db->prepare(
            'INSERT INTO network_messages
                (room_id, author_id, type, body, image_url, reply_to_id, suggestion_id, poll_id)
             VALUES
                (:room_id, :author_id, :type, :body, :image_url, :reply_to_id, :suggestion_id, :poll_id)'
        );
        $stmt->execute([
            'room_id' => $data['roomId'],
            'author_id' => $data['authorId'],
            'type' => $data['type'],
            'body' => $data['body'] ?? null,
            'image_url' => $data['imageUrl'] ?? null,
            'reply_to_id' => $data['replyToId'] ?? null,
            'suggestion_id' => $data['suggestionId'] ?? null,
            'poll_id' => $data['pollId'] ?? null,
        ]);
        return (int) $this->db->lastInsertId();
    }

    public function findById(int $id): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT m.*,
                    u.first_name AS author_first_name,
                    u.last_name AS author_last_name,
                    u.avatar_url AS author_avatar_url,
                    c.name AS author_city_name
             FROM network_messages m
             INNER JOIN users u ON u.id = m.author_id
             LEFT JOIN cities c ON c.id = u.city_id
             WHERE m.id = :id AND m.deleted_at IS NULL
             LIMIT 1'
        );
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch();
        return $row === false ? null : $row;
    }

    /** @return list<array<string, mixed>> */
    public function listForRoom(int $roomId, ?int $beforeId, ?int $afterId, int $limit): array
    {
        $limit = min(50, max(1, $limit));
        $sql = 'SELECT m.*,
                       u.first_name AS author_first_name,
                       u.last_name AS author_last_name,
                       u.avatar_url AS author_avatar_url,
                       c.name AS author_city_name
                FROM network_messages m
                INNER JOIN users u ON u.id = m.author_id
                LEFT JOIN cities c ON c.id = u.city_id
                WHERE m.room_id = :room_id AND m.deleted_at IS NULL';
        $params = ['room_id' => $roomId];

        if ($beforeId !== null && $beforeId > 0) {
            $sql .= ' AND m.id < :before_id';
            $params['before_id'] = $beforeId;
        }
        if ($afterId !== null && $afterId > 0) {
            $sql .= ' AND m.id > :after_id';
            $params['after_id'] = $afterId;
        }

        $sql .= ' ORDER BY m.id DESC LIMIT ' . $limit;
        $stmt = $this->db->prepare($sql);
        $stmt->execute($params);
        return $stmt->fetchAll() ?: [];
    }

    public function setReaction(int $messageId, int $userId, ?string $value): void
    {
        if ($value === null) {
            $stmt = $this->db->prepare(
                'DELETE FROM network_message_reactions WHERE message_id = :message_id AND user_id = :user_id'
            );
            $stmt->execute(['message_id' => $messageId, 'user_id' => $userId]);
            return;
        }

        $stmt = $this->db->prepare(
            'INSERT INTO network_message_reactions (message_id, user_id, value)
             VALUES (:message_id, :user_id, :value)
             ON DUPLICATE KEY UPDATE value = VALUES(value)'
        );
        $stmt->execute([
            'message_id' => $messageId,
            'user_id' => $userId,
            'value' => $value,
        ]);
    }

    /** @return array{likeCount:int,dislikeCount:int,myReaction:?string} */
    public function reactionSummary(int $messageId, int $viewerId): array
    {
        $stmt = $this->db->prepare(
            'SELECT
                SUM(value = \'like\') AS like_count,
                SUM(value = \'dislike\') AS dislike_count
             FROM network_message_reactions
             WHERE message_id = :message_id'
        );
        $stmt->execute(['message_id' => $messageId]);
        $counts = $stmt->fetch() ?: [];

        $mine = $this->db->prepare(
            'SELECT value FROM network_message_reactions
             WHERE message_id = :message_id AND user_id = :user_id LIMIT 1'
        );
        $mine->execute(['message_id' => $messageId, 'user_id' => $viewerId]);
        $my = $mine->fetchColumn();

        return [
            'likeCount' => (int) ($counts['like_count'] ?? 0),
            'dislikeCount' => (int) ($counts['dislike_count'] ?? 0),
            'myReaction' => $my === false || $my === null ? null : (string) $my,
        ];
    }
}
