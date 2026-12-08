<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

final class SharafCollaboration
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function getStatus(int $userId, string $issueId): array
    {
        $stmt = $this->db->prepare(
            'SELECT * FROM sharaf_collaborations WHERE user_id = :user_id AND issue_id = :issue_id LIMIT 1'
        );
        $stmt->execute(['user_id' => $userId, 'issue_id' => $issueId]);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);

        return $row ?: [
            'user_id' => $userId,
            'issue_id' => $issueId,
            'join_status' => 'none',
            'claimed_task' => 0,
        ];
    }

    public function setStatus(int $userId, string $issueId, string $status, ?int $invitationId = null, bool $claimedTask = false): bool
    {
        $sql = 'INSERT INTO sharaf_collaborations (user_id, issue_id, invitation_id, join_status, claimed_task)
                VALUES (:user_id, :issue_id, :inv_id, :status, :claimed)
                ON DUPLICATE KEY UPDATE
                    invitation_id = COALESCE(VALUES(invitation_id), invitation_id),
                    join_status = VALUES(join_status),
                    claimed_task = VALUES(claimed_task)';

        $stmt = $this->db->prepare($sql);
        return $stmt->execute([
            'user_id' => $userId,
            'issue_id' => $issueId,
            'inv_id' => $invitationId,
            'status' => $status,
            'claimed' => (int) $claimedTask,
        ]);
    }

    public function getUserCollaborations(int $userId): array
    {
        $stmt = $this->db->prepare(
            'SELECT c.*,
                    i.title_fa AS issue_title,
                    i.subtitle_fa AS issue_subtitle,
                    i.commission_name,
                    i.priority_level,
                    i.owner_name_fa,
                    i.timeframe_fa,
                    (SELECT COUNT(*) FROM sharaf_records r WHERE r.user_id = c.user_id AND r.issue_id = c.issue_id) AS user_records_count
             FROM sharaf_collaborations c
             JOIN sharaf_issues i ON i.id = c.issue_id AND i.is_active = 1
             WHERE c.user_id = :user_id AND c.join_status != "none"
             ORDER BY FIELD(c.join_status, "accepted", "pending", "declined"), c.updated_at DESC'
        );
        $stmt->execute(['user_id' => $userId]);
        $rows = $stmt->fetchAll(PDO::FETCH_ASSOC) ?: [];

        $wgStmt = $this->db->prepare(
            'SELECT id, name_fa, lead_name, target_role FROM sharaf_workgroups WHERE issue_id = :issue_id AND status = "active" ORDER BY id ASC'
        );
        foreach ($rows as &$row) {
            $wgStmt->execute(['issue_id' => $row['issue_id']]);
            $row['workgroups'] = $wgStmt->fetchAll(PDO::FETCH_ASSOC) ?: [];
            $row['claimed_task'] = ((int) ($row['claimed_task'] ?? 0)) === 1;
            $row['user_records_count'] = (int) ($row['user_records_count'] ?? 0);
        }
        unset($row);

        return $rows;
    }
}
