<?php

declare(strict_types=1);

namespace Parlink\Services;

use InvalidArgumentException;
use PDO;
use RuntimeException;
use Parlink\Models\SharafCollaboration;
use Parlink\Models\SharafUser;

/**
 * سرویس مدیریت اعضا، نقش‌ها، هماهنگ‌کنندگان، نشان‌ها و امتیاز اثرگذاری پارلینک شرف در پنل ادمین.
 */
final class AdminSharafMembersService
{
    private readonly SharafUser $userModel;
    private readonly SharafCollaboration $collabModel;
    private bool $schemaEnsured = false;

    public function __construct(private readonly PDO $db)
    {
        $this->userModel = new SharafUser($this->db);
        $this->collabModel = new SharafCollaboration($this->db);
    }

    public function ensureMembersSchema(): void
    {
        if ($this->schemaEnsured) {
            return;
        }

        $hasActive = (bool) $this->db->query("SHOW COLUMNS FROM `sharaf_users` LIKE 'is_active'")->fetch();
        if (!$hasActive) {
            $this->db->exec('ALTER TABLE `sharaf_users` ADD COLUMN `is_active` TINYINT(1) NOT NULL DEFAULT 1 AFTER `impact_score`');
        }

        $hasCoord = (bool) $this->db->query("SHOW COLUMNS FROM `sharaf_users` LIKE 'is_coordinator'")->fetch();
        if (!$hasCoord) {
            $this->db->exec('ALTER TABLE `sharaf_users` ADD COLUMN `is_coordinator` TINYINT(1) NOT NULL DEFAULT 0 AFTER `is_active`');
            $this->db->exec("UPDATE `sharaf_users` SET `is_coordinator` = 1 WHERE `role_id` IN ('workgroup_lead', 'network_secretary')");
        }

        $this->schemaEnsured = true;
    }

    /** @return array<string,mixed> */
    public function getOverview(): array
    {
        $this->ensureMembersSchema();

        $totalMembers = (int) $this->db->query('SELECT COUNT(*) FROM sharaf_users')->fetchColumn();
        $activeMembers = (int) $this->db->query('SELECT COUNT(*) FROM sharaf_users WHERE is_active = 1')->fetchColumn();
        $inactiveMembers = (int) $this->db->query('SELECT COUNT(*) FROM sharaf_users WHERE is_active = 0')->fetchColumn();
        $coordinatorsCount = (int) $this->db->query(
            "SELECT COUNT(*) FROM sharaf_users WHERE is_coordinator = 1 OR role_id IN ('workgroup_lead', 'network_secretary', 'mp_office')"
        )->fetchColumn();

        $rolesStmt = $this->db->query(
            'SELECT r.id, r.title_fa, r.sub_title_fa, r.default_kind,
                    COUNT(u.id) AS members_count
             FROM sharaf_roles r
             LEFT JOIN sharaf_users u ON u.role_id = r.id
             GROUP BY r.id, r.title_fa, r.sub_title_fa, r.default_kind
             ORDER BY members_count DESC, r.id ASC'
        );
        $roles = $rolesStmt->fetchAll(PDO::FETCH_ASSOC) ?: [];
        foreach ($roles as &$r) {
            $r['members_count'] = (int) ($r['members_count'] ?? 0);
        }
        unset($r);

        $badgesStmt = $this->db->query('SELECT * FROM sharaf_badges ORDER BY points ASC, id ASC');
        $badges = $badgesStmt->fetchAll(PDO::FETCH_ASSOC) ?: [];
        foreach ($badges as &$b) {
            $b['points'] = (int) ($b['points'] ?? 0);
        }
        unset($b);

        return [
            'totalMembers' => $totalMembers,
            'activeMembers' => $activeMembers,
            'inactiveMembers' => $inactiveMembers,
            'coordinatorsCount' => $coordinatorsCount,
            'roles' => $roles,
            'badges' => $badges,
        ];
    }

