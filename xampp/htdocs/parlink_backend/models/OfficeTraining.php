<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

/**
 * آموزش‌های مسئولان دفتر + پیشرفت هر کاربر.
 */
final class OfficeTraining
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function listAll(?string $audience = null, int $limit = 60): array
    {
        $where = '';
        $params = [];
        if ($audience === 'office_head') {
            $where = "WHERE target_audience IN ('office_head', 'both')";
        } elseif ($audience === 'advisors') {
            $where = "WHERE target_audience IN ('advisors', 'both')";
        }

        $sql = "SELECT * FROM office_trainings $where ORDER BY id ASC LIMIT " . (int) $limit;
        return $this->db->query($sql)->fetchAll();
    }

    public function findById(int $id): ?array
    {
        $stmt = $this->db->prepare('SELECT * FROM office_trainings WHERE id = :id LIMIT 1');
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch();
        return $row === false ? null : $row;
    }

    public function create(array $data): int
    {
        $audience = $data['target_audience'] ?? $data['targetAudience'] ?? 'both';
        if (!in_array($audience, ['both', 'office_head', 'advisors'], true)) {
            $audience = 'both';
        }

        $stmt = $this->db->prepare(
            'INSERT INTO office_trainings (title, category, summary, content, duration_min, target_audience, author_user_id)
             VALUES (:title, :category, :summary, :content, :duration_min, :target_audience, :author_user_id)'
        );
        $stmt->execute([
            'title' => $data['title'],
            'category' => $data['category'] ?? 'عمومی',
            'summary' => $data['summary'] ?? null,
            'content' => $data['content'] ?? null,
            'duration_min' => (int) ($data['durationMin'] ?? 15),
            'target_audience' => $audience,
            'author_user_id' => $data['authorUserId'] ?? null,
        ]);
        return (int) $this->db->lastInsertId();
    }

    public function completedIdsForUser(int $userId): array
    {
        $stmt = $this->db->prepare(
            'SELECT training_id FROM office_training_progress WHERE user_id = :user_id'
        );
        $stmt->execute(['user_id' => $userId]);
        return array_map('intval', $stmt->fetchAll(PDO::FETCH_COLUMN));
    }

    public function markCompleted(int $trainingId, int $userId): bool
    {
        $stmt = $this->db->prepare(
            'INSERT IGNORE INTO office_training_progress (training_id, user_id) VALUES (:training_id, :user_id)'
        );
        $stmt->execute(['training_id' => $trainingId, 'user_id' => $userId]);
        return $stmt->rowCount() > 0;
    }
}
