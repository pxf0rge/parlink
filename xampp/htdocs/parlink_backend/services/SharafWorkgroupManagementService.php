<?php

declare(strict_types=1);

namespace Parlink\Services;

use InvalidArgumentException;
use PDO;
use RuntimeException;
use Throwable;

final class SharafWorkgroupManagementService
{
    private const GLOBAL_ADMIN_ROLES = ['admin', 'network_secretary', 'coordinator'];
    private const NON_LEAD_ROLES = ['reviewer', 'member', 'observer'];

    public function __construct(private readonly PDO $db)
    {
    }

    public function getWorkgroupDetail(int $workgroupId, ?array $currentUser = null): array
    {
        $stmt = $this->db->prepare(
            'SELECT w.id, w.issue_id, w.name_fa, w.lead_name, w.lead_user_id, w.target_role, w.status,
                    w.created_at, w.updated_at,
                    i.title_fa AS issue_title, i.commission_name,
                    (SELECT COUNT(*) FROM sharaf_workgroup_members m WHERE m.workgroup_id = w.id AND m.status = "active") AS active_members_count
             FROM sharaf_workgroups w
             JOIN sharaf_issues i ON i.id = w.issue_id
             WHERE w.id = :id LIMIT 1'
        );
        $stmt->execute(['id' => $workgroupId]);
        $wg = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!$wg) {
            throw new RuntimeException('کارگروه مورد نظر یافت نشد.', 404);
        }

        $wg['id'] = (int) $wg['id'];
        $wg['lead_user_id'] = $wg['lead_user_id'] !== null ? (int) $wg['lead_user_id'] : null;
        $wg['active_members_count'] = (int) ($wg['active_members_count'] ?? 0);

        $userId = isset($currentUser['id']) ? (int) $currentUser['id'] : 0;
        if ($userId > 0) {
            $mStmt = $this->db->prepare(
                'SELECT role, status FROM sharaf_workgroup_members WHERE workgroup_id = :w AND user_id = :u ORDER BY id DESC LIMIT 1'
            );
            $mStmt->execute(['w' => $workgroupId, 'u' => $userId]);
            $mRow = $mStmt->fetch(PDO::FETCH_ASSOC);
            $wg['my_membership_status'] = $mRow['status'] ?? 'none';
            $wg['my_workgroup_role'] = $mRow['role'] ?? null;
        } else {
            $wg['my_membership_status'] = 'none';
            $wg['my_workgroup_role'] = null;
        }

