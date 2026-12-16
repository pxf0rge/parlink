<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

final class SharafInvitation
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function findById(int $id): ?array
    {
        $stmt = $this->db->prepare('SELECT * FROM sharaf_invitations WHERE id = :id LIMIT 1');
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);
        return $row ?: null;
    }

    public function getForUserRole(string $roleId, ?string $issueId = null): array
    {
        $roles = array_values(array_unique(match ($roleId) {
            'university_prof', 'academia' => ['academia', 'university_prof'],
            'specialist', 'expert' => ['expert', 'specialist'],
            'young_innovator', 'innovation' => ['innovation', 'young_innovator'],
            'civic_lead', 'ngo' => ['ngo', 'civic_lead'],
            'press_rep', 'media' => ['media', 'press_rep'],
            'school', 'student' => [$roleId],
            'mp_rep', 'mp_office' => ['mp_office', 'mp_rep'],
            default => [$roleId],
        }));

        $placeholders = [];
        $params = [];
        foreach ($roles as $idx => $r) {
            $k = 'r' . $idx;
            $placeholders[] = ':' . $k;
            $params[$k] = $r;
        }
        $inSql = implode(', ', $placeholders);

        $sql = "SELECT inv.*, i.title_fa AS issue_title, i.commission_name, i.priority_level AS issue_priority,
                       i.owner_name_fa, i.timeframe_fa
                FROM sharaf_invitations inv
                JOIN sharaf_issues i ON i.id = inv.issue_id AND i.is_active = 1
                WHERE inv.target_role_id IN ({$inSql})
                  AND inv.status = \"open\"
                  AND (inv.expires_at IS NULL OR inv.expires_at > CURRENT_TIMESTAMP)";

        if ($issueId) {
            $sql .= ' AND inv.issue_id = :issue_id';
            $params['issue_id'] = $issueId;
        }

        $sql .= ' ORDER BY inv.created_at DESC';

        $stmt = $this->db->prepare($sql);
        $stmt->execute($params);
        return $stmt->fetchAll(PDO::FETCH_ASSOC);
    }
}