    /**
     * @param array<string,mixed> $query
     * @return array<string,mixed>
     */
    public function listMembers(array $query): array
    {
        $this->ensureMembersSchema();

        $search = trim((string) ($query['q'] ?? ''));
        $roleId = trim((string) ($query['role_id'] ?? ''));
        $isActive = $query['is_active'] ?? null;
        $isCoordinator = $query['is_coordinator'] ?? null;
        $page = max(1, (int) ($query['page'] ?? 1));
        $perPage = max(1, min(100, (int) ($query['perPage'] ?? 20)));

        $where = ['1=1'];
        $params = [];

        if ($roleId !== '') {
            $where[] = 'u.role_id = :role_id';
            $params['role_id'] = $roleId;
        }
        if ($isActive !== null && $isActive !== '') {
            $where[] = 'u.is_active = :is_active';
            $params['is_active'] = ((string) $isActive === '1' || $isActive === 'true') ? 1 : 0;
        }
        if ($isCoordinator !== null && $isCoordinator !== '') {
            if ((string) $isCoordinator === '1' || $isCoordinator === 'true') {
                $where[] = "(u.is_coordinator = 1 OR u.role_id IN ('workgroup_lead', 'network_secretary', 'mp_office'))";
            } else {
                $where[] = "(u.is_coordinator = 0 AND u.role_id NOT IN ('workgroup_lead', 'network_secretary', 'mp_office'))";
            }
        }
        if ($search !== '') {
            $where[] = '(u.full_name LIKE :q1 OR u.phone LIKE :q2 OR u.organization LIKE :q3 OR u.job_title LIKE :q4 OR u.focus_area LIKE :q5)';
            $like = '%' . $search . '%';
            $params['q1'] = $like;
            $params['q2'] = $like;
            $params['q3'] = $like;
            $params['q4'] = $like;
            $params['q5'] = $like;
        }

        $sqlWhere = implode(' AND ', $where);
        $sql = "SELECT u.*, main_u.avatar_url, r.title_fa AS role_title,
                       (SELECT COUNT(*) FROM sharaf_records rec WHERE rec.user_id = u.id) AS records_count,
                       (SELECT COUNT(*) FROM sharaf_collaborations col WHERE col.user_id = u.id AND col.join_status = 'accepted') AS collaborations_count,
                       (SELECT COUNT(*) FROM sharaf_user_badges ub WHERE ub.user_id = u.id) AS badges_count
                FROM sharaf_users u
                LEFT JOIN sharaf_roles r ON r.id = u.role_id
                LEFT JOIN users main_u ON (main_u.id = u.user_id OR main_u.phone_number = u.phone)
                WHERE {$sqlWhere}
                ORDER BY u.is_coordinator DESC, u.impact_score DESC, u.id DESC";

        $stmt = $this->db->prepare($sql);
        $stmt->execute($params);
        $all = $stmt->fetchAll(PDO::FETCH_ASSOC) ?: [];

        $total = count($all);
        $totalPages = max(1, (int) ceil($total / $perPage));
        $page = min($page, $totalPages);
        $slice = array_slice($all, ($page - 1) * $perPage, $perPage);

        $items = [];
        foreach ($slice as $row) {
            $items[] = $this->formatMemberRow($row);
        }

        return [
            'items' => $items,
            'page' => $page,
            'perPage' => $perPage,
            'total' => $total,
            'totalPages' => $totalPages,
            'overview' => $this->getOverview(),
        ];
    }

