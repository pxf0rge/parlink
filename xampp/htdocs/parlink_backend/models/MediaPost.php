<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

/**
 * محتوای منتشرشده توسط یک سازمان رسانه‌ای تأییدشده.
 */
final class MediaPost
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function create(int $mediaId, string $body, ?string $imagePath = null): int
    {
        $stmt = $this->db->prepare(
            'INSERT INTO media_posts (media_id, body, image_path)
             VALUES (:media_id, :body, :image_path)'
        );
        $stmt->execute([
            'media_id' => $mediaId,
            'body' => $body,
            'image_path' => $imagePath,
        ]);
        return (int) $this->db->lastInsertId();
    }

    public function listByMedia(int $mediaId, int $limit = 30): array
    {
        $stmt = $this->db->prepare(
            'SELECT id, media_id, body, image_path, like_count, created_at
             FROM media_posts
             WHERE media_id = :media_id
             ORDER BY id DESC
             LIMIT :limit'
        );
        $stmt->bindValue('media_id', $mediaId, PDO::PARAM_INT);
        $stmt->bindValue('limit', $limit, PDO::PARAM_INT);
        $stmt->execute();
        return $stmt->fetchAll();
    }

    public function findById(int $id): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT p.*, m.name AS media_name, m.city AS media_city, m.verification_status
             FROM media_posts p
             INNER JOIN media_organizations m ON m.id = p.media_id
             WHERE p.id = :id
             LIMIT 1'
        );
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch();
        return $row === false ? null : $row;
    }

    public function likedByUser(int $postId, int $userId): bool
    {
        $stmt = $this->db->prepare(
            'SELECT 1 FROM media_post_likes WHERE post_id = :pid AND user_id = :uid LIMIT 1'
        );
        $stmt->execute(['pid' => $postId, 'uid' => $userId]);
        return (bool) $stmt->fetchColumn();
    }

    /** @return list<int> */
    public function likedPostIdsForUser(int $userId, array $postIds): array
    {
        if ($postIds === []) {
            return [];
        }
        $placeholders = implode(',', array_fill(0, count($postIds), '?'));
        $stmt = $this->db->prepare(
            "SELECT post_id FROM media_post_likes
             WHERE user_id = ? AND post_id IN ({$placeholders})"
        );
        $stmt->execute([$userId, ...array_values($postIds)]);
        return array_map('intval', $stmt->fetchAll(PDO::FETCH_COLUMN) ?: []);
    }

    public function addLike(int $postId, int $userId): bool
    {
        try {
            $stmt = $this->db->prepare(
                'INSERT INTO media_post_likes (post_id, user_id) VALUES (:pid, :uid)'
            );
            $stmt->execute(['pid' => $postId, 'uid' => $userId]);
            $this->db->prepare(
                'UPDATE media_posts SET like_count = like_count + 1 WHERE id = :id'
            )->execute(['id' => $postId]);
            return true;
        } catch (\PDOException) {
            return false;
        }
    }

    public function removeLike(int $postId, int $userId): bool
    {
        $stmt = $this->db->prepare(
            'DELETE FROM media_post_likes WHERE post_id = :pid AND user_id = :uid'
        );
        $stmt->execute(['pid' => $postId, 'uid' => $userId]);
        if ($stmt->rowCount() === 0) {
            return false;
        }
        $this->db->prepare(
            'UPDATE media_posts SET like_count = GREATEST(like_count - 1, 0) WHERE id = :id'
        )->execute(['id' => $postId]);
        return true;
    }
}
