<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

final class SharafFeedback
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function addFeedback(
        string $recordId,
        ?int $authorUserId,
        string $reviewerRole,
        string $decision,
        string $feedbackText
    ): int {
        $stmt = $this->db->prepare(
            'INSERT INTO sharaf_feedbacks (
                record_id, author_user_id, reviewer_role, decision, feedback_text
            ) VALUES (
                :record_id, :author_id, :reviewer_role, :decision, :feedback_text
            )'
        );
        $stmt->execute([
            'record_id' => $recordId,
            'author_id' => $authorUserId,
            'reviewer_role' => $reviewerRole,
            'decision' => $decision,
            'feedback_text' => $feedbackText,
        ]);

        return (int) $this->db->lastInsertId();
    }

    public function getByRecord(string $recordId): array
    {
        $stmt = $this->db->prepare(
            "SELECT f.*,
                    COALESCE(NULLIF(u.full_name, ''), CASE WHEN f.reviewer_role = 'admin' THEN 'مدیر سامانه پارلینک' ELSE 'کاربر شرف' END) AS reviewer_name,
                    COALESCE(NULLIF(u.job_title, ''), CASE WHEN f.reviewer_role = 'admin' THEN 'مدیریت سامانه' ELSE '' END) AS reviewer_job
             FROM sharaf_feedbacks f
             LEFT JOIN sharaf_users u ON u.id = f.author_user_id
             WHERE f.record_id = :record_id
             ORDER BY f.created_at ASC"
        );
        $stmt->execute(['record_id' => $recordId]);
        return $stmt->fetchAll(PDO::FETCH_ASSOC);
    }
}
