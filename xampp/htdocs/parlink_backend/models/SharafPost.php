<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

final class SharafPost
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function getByUser(int $userId, string $viewer = 'owner'): array
    {
        $sql = 'SELECT * FROM sharaf_posts WHERE user_id = :user_id';
        if ($viewer !== 'owner') {
            $sql .= ' AND status = "published"';
            if ($viewer === 'rep') {
                $sql .= ' AND audience IN ("all", "rep")';
            } elseif ($viewer === 'peer') {
                $sql .= ' AND audience IN ("all", "peer")';
            }
        }
        $sql .= ' ORDER BY created_at DESC';

        $stmt = $this->db->prepare($sql);
        $stmt->execute(['user_id' => $userId]);
        return $stmt->fetchAll(PDO::FETCH_ASSOC);
    }

    public function create(int $userId, array $data): int
    {
        $stmt = $this->db->prepare(
            'INSERT INTO sharaf_posts (
                user_id, title, body, format, audience, status
            ) VALUES (
                :user_id, :title, :body, :format, :audience, :status
            )'
        );
        $stmt->execute([
            'user_id' => $userId,
            'title' => (string) $data['title'],
            'body' => (string) ($data['body'] ?? ''),
            'format' => (string) ($data['format'] ?? 'یادداشت'),
            'audience' => $data['audience'] ?? 'all',
            'status' => $data['status'] ?? 'published',
        ]);
        return (int) $this->db->lastInsertId();
    }

    public function toggleLike(int $id): int
    {
        $stmt = $this->db->prepare('UPDATE sharaf_posts SET likes_count = likes_count + 1 WHERE id = :id');
        $stmt->execute(['id' => $id]);

        $check = $this->db->prepare('SELECT likes_count FROM sharaf_posts WHERE id = :id');
        $check->execute(['id' => $id]);
        return (int) $check->fetchColumn();
    }
}
