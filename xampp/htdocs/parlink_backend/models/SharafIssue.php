<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

final class SharafIssue
{
    public function __construct(private readonly PDO $db)
    {
    }

    public static function defaultRoleReason(?string $roleId): string
    {
        return match ($roleId) {
            'university_prof', 'academia' => 'پژوهش و شواهد لازم برای تصمیم',
            'young_innovator', 'innovation', 'tech_company' => 'فرصت سنجش راهکار در مقیاس محدود',
            'specialist', 'expert', 'retired_expert' => 'تجربهٔ اجرایی و شناخت موانع',
            'civic_lead', 'ngo', 'civil_activist' => 'مشاهده و شناخت نیازهای محلی',
            'student', 'school', 'school_student' => 'فعالیت کوتاه با خروجی روشن',
            'press_rep', 'media', 'journalist' => 'پرسش دربارهٔ منابع و مسئولیت‌ها',
            'mp_rep', 'mp_office' => 'پیگیری نظارتی و تلفیق قانون‌گذاری',
            default => 'پژوهش و شواهد لازم برای تصمیم',
        };
    }

    public function getAll(
        ?string $priority = null,
        ?string $search = null,
        ?string $category = null,
        ?int $userId = null,
        ?string $roleId = null,
        bool $includeInactive = false
    ): array {
        $userCols = '';
        $params = [];

        if ($userId !== null && $userId > 0) {
            $userCols = ',
                COALESCE((SELECT c.join_status FROM sharaf_collaborations c WHERE c.user_id = :uid1 AND c.issue_id = i.id LIMIT 1), "none") AS user_join_status,
                COALESCE((SELECT c.claimed_task FROM sharaf_collaborations c WHERE c.user_id = :uid2 AND c.issue_id = i.id LIMIT 1), 0) AS claimed_task';
            $params['uid1'] = $userId;
            $params['uid2'] = $userId;
        }

        $sql = 'SELECT i.*,
                    i.title_fa AS title,
                    i.subtitle_fa AS subtitle,
                    COALESCE(NULLIF(i.summary_fa, ""), i.description_fa, i.subtitle_fa) AS resolved_summary,
                    i.description_fa AS description,
                    (SELECT COUNT(*) FROM sharaf_workgroups w WHERE w.issue_id = i.id AND w.status = "active") AS workgroups_count,
                    (SELECT COUNT(*) FROM sharaf_invitations inv WHERE inv.issue_id = i.id AND inv.status = "open") AS invitations_count,
                    (SELECT COUNT(*) FROM sharaf_records r WHERE r.issue_id = i.id) AS records_count,
                    (SELECT COUNT(*) FROM sharaf_collaborations col WHERE col.issue_id = i.id AND col.join_status IN ("pending", "accepted")) AS collaborators_count'
            . $userCols . '
                FROM sharaf_issues i
                WHERE 1=1';

        if (!$includeInactive) {
            $sql .= ' AND i.is_active = 1';
        }

        if ($priority !== null && $priority !== '') {
            $sql .= ' AND i.priority_level = :priority';
            $params['priority'] = $priority;
        }

        if ($category !== null && $category !== '') {
            $sql .= ' AND i.commission_name = :category';
            $params['category'] = $category;
        }

        if ($search !== null && $search !== '') {
            $sql .= ' AND (
                i.title_fa LIKE :q1
                OR i.subtitle_fa LIKE :q2
                OR COALESCE(i.summary_fa, "") LIKE :q3
                OR i.description_fa LIKE :q4
                OR i.commission_name LIKE :q5
                OR CAST(COALESCE(i.skills_json, "[]") AS CHAR) LIKE :q6
            )';
            $searchVal = '%' . $search . '%';
            $params['q1'] = $searchVal;
            $params['q2'] = $searchVal;
            $params['q3'] = $searchVal;
            $params['q4'] = $searchVal;
            $params['q5'] = $searchVal;
            $params['q6'] = $searchVal;
        }

        $sql .= ' ORDER BY COALESCE(i.sort_order, 100) ASC, CASE i.priority_level WHEN "urgent" THEN 1 WHEN "high" THEN 2 ELSE 3 END, i.created_at DESC';

        $stmt = $this->db->prepare($sql);
        $stmt->execute($params);
        $rows = $stmt->fetchAll(PDO::FETCH_ASSOC) ?: [];