    /** @return array<string,mixed> */
    public function getMemberDetail(int $memberId): array
    {
        $this->ensureMembersSchema();

        $user = $this->userModel->findById($memberId);
        if (!$user) {
            throw new RuntimeException('MEMBER_NOT_FOUND');
        }

        $badges = $this->userModel->getBadges($memberId);
        $overview = $this->getOverview();

        $recStmt = $this->db->prepare(
            'SELECT r.id, r.issue_id, r.kind, r.title, r.status, r.version, r.created_at, r.updated_at,
                    i.title_fa AS issue_title
             FROM sharaf_records r
             LEFT JOIN sharaf_issues i ON i.id = r.issue_id
             WHERE r.user_id = :u
             ORDER BY r.updated_at DESC
             LIMIT 20'
        );
        $recStmt->execute(['u' => $memberId]);
        $records = $recStmt->fetchAll(PDO::FETCH_ASSOC) ?: [];

        $collaborations = $this->collabModel->getUserCollaborations($memberId);

        $worksStmt = $this->db->prepare(
            'SELECT id, title, work_type, audience, created_at FROM sharaf_portfolio_works WHERE user_id = :u ORDER BY created_at DESC LIMIT 5'
        );
        $worksStmt->execute(['u' => $memberId]);
        $works = $worksStmt->fetchAll(PDO::FETCH_ASSOC) ?: [];

        $postsStmt = $this->db->prepare(
            'SELECT id, title, format, audience, status, created_at FROM sharaf_posts WHERE user_id = :u ORDER BY created_at DESC LIMIT 5'
        );
        $postsStmt->execute(['u' => $memberId]);
        $posts = $postsStmt->fetchAll(PDO::FETCH_ASSOC) ?: [];

        return [
            'member' => $this->formatMemberRow($user),
            'badges' => $badges,
            'available_badges' => $overview['badges'],
            'roles' => $overview['roles'],
            'records' => $records,
            'collaborations' => $collaborations,
            'portfolio_works' => $works,
            'posts' => $posts,
        ];
    }

    /**
     * @param array<string,mixed> $data
     * @return array<string,mixed>
     */
    public function updateMember(int $memberId, array $data): array
    {
        $this->ensureMembersSchema();

        $existing = $this->userModel->findById($memberId);
        if (!$existing) {
            throw new RuntimeException('MEMBER_NOT_FOUND');
        }

        $sets = [];
        $params = ['id' => $memberId];

        if (array_key_exists('role_id', $data)) {
            $roleId = trim((string) $data['role_id']);
            if ($roleId === '' || !$this->roleExistsInTable($roleId)) {
                throw new InvalidArgumentException('ROLE_NOT_FOUND');
            }
            $sets[] = '`role_id` = :role_id';
            $params['role_id'] = $roleId;
        }

        foreach (['is_active', 'is_coordinator', 'is_available_for_collaboration'] as $boolCol) {
            if (array_key_exists($boolCol, $data)) {
                $val = $data[$boolCol];
                $boolInt = ($val === true || $val === 1 || $val === '1' || $val === 'true') ? 1 : 0;
                $sets[] = "`{$boolCol}` = :{$boolCol}";
                $params[$boolCol] = $boolInt;
            }
        }

        foreach (['full_name', 'organization', 'job_title', 'focus_area'] as $strCol) {
            if (array_key_exists($strCol, $data)) {
                $sets[] = "`{$strCol}` = :{$strCol}";
                $params[$strCol] = trim((string) $data[$strCol]);
            }
        }

        if (!empty($sets)) {
            $sql = 'UPDATE `sharaf_users` SET ' . implode(', ', $sets) . ' WHERE `id` = :id';
            $this->db->prepare($sql)->execute($params);
        }

        $updated = $this->userModel->findById($memberId);
        return $this->formatMemberRow($updated ?: $existing);
    }

    /**
     * @param array<string,mixed> $data
     * @return array<string,mixed>
     */
    public function toggleMemberActive(int $memberId, array $data): array
    {
        $this->ensureMembersSchema();

        $existing = $this->userModel->findById($memberId);
        if (!$existing) {
            throw new RuntimeException('MEMBER_NOT_FOUND');
        }

        $current = (int) ($existing['is_active'] ?? 1);
        $next = array_key_exists('is_active', $data)
            ? (($data['is_active'] === true || $data['is_active'] === 1 || $data['is_active'] === '1') ? 1 : 0)
            : ($current === 1 ? 0 : 1);

        $this->db->prepare('UPDATE sharaf_users SET is_active = :st WHERE id = :id')
            ->execute(['st' => $next, 'id' => $memberId]);

        $updated = $this->userModel->findById($memberId);
        return $this->formatMemberRow($updated ?: $existing);
    }