        return $wg;
    }

    public function getWorkgroupStats(array $currentUser, int $workgroupId): array
    {
        $this->assertAuthenticatedActor($currentUser);

        $wg = $this->fetchWorkgroup($workgroupId);
        if (!$wg) {
            throw new RuntimeException('کارگروه مورد نظر یافت نشد.', 404);
        }
        $this->assertCanManage($wg, $currentUser);

        $memStmt = $this->db->prepare(
            'SELECT SUM(CASE WHEN status IN ("active", "suspended") THEN 1 ELSE 0 END) AS member_count,
                    SUM(CASE WHEN status = "active" THEN 1 ELSE 0 END) AS active_count
             FROM sharaf_workgroup_members
             WHERE workgroup_id = :w'
        );
        $memStmt->execute(['w' => $workgroupId]);
        $mem = $memStmt->fetch(PDO::FETCH_ASSOC) ?: [];

        $appStmt = $this->db->prepare(
            'SELECT COUNT(*) FROM sharaf_workgroup_applications WHERE workgroup_id = :w AND status = "pending"'
        );
        $appStmt->execute(['w' => $workgroupId]);
        $pendingApplications = (int) $appStmt->fetchColumn();

        $invStmt = $this->db->prepare(
            'SELECT COUNT(*) FROM sharaf_workgroup_invitations WHERE workgroup_id = :w AND status = "pending"'
        );
        $invStmt->execute(['w' => $workgroupId]);
        $pendingInvitations = (int) $invStmt->fetchColumn();

        return [
            'workgroup_id' => $workgroupId,
            'memberCount' => (int) ($mem['member_count'] ?? 0),
            'activeCount' => (int) ($mem['active_count'] ?? 0),
            'pendingApplications' => $pendingApplications,
            'pendingInvitations' => $pendingInvitations,
        ];
    }

    public function updateWorkgroup(array $currentUser, int $workgroupId, array $body): array
    {
        $actorId = $this->assertAuthenticatedActor($currentUser);

        $this->db->beginTransaction();
        try {
            $wg = $this->lockWorkgroup($workgroupId);
            $this->assertCanManage($wg, $currentUser);

            $updates = [];
            $params = ['id' => $workgroupId];
            $changedFields = [];

            if (array_key_exists('name_fa', $body)) {
                if (!is_string($body['name_fa'])) {
                    throw new InvalidArgumentException('فرمت نام کارگروه نامعتبر است.');
                }
                $nameFa = trim($body['name_fa']);
                if ($nameFa === '' || mb_strlen($nameFa, 'UTF-8') > 200) {
                    throw new InvalidArgumentException('نام کارگروه باید بین ۱ تا ۲۰۰ کاراکتر باشد.');
                }
                $updates[] = 'name_fa = :name_fa';
                $params['name_fa'] = $nameFa;
                $changedFields[] = 'name_fa';
            }

            if (array_key_exists('target_role', $body)) {
                if ($body['target_role'] !== null && !is_string($body['target_role'])) {
                    throw new InvalidArgumentException('فرمت نقش هدف نامعتبر است.');
                }
                $targetRole = $body['target_role'] !== null ? trim($body['target_role']) : '';
                if (mb_strlen($targetRole, 'UTF-8') > 32) {
                    throw new InvalidArgumentException('نقش هدف نمی‌تواند بیشتر از ۳۲ کاراکتر باشد.');
                }
                $updates[] = 'target_role = :target_role';
                $params['target_role'] = $targetRole !== '' ? $targetRole : null;
                $changedFields[] = 'target_role';
            }

            if (empty($updates)) {
                throw new InvalidArgumentException('حداقل یک فیلد مجاز برای ویرایش الزامی است.');
            }

            $sql = 'UPDATE sharaf_workgroups SET ' . implode(', ', $updates) . ', updated_at = CURRENT_TIMESTAMP WHERE id = :id';
            $this->db->prepare($sql)->execute($params);

            $this->logActivity($workgroupId, $actorId, 'workgroup_updated', null, $this->withAdminMeta($currentUser, [
                'fields' => $changedFields,
            ]));

            $this->db->commit();
            return $this->getWorkgroupDetail($workgroupId, $currentUser);
        } catch (Throwable $e) {
            if ($this->db->inTransaction()) {
                $this->db->rollBack();
            }
            throw $e;
        }
    }

    public function archiveWorkgroup(array $currentUser, int $workgroupId): array
    {
        $actorId = (int) ($currentUser['id'] ?? 0);
        $this->db->beginTransaction();
        try {
            $wg = $this->lockWorkgroup($workgroupId);
            $this->assertCanManage($wg, $currentUser);

            if ((string) $wg['status'] === 'archived') {
                $this->db->rollBack();
                throw new RuntimeException('این کارگروه پیش‌تر بایگانی شده است.', 409);
            }

            $this->db->prepare(
                'UPDATE sharaf_workgroups SET status = "archived", updated_at = CURRENT_TIMESTAMP WHERE id = :id'
            )->execute(['id' => $workgroupId]);

            $this->logActivity($workgroupId, $actorId, 'workgroup_archived', null, $this->withAdminMeta($currentUser, []));
            $this->db->commit();
            return $this->getWorkgroupDetail($workgroupId, $currentUser);
        } catch (Throwable $e) {
            if ($this->db->inTransaction()) {
                $this->db->rollBack();
            }
            throw $e;
        }
    }

    public function reactivateWorkgroup(array $currentUser, int $workgroupId): array
    {
        $actorId = (int) ($currentUser['id'] ?? 0);
        $this->db->beginTransaction();
        try {
            $wg = $this->lockWorkgroup($workgroupId);
            $this->assertCanManage($wg, $currentUser);

            if ((string) $wg['status'] === 'active') {
                $this->db->rollBack();
                throw new RuntimeException('این کارگروه هم‌اکنون فعال است.', 409);
            }

            $issueStmt = $this->db->prepare('SELECT is_active FROM sharaf_issues WHERE id = :id LIMIT 1');
            $issueStmt->execute(['id' => $wg['issue_id']]);
            if ((int) ($issueStmt->fetchColumn() ?? 0) !== 1) {
                $this->db->rollBack();
                throw new RuntimeException('مسئله مرتبط غیرفعال است و کارگروه قابل فعال‌سازی نیست.', 422);
            }

            $this->db->prepare(
                'UPDATE sharaf_workgroups SET status = "active", updated_at = CURRENT_TIMESTAMP WHERE id = :id'
            )->execute(['id' => $workgroupId]);

            $this->logActivity($workgroupId, $actorId, 'workgroup_reactivated', null, $this->withAdminMeta($currentUser, []));
            $this->db->commit();
            return $this->getWorkgroupDetail($workgroupId, $currentUser);
        } catch (Throwable $e) {
            if ($this->db->inTransaction()) {
                $this->db->rollBack();
            }
            throw $e;
        }
    }

    public function listMembers(array $currentUser, int $workgroupId, array $query = []): array
    {
        $wg = $this->fetchWorkgroup($workgroupId);
        if (!$wg) {
            throw new RuntimeException('کارگروه مورد نظر یافت نشد.', 404);
        }

        $isManager = $this->canManage($wg, $currentUser);
        if (!$isManager) {
            $this->assertIsActiveMember($workgroupId, (int) ($currentUser['id'] ?? 0));
        }

        $requestedStatus = trim((string) ($query['status'] ?? 'active'));
        if ($requestedStatus === '') {
            $requestedStatus = 'active';
        }
        if ($requestedStatus !== 'active' && !$isManager) {
            throw new RuntimeException('شما مجوز مشاهده اعضای غیرفعال را ندارید.', 403);
        }

        $where = ['m.workgroup_id = :w'];
        $params = ['w' => $workgroupId];
        if ($requestedStatus !== 'all') {
            if (!in_array($requestedStatus, ['active', 'suspended', 'removed', 'left'], true)) {
                throw new InvalidArgumentException('وضعیت عضویت نامعتبر است.');
            }
            $where[] = 'm.status = :st';
            $params['st'] = $requestedStatus;
        }

        $page = max(1, (int) ($query['page'] ?? 1));
        $limit = min(100, max(1, (int) ($query['limit'] ?? 20)));
        $offset = ($page - 1) * $limit;

        $sql = 'SELECT m.id AS membership_id, m.user_id, u.full_name AS display_name,
                       m.role AS workgroup_role, m.status, m.joined_at,
                       u.organization, u.job_title
                FROM sharaf_workgroup_members m
                JOIN sharaf_users u ON u.id = m.user_id
                WHERE ' . implode(' AND ', $where) . "
                ORDER BY FIELD(m.role, 'lead', 'reviewer', 'member', 'observer'), m.joined_at ASC
                LIMIT {$limit} OFFSET {$offset}";
        $stmt = $this->db->prepare($sql);
        $stmt->execute($params);
        $items = $stmt->fetchAll(PDO::FETCH_ASSOC) ?: [];
        foreach ($items as &$item) {
            $item['membership_id'] = (int) $item['membership_id'];
            $item['user_id'] = (int) $item['user_id'];
        }
        unset($item);

        return [
            'items' => $items,
            'page' => $page,
            'limit' => $limit,
        ];
    }

    public function getMemberDetail(array $currentUser, int $workgroupId, int $targetUserId): array
    {
        $wg = $this->fetchWorkgroup($workgroupId);
        if (!$wg) {
            throw new RuntimeException('کارگروه مورد نظر یافت نشد.', 404);
        }

        $isManager = $this->canManage($wg, $currentUser);
        if (!$isManager) {
            $this->assertIsActiveMember($workgroupId, (int) ($currentUser['id'] ?? 0));
        }

        $sql = 'SELECT m.id AS membership_id, m.user_id, u.full_name AS display_name,
                       m.role AS workgroup_role, m.status, m.joined_at,
                       u.organization, u.job_title
                FROM sharaf_workgroup_members m
                JOIN sharaf_users u ON u.id = m.user_id
                WHERE m.workgroup_id = :w AND m.user_id = :u'
            . ($isManager ? '' : ' AND m.status = "active"')
            . ' ORDER BY m.id DESC LIMIT 1';
        $stmt = $this->db->prepare($sql);
        $stmt->execute(['w' => $workgroupId, 'u' => $targetUserId]);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!$row) {
            throw new RuntimeException('عضو مورد نظر در این کارگروه یافت نشد.', 404);
        }
        $row['membership_id'] = (int) $row['membership_id'];
        $row['user_id'] = (int) $row['user_id'];
        return $row;
    }

    public function changeMemberRole(array $currentUser, int $workgroupId, int $targetUserId, string $newRole): array
    {
        $actorId = (int) ($currentUser['id'] ?? 0);
        $newRole = trim($newRole);
        if (!in_array($newRole, self::NON_LEAD_ROLES, true)) {
            throw new InvalidArgumentException('نقش انتخاب‌شده مجاز نیست. نقش‌های مجاز: reviewer, member, observer (برای تغییر سرگروه از انتقال سرگروهی استفاده کنید).');
        }
        if ($actorId > 0 && $targetUserId === $actorId) {
            throw new RuntimeException('امکان تغییر نقش خودتان وجود ندارد.', 403);
        }

        $this->db->beginTransaction();
        try {
            $wg = $this->lockWorkgroup($workgroupId);
            $this->assertCanManage($wg, $currentUser);

            if ((int) ($wg['lead_user_id'] ?? 0) === $targetUserId) {
                $this->db->rollBack();
                throw new RuntimeException('نقش سرگروه کارگروه فقط از طریق انتقال سرگروهی قابل تغییر است.', 409);
            }

            $memStmt = $this->db->prepare(
                'SELECT * FROM sharaf_workgroup_members WHERE workgroup_id = :w AND user_id = :u AND status = "active" FOR UPDATE'
            );
            $memStmt->execute(['w' => $workgroupId, 'u' => $targetUserId]);
            $mem = $memStmt->fetch(PDO::FETCH_ASSOC);
            if (!$mem) {
                $this->db->rollBack();
                throw new RuntimeException('عضو فعال در این کارگروه یافت نشد.', 404);
            }

            $oldRole = (string) $mem['role'];
            if ($oldRole === 'lead') {
                $this->db->rollBack();
                throw new RuntimeException('نقش سرگروه کارگروه فقط از طریق انتقال سرگروهی قابل تغییر است.', 409);
            }

            $this->db->prepare(
                'UPDATE sharaf_workgroup_members SET role = :r, updated_at = CURRENT_TIMESTAMP WHERE id = :id'
            )->execute(['r' => $newRole, 'id' => (int) $mem['id']]);

            $this->logActivity($workgroupId, $actorId, 'member_role_changed', $targetUserId, $this->withAdminMeta($currentUser, [
                'old_role' => $oldRole,
                'new_role' => $newRole,
            ]));

            $this->db->commit();
            return $this->getMemberDetail($currentUser, $workgroupId, $targetUserId);
        } catch (Throwable $e) {
            if ($this->db->inTransaction()) {
                $this->db->rollBack();
            }
            throw $e;
        }
    }

    public function suspendMember(array $currentUser, int $workgroupId, int $targetUserId, ?string $reason = null): array
    {
        $actorId = (int) ($currentUser['id'] ?? 0);
        if ($actorId > 0 && $targetUserId === $actorId) {
            throw new RuntimeException('امکان تعلیق خودتان وجود ندارد.', 403);
        }
        if ($reason !== null && mb_strlen(trim($reason), 'UTF-8') > 500) {
            throw new InvalidArgumentException('دلیل تعلیق نمی‌تواند بیشتر از ۵۰۰ کاراکتر باشد.');
        }

        $this->db->beginTransaction();
        try {
            $wg = $this->lockWorkgroup($workgroupId);
            $this->assertCanManage($wg, $currentUser);

            if ((int) ($wg['lead_user_id'] ?? 0) === $targetUserId) {
                $this->db->rollBack();
                throw new RuntimeException('سرگروه کارگروه پیش از انتقال سرگروهی قابل تعلیق نیست.', 409);
            }

            $memStmt = $this->db->prepare(
                'SELECT * FROM sharaf_workgroup_members WHERE workgroup_id = :w AND user_id = :u ORDER BY id DESC LIMIT 1 FOR UPDATE'
            );
            $memStmt->execute(['w' => $workgroupId, 'u' => $targetUserId]);
            $mem = $memStmt->fetch(PDO::FETCH_ASSOC);
            if (!$mem) {
                $this->db->rollBack();
                throw new RuntimeException('عضو مورد نظر یافت نشد.', 404);
            }
            if ((string) $mem['status'] !== 'active') {
                $this->db->rollBack();
                throw new RuntimeException('تنها عضویت فعال قابل تعلیق است.', 409);
            }

            $this->db->prepare(
                'UPDATE sharaf_workgroup_members SET status = "suspended", updated_at = CURRENT_TIMESTAMP WHERE id = :id'
            )->execute(['id' => (int) $mem['id']]);

            $this->logActivity($workgroupId, $actorId, 'member_suspended', $targetUserId, $this->withAdminMeta($currentUser, [
                'membership_id' => (int) $mem['id'],
                'has_reason' => $reason !== null && trim($reason) !== '',
            ]));

            $this->db->commit();
            return $this->getMemberDetail($currentUser, $workgroupId, $targetUserId);
        } catch (Throwable $e) {
            if ($this->db->inTransaction()) {
                $this->db->rollBack();
            }
            throw $e;
        }
    }

    public function restoreMember(array $currentUser, int $workgroupId, int $targetUserId): array
    {
        $actorId = (int) ($currentUser['id'] ?? 0);
        if ($actorId > 0 && $targetUserId === $actorId) {
            throw new RuntimeException('امکان رفع تعلیق خودتان وجود ندارد.', 403);
        }

        $this->db->beginTransaction();
        try {
            $wg = $this->lockWorkgroup($workgroupId);
            $this->assertCanManage($wg, $currentUser);

            $memStmt = $this->db->prepare(
                'SELECT * FROM sharaf_workgroup_members WHERE workgroup_id = :w AND user_id = :u ORDER BY id DESC LIMIT 1 FOR UPDATE'
            );
            $memStmt->execute(['w' => $workgroupId, 'u' => $targetUserId]);
            $mem = $memStmt->fetch(PDO::FETCH_ASSOC);
            if (!$mem) {
                $this->db->rollBack();
                throw new RuntimeException('عضو مورد نظر یافت نشد.', 404);
            }
            if ((string) $mem['status'] !== 'suspended') {
                $this->db->rollBack();
                throw new RuntimeException('این عضو در وضعیت تعلیق قرار ندارد.', 409);
            }

            $this->db->prepare(
                'UPDATE sharaf_workgroup_members SET status = "active", updated_at = CURRENT_TIMESTAMP WHERE id = :id'
            )->execute(['id' => (int) $mem['id']]);

            $this->logActivity($workgroupId, $actorId, 'member_restored', $targetUserId, $this->withAdminMeta($currentUser, [
                'membership_id' => (int) $mem['id'],
            ]));

            $this->db->commit();
            return $this->getMemberDetail($currentUser, $workgroupId, $targetUserId);
        } catch (Throwable $e) {
            if ($this->db->inTransaction()) {
                $this->db->rollBack();
            }
            throw $e;
        }
    }

    public function removeMember(array $currentUser, int $workgroupId, int $targetUserId, ?string $reason = null): array
    {
        $actorId = (int) ($currentUser['id'] ?? 0);
        $this->db->beginTransaction();
        try {
            $wg = $this->lockWorkgroup($workgroupId);
            $this->assertCanManage($wg, $currentUser);

            if ((int) ($wg['lead_user_id'] ?? 0) === $targetUserId) {
                $this->db->rollBack();
                throw new RuntimeException('پیش از حذف سرگروه کارگروه، باید سرگروهی را منتقل کنید.', 409);
            }

            $memStmt = $this->db->prepare(
                'SELECT * FROM sharaf_workgroup_members
                 WHERE workgroup_id = :w AND user_id = :u AND status IN ("active", "suspended")
                 ORDER BY id DESC LIMIT 1 FOR UPDATE'
            );
            $memStmt->execute(['w' => $workgroupId, 'u' => $targetUserId]);
            $mem = $memStmt->fetch(PDO::FETCH_ASSOC);
            if (!$mem) {
                $this->db->rollBack();
                throw new RuntimeException('عضو فعال یا معلق در این کارگروه یافت نشد.', 404);
            }
            if ((string) $mem['role'] === 'lead' && (string) $mem['status'] === 'active') {
                $this->db->rollBack();
                throw new RuntimeException('امکان حذف آخرین سرگروه فعال وجود ندارد.', 409);
            }

            $this->db->prepare(
                'UPDATE sharaf_workgroup_members SET status = "removed", updated_at = CURRENT_TIMESTAMP WHERE id = :id'
            )->execute(['id' => (int) $mem['id']]);

            $this->logActivity($workgroupId, $actorId, 'member_removed', $targetUserId, $this->withAdminMeta($currentUser, [
                'membership_id' => (int) $mem['id'],
                'has_reason' => $reason !== null && trim($reason) !== '',
            ]));

            $this->db->commit();
            return ['user_id' => $targetUserId, 'workgroup_id' => $workgroupId, 'status' => 'removed'];
        } catch (Throwable $e) {
            if ($this->db->inTransaction()) {
                $this->db->rollBack();
            }
            throw $e;
        }
    }

    public function leaveWorkgroup(array $currentUser, int $workgroupId): array
    {
        $userId = (int) ($currentUser['id'] ?? 0);
        if ($userId <= 0) {
            throw new RuntimeException('کاربر احراز هویت نشده است.', 401);
        }

        $this->db->beginTransaction();
        try {
            $wg = $this->lockWorkgroup($workgroupId);
            if ((int) ($wg['lead_user_id'] ?? 0) === $userId) {
                $this->db->rollBack();
                throw new RuntimeException('سرگروه کارگروه پیش از انتقال سرگروهی نمی‌تواند کارگروه را ترک کند.', 409);
            }

            $memStmt = $this->db->prepare(
                'SELECT * FROM sharaf_workgroup_members
                 WHERE workgroup_id = :w AND user_id = :u AND status = "active"
                 LIMIT 1 FOR UPDATE'
            );
            $memStmt->execute(['w' => $workgroupId, 'u' => $userId]);
            $mem = $memStmt->fetch(PDO::FETCH_ASSOC);
            if (!$mem) {
                $this->db->rollBack();
                throw new RuntimeException('شما عضو فعال این کارگروه نیستید.', 404);
            }

            $this->db->prepare(
                'UPDATE sharaf_workgroup_members SET status = "left", updated_at = CURRENT_TIMESTAMP WHERE id = :id'
            )->execute(['id' => (int) $mem['id']]);

            $this->logActivity($workgroupId, $userId, 'member_left', $userId, [
                'membership_id' => (int) $mem['id'],
            ]);

            $this->db->commit();
            return ['user_id' => $userId, 'workgroup_id' => $workgroupId, 'status' => 'left'];
        } catch (Throwable $e) {
            if ($this->db->inTransaction()) {
                $this->db->rollBack();
            }
            throw $e;
        }
    }

    public function transferLeadership(array $currentUser, int $workgroupId, int $targetUserId): array
    {
        $actorId = (int) ($currentUser['id'] ?? 0);
        if ($targetUserId <= 0) {
            throw new InvalidArgumentException('شناسه عضو جدید برای انتقال سرگروهی الزامی است.');
        }

        $this->db->beginTransaction();
        try {
            $wg = $this->lockWorkgroup($workgroupId);
            $this->assertCanManage($wg, $currentUser);

            $oldLeadId = $wg['lead_user_id'] !== null ? (int) $wg['lead_user_id'] : null;
            if ($oldLeadId !== null && $oldLeadId === $targetUserId) {
                $this->db->rollBack();
                throw new RuntimeException('این کاربر هم‌اکنون سرگروه فعلی کارگروه است.', 409);
            }

            $targetMemStmt = $this->db->prepare(
                'SELECT m.*, u.full_name
                 FROM sharaf_workgroup_members m
                 JOIN sharaf_users u ON u.id = m.user_id
                 WHERE m.workgroup_id = :w AND m.user_id = :u AND m.status = "active"
                 LIMIT 1 FOR UPDATE'
            );
            $targetMemStmt->execute(['w' => $workgroupId, 'u' => $targetUserId]);
            $targetMem = $targetMemStmt->fetch(PDO::FETCH_ASSOC);
            if (!$targetMem) {
                $this->db->rollBack();
                throw new RuntimeException('کاربر مقصد باید عضو فعال همین کارگروه باشد.', 422);
            }

            // Demote any existing active lead membership row first to satisfy single-active-lead unique constraint
            $this->db->prepare(
                'UPDATE sharaf_workgroup_members
                 SET role = "member", updated_at = CURRENT_TIMESTAMP
                 WHERE workgroup_id = :w AND status = "active" AND role = "lead"'
            )->execute(['w' => $workgroupId]);

            // Promote target member to lead
            $this->db->prepare(
                'UPDATE sharaf_workgroup_members
                 SET role = "lead", updated_at = CURRENT_TIMESTAMP
                 WHERE id = :id'
            )->execute(['id' => (int) $targetMem['id']]);

            // Update workgroup owner FK and display lead_name consistently
            $this->db->prepare(
                'UPDATE sharaf_workgroups
                 SET lead_user_id = :lu, lead_name = :ln, updated_at = CURRENT_TIMESTAMP
                 WHERE id = :id'
            )->execute([
                'lu' => $targetUserId,
                'ln' => (string) $targetMem['full_name'],
                'id' => $workgroupId,
            ]);

            $this->logActivity($workgroupId, $actorId, 'leadership_transferred', $targetUserId, $this->withAdminMeta($currentUser, [
                'from_user_id' => $oldLeadId,
                'to_user_id' => $targetUserId,
            ]));

            $this->db->commit();
            return $this->getWorkgroupDetail($workgroupId, $currentUser);
        } catch (Throwable $e) {
            if ($this->db->inTransaction()) {
                $this->db->rollBack();
            }
            throw $e;
        }
    }

    private function canManage(array $wg, array $currentUser): bool
    {
        $roleId = (string) ($currentUser['role_id'] ?? '');
        if (in_array($roleId, self::GLOBAL_ADMIN_ROLES, true)) {
            return true;
        }
        $userId = (int) ($currentUser['id'] ?? 0);
        $leadUserId = isset($wg['lead_user_id']) && $wg['lead_user_id'] !== null ? (int) $wg['lead_user_id'] : 0;
        return $userId > 0 && $leadUserId > 0 && $userId === $leadUserId;
    }

    private function assertCanManage(array $wg, array $currentUser): void
    {
        if (!$this->canManage($wg, $currentUser)) {
            throw new RuntimeException('شما مجوز مدیریت این کارگروه را ندارید.', 403);
        }
    }

    private function assertIsActiveMember(int $workgroupId, int $userId): void
    {
        if ($userId <= 0) {
            throw new RuntimeException('دسترسی غیرمجاز.', 403);
        }
        $stmt = $this->db->prepare(
            'SELECT 1 FROM sharaf_workgroup_members WHERE workgroup_id = :w AND user_id = :u AND status = "active" LIMIT 1'
        );
        $stmt->execute(['w' => $workgroupId, 'u' => $userId]);
        if ($stmt->fetchColumn() === false) {
            throw new RuntimeException('تنها اعضای فعال کارگروه مجاز به مشاهده این بخش هستند.', 403);
        }
    }

    private function lockWorkgroup(int $workgroupId): array
    {
        $stmt = $this->db->prepare('SELECT * FROM sharaf_workgroups WHERE id = :id FOR UPDATE');
        $stmt->execute(['id' => $workgroupId]);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!$row) {
            throw new RuntimeException('کارگروه مورد نظر یافت نشد.', 404);
        }
        return $row;
    }

    private function fetchWorkgroup(int $workgroupId): ?array
    {
        $stmt = $this->db->prepare('SELECT * FROM sharaf_workgroups WHERE id = :id LIMIT 1');
        $stmt->execute(['id' => $workgroupId]);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);
        return $row ?: null;
    }

    public function listActivity(array $currentUser, int $workgroupId, array $query = []): array
    {
        $this->assertAuthenticatedActor($currentUser);

        $wg = $this->fetchWorkgroup($workgroupId);
        if (!$wg) {
            throw new RuntimeException('کارگروه مورد نظر یافت نشد.', 404);
        }

        $isManager = $this->canManage($wg, $currentUser);
        if (!$isManager) {
            $this->assertIsActiveMember($workgroupId, (int) ($currentUser['id'] ?? 0));
        }

        $eventType = trim((string) ($query['event_type'] ?? ''));
        if ($eventType !== '' && !preg_match('/^[a-z0-9_]{1,64}$/', $eventType)) {
            throw new InvalidArgumentException('نوع رویداد فیلتر نامعتبر است.');
        }

        $page = max(1, (int) ($query['page'] ?? 1));
        $limit = min(100, max(1, (int) ($query['limit'] ?? 20)));
        $offset = ($page - 1) * $limit;

        $where = ['l.workgroup_id = :w'];
        $params = ['w' => $workgroupId];
        if ($eventType !== '') {
            $where[] = 'l.event_type = :et';
            $params['et'] = $eventType;
        }
        $whereSql = implode(' AND ', $where);

        $countStmt = $this->db->prepare("SELECT COUNT(*) FROM sharaf_workgroup_activity_log l WHERE {$whereSql}");
        $countStmt->execute($params);
        $total = (int) $countStmt->fetchColumn();

        $sql = "SELECT l.id, l.workgroup_id, l.actor_user_id, l.event_type, l.target_user_id,
                       l.metadata_json, l.created_at,
                       au.full_name AS actor_name,
                       tu.full_name AS target_name
                FROM sharaf_workgroup_activity_log l
                LEFT JOIN sharaf_users au ON au.id = l.actor_user_id
                LEFT JOIN sharaf_users tu ON tu.id = l.target_user_id
                WHERE {$whereSql}
                ORDER BY l.created_at DESC, l.id DESC
                LIMIT {$limit} OFFSET {$offset}";
        $stmt = $this->db->prepare($sql);
        $stmt->execute($params);
        $rows = $stmt->fetchAll(PDO::FETCH_ASSOC) ?: [];

        $items = [];
        foreach ($rows as $row) {
            $meta = [];
            if (!empty($row['metadata_json'])) {
                $decoded = json_decode((string) $row['metadata_json'], true);
                if (is_array($decoded)) {
                    $meta = $decoded;
                }
            }

            $actorName = $row['actor_name'] ?? null;
            if ($actorName === null && isset($meta['admin_user_id'])) {
                $actorName = 'مدیر سیستم';
            }

            $items[] = [
                'id' => (int) $row['id'],
                'workgroup_id' => (int) $row['workgroup_id'],
                'actor_user_id' => $row['actor_user_id'] !== null ? (int) $row['actor_user_id'] : null,
                'actor_name' => $actorName,
                'event_type' => (string) $row['event_type'],
                'target_user_id' => $row['target_user_id'] !== null ? (int) $row['target_user_id'] : null,
                'target_name' => $row['target_name'] ?? null,
                'metadata' => $meta,
                'created_at' => (string) $row['created_at'],
            ];
        }

        return [
            'items' => $items,
            'page' => $page,
            'limit' => $limit,
            'total' => $total,
        ];
    }

    private function assertAuthenticatedActor(array $currentUser): int
    {
        $actorId = (int) ($currentUser['id'] ?? 0);
        if ($actorId > 0) {
            return $actorId;
        }
        if (
            !empty($currentUser['is_admin_panel_actor'])
            && (int) ($currentUser['main_user_id'] ?? 0) > 0
            && (string) ($currentUser['role_id'] ?? '') === 'admin'
        ) {
            return 0;
        }
        throw new RuntimeException('کاربر احراز هویت نشده است.', 401);
    }

    private function withAdminMeta(array $currentUser, array $metadata): array
    {
        if ((int) ($currentUser['id'] ?? 0) <= 0 && !empty($currentUser['main_user_id'])) {
            $metadata['admin_user_id'] = (int) $currentUser['main_user_id'];
        }
        return $metadata;
    }

    private function logActivity(int $workgroupId, int $actorUserId, string $eventType, ?int $targetUserId, array $metadata): void
    {
        $stmt = $this->db->prepare(
            'INSERT INTO sharaf_workgroup_activity_log (workgroup_id, actor_user_id, event_type, target_user_id, metadata_json)
             VALUES (:w, :a, :e, :t, :m)'
        );
        $stmt->execute([
            'w' => $workgroupId,
            'a' => $actorUserId > 0 ? $actorUserId : null,
            'e' => $eventType,
            't' => $targetUserId !== null && $targetUserId > 0 ? $targetUserId : null,
            'm' => json_encode($metadata, JSON_UNESCAPED_UNICODE),
        ]);
    }
}