        return array_map(fn (array $row): array => $this->formatIssueRow($row, $roleId), $rows);
    }

    public function findById(
        string $id,
        ?string $roleId = null,
        ?int $userId = null,
        bool $includeInactive = false
    ): ?array {
        $userCols = '';
        $params = ['id' => $id];

        if ($userId !== null && $userId > 0) {
            $userCols = ',
                COALESCE((SELECT c.join_status FROM sharaf_collaborations c WHERE c.user_id = :uid1 AND c.issue_id = i.id LIMIT 1), "none") AS user_join_status,
                COALESCE((SELECT c.claimed_task FROM sharaf_collaborations c WHERE c.user_id = :uid2 AND c.issue_id = i.id LIMIT 1), 0) AS claimed_task';
            $params['uid1'] = $userId;
            $params['uid2'] = $userId;
        }

        $activeClause = $includeInactive ? '' : ' AND i.is_active = 1';
        $stmt = $this->db->prepare(
            'SELECT i.*,
                    i.title_fa AS title,
                    i.subtitle_fa AS subtitle,
                    COALESCE(NULLIF(i.summary_fa, ""), i.description_fa, i.subtitle_fa) AS resolved_summary,
                    i.description_fa AS description,
                    (SELECT COUNT(*) FROM sharaf_workgroups w WHERE w.issue_id = i.id AND w.status = "active") AS workgroups_count,
                    (SELECT COUNT(*) FROM sharaf_invitations inv WHERE inv.issue_id = i.id AND inv.status = "open") AS invitations_count,
                    (SELECT COUNT(*) FROM sharaf_records r WHERE r.issue_id = i.id) AS records_count,
                    (SELECT COUNT(*) FROM sharaf_collaborations col WHERE col.issue_id = i.id AND col.join_status IN ("pending", "accepted")) AS collaborators_count'
            . $userCols . '
             FROM sharaf_issues i
             WHERE i.id = :id' . $activeClause . ' LIMIT 1'
        );
        $stmt->execute($params);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);
        return $row ? $this->formatIssueRow($row, $roleId) : null;
    }

    /** @return list<string> */
    public function getCategories(bool $onlyActive = true): array
    {
        $sql = 'SELECT DISTINCT commission_name FROM sharaf_issues'
            . ($onlyActive ? ' WHERE is_active = 1' : '')
            . ' ORDER BY commission_name ASC';
        $rows = $this->db->query($sql)->fetchAll(PDO::FETCH_COLUMN) ?: [];
        return array_values(array_filter(array_map(static fn ($c): string => trim((string) $c), $rows)));
    }

    public function getWorkgroups(string $issueId): array
    {
        $stmt = $this->db->prepare('SELECT * FROM sharaf_workgroups WHERE issue_id = :id AND status = "active" ORDER BY id ASC');
        $stmt->execute(['id' => $issueId]);
        return $stmt->fetchAll(PDO::FETCH_ASSOC) ?: [];
    }

    /** @return array<string,mixed> */
    private function formatIssueRow(array $row, ?string $roleId): array
    {
        $skills = [];
        if (!empty($row['skills_json'])) {
            $decoded = is_string($row['skills_json'])
                ? json_decode($row['skills_json'], true)
                : $row['skills_json'];
            if (is_array($decoded)) {
                $skills = array_values(array_filter(array_map(
                    static fn ($s): string => trim((string) $s),
                    $decoded
                )));
            }
        }

        $roleReasons = [];
        if (!empty($row['role_reasons_json'])) {
            $decoded = is_string($row['role_reasons_json'])
                ? json_decode($row['role_reasons_json'], true)
                : $row['role_reasons_json'];
            if (is_array($decoded)) {
                foreach ($decoded as $k => $v) {
                    if (is_string($k) && trim((string) $v) !== '') {
                        $roleReasons[$k] = trim((string) $v);
                    }
                }
            }
        }

        $resolvedReason = self::defaultRoleReason($roleId);
        if ($roleId !== null && $roleId !== '') {
            $aliases = $this->roleAliases($roleId);
            foreach ($aliases as $alias) {
                if (!empty($roleReasons[$alias])) {
                    $resolvedReason = $roleReasons[$alias];
                    break;
                }
            }
        }

        $summary = trim((string) ($row['summary_fa'] ?? ''));
        if ($summary === '') {
            $summary = trim((string) ($row['resolved_summary'] ?? $row['description_fa'] ?? $row['subtitle_fa'] ?? ''));
        }

        $row['summary_fa'] = $summary;
        $row['summary'] = $summary;
        $row['expected_output_fa'] = (string) ($row['expected_output_fa'] ?? '');
        $row['output'] = $row['expected_output_fa'];
        $row['owner_name_fa'] = (string) ($row['owner_name_fa'] ?? '');
        $row['owner'] = $row['owner_name_fa'];
        $row['visibility_note_fa'] = (string) ($row['visibility_note_fa'] ?? '');
        $row['visibility'] = $row['visibility_note_fa'];
        $row['timeframe_fa'] = (string) ($row['timeframe_fa'] ?? '');
        $row['timeframe'] = $row['timeframe_fa'];
        $row['skills'] = $skills;
        $row['role_reasons'] = $roleReasons;
        $row['role_reason_fa'] = $resolvedReason;
        $row['workgroups_count'] = (int) ($row['workgroups_count'] ?? 0);
        $row['invitations_count'] = (int) ($row['invitations_count'] ?? 0);
        $row['records_count'] = (int) ($row['records_count'] ?? 0);
        $row['collaborators_count'] = (int) ($row['collaborators_count'] ?? 0);
        $row['sort_order'] = (int) ($row['sort_order'] ?? 100);
        $row['is_active'] = ((int) ($row['is_active'] ?? 1)) === 1;
        $row['user_join_status'] = (string) ($row['user_join_status'] ?? 'none');
        $row['claimed_task'] = ((int) ($row['claimed_task'] ?? 0)) === 1;

        unset($row['resolved_summary']);
        return $row;
    }

    /** @return list<string> */
    private function roleAliases(string $roleId): array
    {
        return match ($roleId) {
            'university_prof', 'academia' => [$roleId, 'university_prof', 'academia'],
            'specialist', 'expert' => [$roleId, 'specialist', 'expert'],
            'young_innovator', 'innovation' => [$roleId, 'young_innovator', 'innovation'],
            'civic_lead', 'ngo' => [$roleId, 'civic_lead', 'ngo'],
            'press_rep', 'media' => [$roleId, 'press_rep', 'media'],
            'student', 'school' => [$roleId, 'student', 'school'],
            'mp_rep', 'mp_office' => [$roleId, 'mp_rep', 'mp_office'],
            default => [$roleId],
        };
    }
}