    /** @return array<string,mixed> */
    public function awardBadge(int $memberId, string $badgeId): array
    {
        $this->ensureMembersSchema();

        if (!$this->userModel->findById($memberId)) {
            throw new RuntimeException('MEMBER_NOT_FOUND');
        }
        $badgeStmt = $this->db->prepare('SELECT * FROM sharaf_badges WHERE id = :b LIMIT 1');
        $badgeStmt->execute(['b' => $badgeId]);
        $badge = $badgeStmt->fetch(PDO::FETCH_ASSOC);
        if (!$badge) {
            throw new RuntimeException('BADGE_NOT_FOUND');
        }

        $awarded = $this->userModel->awardBadge($memberId, $badgeId);
        $member = $this->userModel->findById($memberId);

        return [
            'awarded' => $awarded,
            'badge' => $badge,
            'member' => $this->formatMemberRow($member ?: []),
            'badges' => $this->userModel->getBadges($memberId),
        ];
    }

    /** @return array<string,mixed> */
    public function revokeBadge(int $memberId, string $badgeId): array
    {
        $this->ensureMembersSchema();

        if (!$this->userModel->findById($memberId)) {
            throw new RuntimeException('MEMBER_NOT_FOUND');
        }
        $badgeStmt = $this->db->prepare('SELECT * FROM sharaf_badges WHERE id = :b LIMIT 1');
        $badgeStmt->execute(['b' => $badgeId]);
        $badge = $badgeStmt->fetch(PDO::FETCH_ASSOC);
        if (!$badge) {
            throw new RuntimeException('BADGE_NOT_FOUND');
        }

        $del = $this->db->prepare('DELETE FROM sharaf_user_badges WHERE user_id = :u AND badge_id = :b');
        $del->execute(['u' => $memberId, 'b' => $badgeId]);
        $removed = $del->rowCount() > 0;

        if ($removed) {
            $pts = max(0, (int) ($badge['points'] ?? 0));
            if ($pts > 0) {
                $this->db->prepare('UPDATE sharaf_users SET impact_score = GREATEST(0, impact_score - :pts) WHERE id = :id')
                    ->execute(['pts' => $pts, 'id' => $memberId]);
            }
        }

        $member = $this->userModel->findById($memberId);
        return [
            'revoked' => $removed,
            'member' => $this->formatMemberRow($member ?: []),
            'badges' => $this->userModel->getBadges($memberId),
        ];
    }

    /** @return array<string,mixed> */
    public function adjustPoints(int $memberId, int $delta): array
    {
        $this->ensureMembersSchema();

        if (!$this->userModel->findById($memberId)) {
            throw new RuntimeException('MEMBER_NOT_FOUND');
        }
        if ($delta === 0 || $delta < -10000 || $delta > 10000) {
            throw new InvalidArgumentException('POINTS_VALIDATION');
        }

        $this->db->prepare('UPDATE sharaf_users SET impact_score = GREATEST(0, CAST(impact_score AS SIGNED) + :delta) WHERE id = :id')
            ->execute(['delta' => $delta, 'id' => $memberId]);

        $member = $this->userModel->findById($memberId);
        return [
            'delta' => $delta,
            'impact_score' => (int) ($member['impact_score'] ?? 0),
            'member' => $this->formatMemberRow($member ?: []),
        ];
    }

    private function roleExistsInTable(string $roleId): bool
    {
        $stmt = $this->db->prepare('SELECT 1 FROM sharaf_roles WHERE id = :id LIMIT 1');
        $stmt->execute(['id' => $roleId]);
        return (bool) $stmt->fetchColumn();
    }

    /**
     * @param array<string,mixed> $row
     * @return array<string,mixed>
     */
    private function formatMemberRow(array $row): array
    {
        $row['id'] = (int) ($row['id'] ?? 0);
        $row['impact_score'] = (int) ($row['impact_score'] ?? 0);
        $row['is_active'] = ((int) ($row['is_active'] ?? 1)) === 1;
        $row['is_coordinator'] = ((int) ($row['is_coordinator'] ?? 0)) === 1
            || in_array((string) ($row['role_id'] ?? ''), ['workgroup_lead', 'network_secretary'], true);
        $row['is_available_for_collaboration'] = ((int) ($row['is_available_for_collaboration'] ?? 1)) === 1;
        $row['records_count'] = (int) ($row['records_count'] ?? 0);
        $row['collaborations_count'] = (int) ($row['collaborations_count'] ?? 0);
        $row['badges_count'] = (int) ($row['badges_count'] ?? 0);
        return $row;
    }
}
