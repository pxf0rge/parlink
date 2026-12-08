<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

/**
 * درخواست‌های مصاحبه/دیدار رسانه‌ها با نماینده.
 */
final class MediaInterviewRequest
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function create(array $data): int
    {
        $stmt = $this->db->prepare(
            'INSERT INTO media_interview_requests
                (media_id, rep_user_id, interview_type, subject, questions, preferred_label)
             VALUES
                (:media_id, :rep_user_id, :interview_type, :subject, :questions, :preferred_label)'
        );
        $stmt->execute([
            'media_id' => $data['mediaId'],
            'rep_user_id' => $data['repUserId'],
            'interview_type' => $data['interviewType'],
            'subject' => $data['subject'],
            'questions' => $data['questions'] ?? null,
            'preferred_label' => $data['preferredLabel'] ?? null,
        ]);
        return (int) $this->db->lastInsertId();
    }

    public function findById(int $id): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT i.*, m.name AS media_name, m.media_type, m.verification_status,
                    u.first_name AS rep_first_name, u.last_name AS rep_last_name
             FROM media_interview_requests i
             INNER JOIN media_organizations m ON m.id = i.media_id
             INNER JOIN users u ON u.id = i.rep_user_id
             WHERE i.id = :id LIMIT 1'
        );
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch();
        return $row === false ? null : $row;
    }

    public function listForMedia(int $mediaId, int $limit = 50): array
    {
        $stmt = $this->db->prepare(
            'SELECT i.*, u.first_name AS rep_first_name, u.last_name AS rep_last_name
             FROM media_interview_requests i
             INNER JOIN users u ON u.id = i.rep_user_id
             WHERE i.media_id = :media_id
             ORDER BY FIELD(i.status, "pending", "approved", "scheduled", "published", "rejected"), i.id DESC
             LIMIT :limit'
        );
        $stmt->bindValue('media_id', $mediaId, PDO::PARAM_INT);
        $stmt->bindValue('limit', $limit, PDO::PARAM_INT);
        $stmt->execute();
        return $stmt->fetchAll();
    }

    public function listForRepresentative(int $repUserId, int $limit = 60): array
    {
        $stmt = $this->db->prepare(
            'SELECT i.*, m.name AS media_name, m.media_type
             FROM media_interview_requests i
             INNER JOIN media_organizations m ON m.id = i.media_id
             WHERE i.rep_user_id = :rep_user_id
             ORDER BY FIELD(i.status, "pending", "approved", "scheduled", "published", "rejected"), i.id DESC
             LIMIT :limit'
        );
        $stmt->bindValue('rep_user_id', $repUserId, PDO::PARAM_INT);
        $stmt->bindValue('limit', $limit, PDO::PARAM_INT);
        $stmt->execute();
        return $stmt->fetchAll();
    }

    public function listPublished(int $limit = 40): array
    {
        $stmt = $this->db->prepare(
            'SELECT i.*, m.name AS media_name,
                    u.first_name AS rep_first_name, u.last_name AS rep_last_name
             FROM media_interview_requests i
             INNER JOIN media_organizations m ON m.id = i.media_id
             INNER JOIN users u ON u.id = i.rep_user_id
             WHERE i.status = "published"
             ORDER BY i.id DESC LIMIT :limit'
        );
        $stmt->bindValue('limit', $limit, PDO::PARAM_INT);
        $stmt->execute();
        return $stmt->fetchAll();
    }

    public function update(int $id, array $fields): void
    {
        $allowed = ['status', 'appointment_label', 'rep_note', 'published_post_id'];
        $sets = [];
        $params = ['id' => $id];
        foreach ($allowed as $column) {
            if (array_key_exists($column, $fields)) {
                $sets[] = "$column = :$column";
                $params[$column] = $fields[$column];
            }
        }
        if ($sets === []) {
            return;
        }
        $sql = 'UPDATE media_interview_requests SET ' . implode(', ', $sets) . ' WHERE id = :id';
        $this->db->prepare($sql)->execute($params);
    }
}
