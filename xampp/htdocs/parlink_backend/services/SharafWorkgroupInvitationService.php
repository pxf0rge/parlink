<?php

declare(strict_types=1);

namespace Parlink\Services;

use InvalidArgumentException;
use PDO;
use PDOException;
use RuntimeException;
use Throwable;

final class SharafWorkgroupInvitationService
{
    private const GLOBAL_ADMIN_ROLES = ['admin', 'network_secretary', 'coordinator'];
    private const ALLOWED_TARGET_ROLES = ['member', 'reviewer', 'observer'];

    public function __construct(private readonly PDO $db)
    {
    }

    public function createInvitation(array $currentUser, int $workgroupId, array $body): array
    {
        $inviterId = (int) ($currentUser['id'] ?? 0);
        if ($inviterId <= 0) {
            if (!empty($currentUser['is_admin_panel_actor'])) {
                throw new RuntimeException('برای ارسال دعوت‌نامه کارگروه، حساب مدیر باید دارای نمایه فعال در شرف باشد.', 422);
            }
            throw new RuntimeException('کاربر احراز هویت نشده است.', 401);
        }

        $targetUserId = (int) ($body['target_user_id'] ?? 0);
        if ($targetUserId <= 0) {
            throw new InvalidArgumentException('شناسه کاربر دعوت‌شده الزامی است.');
        }
        if ($targetUserId === $inviterId) {
            throw new InvalidArgumentException('امکان دعوت از خودتان وجود ندارد.');
        }

        $targetRole = trim((string) ($body['target_role'] ?? 'member'));
        if ($targetRole === '') {
            $targetRole = 'member';
        }
        if (!in_array($targetRole, self::ALLOWED_TARGET_ROLES, true)) {
            throw new InvalidArgumentException('نقش پیشنهادی در کارگروه نامعتبر است. نقش‌های مجاز: member, reviewer, observer');
        }

        if (isset($body['message']) && !is_string($body['message'])) {
            throw new InvalidArgumentException('فرمت متن دعوت‌نامه نامعتبر است.');
        }
        $message = trim((string) ($body['message'] ?? ''));
        if (mb_strlen($message, 'UTF-8') > 1000) {
            throw new InvalidArgumentException('متن دعوت‌نامه نمی‌تواند بیشتر از ۱۰۰۰ کاراکتر باشد.');
        }

        $expiresAt = $this->resolveExpiresAt($body);

        $this->db->beginTransaction();
        try {
            $wgStmt = $this->db->prepare(
                'SELECT w.*, i.is_active AS issue_active
                 FROM sharaf_workgroups w
                 JOIN sharaf_issues i ON i.id = w.issue_id
                 WHERE w.id = :id
                 FOR UPDATE'
            );
            $wgStmt->execute(['id' => $workgroupId]);
            $wg = $wgStmt->fetch(PDO::FETCH_ASSOC);
            if (!$wg) {
                $this->db->rollBack();
                throw new RuntimeException('کارگروه مورد نظر یافت نشد.', 404);
            }

            $this->assertCanManageWorkgroupInvitations($wg, $currentUser);

            if ((string) ($wg['status'] ?? '') !== 'active' || (int) ($wg['issue_active'] ?? 0) !== 1) {
                $this->db->rollBack();
                throw new RuntimeException('این کارگروه فعال نیست و امکان ارسال دعوت‌نامه ندارد.', 422);
            }

            $userStmt = $this->db->prepare('SELECT id FROM sharaf_users WHERE id = :id LIMIT 1');
            $userStmt->execute(['id' => $targetUserId]);
            if ($userStmt->fetchColumn() === false) {
                $this->db->rollBack();
                throw new RuntimeException('کاربر هدف یافت نشد.', 404);
            }

            $memStmt = $this->db->prepare(
                'SELECT id, status FROM sharaf_workgroup_members
                 WHERE workgroup_id = :w AND user_id = :u
                 FOR UPDATE'
            );
            $memStmt->execute(['w' => $workgroupId, 'u' => $targetUserId]);
            foreach ($memStmt->fetchAll(PDO::FETCH_ASSOC) ?: [] as $m) {
                if ((string) $m['status'] === 'active') {
                    $this->db->rollBack();
                    throw new RuntimeException('این کاربر هم‌اکنون عضو فعال کارگروه است.', 409);
                }
                if ((string) $m['status'] === 'suspended') {
                    $this->db->rollBack();
                    throw new RuntimeException('عضویت این کاربر در کارگروه تعلیق شده است.', 403);
                }
            }

            $dupStmt = $this->db->prepare(
                'SELECT id FROM sharaf_workgroup_invitations
                 WHERE workgroup_id = :w AND target_user_id = :t AND status = "pending"
                 LIMIT 1
                 FOR UPDATE'
            );
            $dupStmt->execute(['w' => $workgroupId, 't' => $targetUserId]);
            if ($dupStmt->fetchColumn() !== false) {
                $this->db->rollBack();
                throw new RuntimeException('دعوت‌نامه در انتظار پاسخ برای این کاربر قبلاً ارسال شده است.', 409);
            }

            $ins = $this->db->prepare(
                'INSERT INTO sharaf_workgroup_invitations
                 (workgroup_id, inviter_user_id, target_user_id, target_role, message, status, expires_at)
                 VALUES (:w, :inv, :tgt, :role, :msg, "pending", :exp)'
            );
            $ins->execute([
                'w' => $workgroupId,
                'inv' => $inviterId,
                'tgt' => $targetUserId,
                'role' => $targetRole,
                'msg' => $message !== '' ? $message : null,
                'exp' => $expiresAt,
            ]);
            $invId = (int) $this->db->lastInsertId();

            $this->logActivity($workgroupId, $inviterId, 'invitation_created', $targetUserId, [
                'invitation_id' => $invId,
                'target_role' => $targetRole,
                'expires_at' => $expiresAt,
            ]);

            $this->db->commit();
            return $this->fetchInvitationById($invId);
        } catch (PDOException $e) {
            if ($this->db->inTransaction()) {
                $this->db->rollBack();
            }
            if ((string) $e->getCode() === '23000') {
                throw new RuntimeException('دعوت‌نامه در انتظار پاسخ برای این کاربر قبلاً ارسال شده است.', 409, $e);
            }
            throw $e;
        } catch (Throwable $e) {
            if ($this->db->inTransaction()) {
                $this->db->rollBack();
            }
            throw $e;
        }
    }

    public function listWorkgroupInvitations(array $currentUser, int $workgroupId, ?string $status = 'pending'): array
    {
        $wg = $this->fetchWorkgroup($workgroupId);
        if (!$wg) {
            throw new RuntimeException('کارگروه مورد نظر یافت نشد.', 404);
        }
        $this->assertCanManageWorkgroupInvitations($wg, $currentUser);

        $where = ['wi.workgroup_id = :w'];
        $params = ['w' => $workgroupId];
        if ($status !== null && $status !== '' && $status !== 'all') {
            if (!in_array($status, ['pending', 'accepted', 'declined', 'expired', 'revoked'], true)) {
                throw new InvalidArgumentException('وضعیت فیلتر نامعتبر است.');
            }
            $where[] = 'wi.status = :st';
            $params['st'] = $status;
        }

        $sql = 'SELECT wi.*, tu.full_name AS target_name, tu.role_id AS target_global_role,
                       iu.full_name AS inviter_name
                FROM sharaf_workgroup_invitations wi
                JOIN sharaf_users tu ON tu.id = wi.target_user_id
                JOIN sharaf_users iu ON iu.id = wi.inviter_user_id
                WHERE ' . implode(' AND ', $where) . '
                ORDER BY wi.created_at DESC, wi.id DESC';
        $stmt = $this->db->prepare($sql);
        $stmt->execute($params);
        return $stmt->fetchAll(PDO::FETCH_ASSOC) ?: [];
    }

    public function getMyInvitations(int $userId, ?string $status = null): array
    {
        $where = ['wi.target_user_id = :u'];
        $params = ['u' => $userId];
        if ($status !== null && $status !== '' && $status !== 'all') {
            if (!in_array($status, ['pending', 'accepted', 'declined', 'expired', 'revoked'], true)) {
                throw new InvalidArgumentException('وضعیت فیلتر نامعتبر است.');
            }
            $where[] = 'wi.status = :st';
            $params['st'] = $status;
        }

        $sql = 'SELECT wi.*, w.name_fa AS workgroup_name, w.issue_id, i.title_fa AS issue_title,
                       iu.full_name AS inviter_name
                FROM sharaf_workgroup_invitations wi
                JOIN sharaf_workgroups w ON w.id = wi.workgroup_id
                JOIN sharaf_issues i ON i.id = w.issue_id
                JOIN sharaf_users iu ON iu.id = wi.inviter_user_id
                WHERE ' . implode(' AND ', $where) . '
                ORDER BY FIELD(wi.status, "pending", "accepted", "declined", "expired", "revoked"), wi.created_at DESC';
        $stmt = $this->db->prepare($sql);
        $stmt->execute($params);
        return $stmt->fetchAll(PDO::FETCH_ASSOC) ?: [];
    }

    public function getInvitationDetail(array $currentUser, int $invitationId): array
    {
        $inv = $this->fetchInvitationById($invitationId);
        if (!$inv) {
            throw new RuntimeException('دعوت‌نامه مورد نظر یافت نشد.', 404);
        }

        $userId = (int) ($currentUser['id'] ?? 0);
        if ((int) $inv['target_user_id'] === $userId || (int) $inv['inviter_user_id'] === $userId) {
            return $inv;
        }

        $wg = $this->fetchWorkgroup((int) $inv['workgroup_id']);
        if (!$wg) {
            throw new RuntimeException('کارگروه مرتبط یافت نشد.', 404);
        }
        $this->assertCanManageWorkgroupInvitations($wg, $currentUser);
        return $inv;
    }

    public function acceptInvitation(array $currentUser, int $invitationId): array
    {
        $userId = (int) ($currentUser['id'] ?? 0);
        if ($userId <= 0) {
            throw new RuntimeException('کاربر احراز هویت نشده است.', 401);
        }

        $this->db->beginTransaction();
        try {
            $invStmt = $this->db->prepare('SELECT * FROM sharaf_workgroup_invitations WHERE id = :id FOR UPDATE');
            $invStmt->execute(['id' => $invitationId]);
            $inv = $invStmt->fetch(PDO::FETCH_ASSOC);
            if (!$inv) {
                $this->db->rollBack();
                throw new RuntimeException('دعوت‌نامه مورد نظر یافت نشد.', 404);
            }

            if ((int) $inv['target_user_id'] !== $userId) {
                $this->db->rollBack();
                throw new RuntimeException('شما گیرنده مجاز این دعوت‌نامه نیستید.', 403);
            }

            if ((string) $inv['status'] !== 'pending') {
                $this->db->rollBack();
                throw new RuntimeException('این دعوت‌نامه دیگر در وضعیت انتظار نیست.', 409);
            }

            $workgroupId = (int) $inv['workgroup_id'];
            if (strtotime((string) $inv['expires_at']) <= time()) {
                $this->db->prepare(
                    'UPDATE sharaf_workgroup_invitations SET status = "expired", updated_at = CURRENT_TIMESTAMP WHERE id = :id'
                )->execute(['id' => $invitationId]);
                $this->logActivity($workgroupId, $userId, 'invitation_expired', $userId, ['invitation_id' => $invitationId]);
                $this->db->commit();
                throw new RuntimeException('مهلت پذیرش این دعوت‌نامه به پایان رسیده است.', 410);
            }

            $wgStmt = $this->db->prepare(
                'SELECT w.*, i.is_active AS issue_active
                 FROM sharaf_workgroups w
                 JOIN sharaf_issues i ON i.id = w.issue_id
                 WHERE w.id = :id
                 FOR UPDATE'
            );
            $wgStmt->execute(['id' => $workgroupId]);
            $wg = $wgStmt->fetch(PDO::FETCH_ASSOC);
            if (!$wg || (string) ($wg['status'] ?? '') !== 'active' || (int) ($wg['issue_active'] ?? 0) !== 1) {
                $this->db->rollBack();
                throw new RuntimeException('کارگروه مرتبط در حال حاضر فعال نیست.', 422);
            }

            $targetRole = (string) ($inv['target_role'] ?? 'member');
            if (!in_array($targetRole, self::ALLOWED_TARGET_ROLES, true)) {
                $this->db->rollBack();
                throw new RuntimeException('نقش تعریف‌شده در دعوت‌نامه نامعتبر است.', 422);
            }

            $memCheck = $this->db->prepare(
                'SELECT id, status FROM sharaf_workgroup_members
                 WHERE workgroup_id = :w AND user_id = :u
                 FOR UPDATE'
            );
            $memCheck->execute(['w' => $workgroupId, 'u' => $userId]);
            foreach ($memCheck->fetchAll(PDO::FETCH_ASSOC) ?: [] as $m) {
                if ((string) $m['status'] === 'active') {
                    $this->db->rollBack();
                    throw new RuntimeException('شما هم‌اکنون عضو فعال این کارگروه هستید.', 409);
                }
                if ((string) $m['status'] === 'suspended') {
                    $this->db->rollBack();
                    throw new RuntimeException('عضویت شما در این کارگروه تعلیق شده است.', 403);
                }
            }

            $insMem = $this->db->prepare(
                'INSERT INTO sharaf_workgroup_members (workgroup_id, user_id, role, status, joined_at)
                 VALUES (:w, :u, :r, "active", CURRENT_TIMESTAMP)'
            );
            $insMem->execute(['w' => $workgroupId, 'u' => $userId, 'r' => $targetRole]);
            $membershipId = (int) $this->db->lastInsertId();

            $this->db->prepare(
                'UPDATE sharaf_workgroup_invitations
                 SET status = "accepted", responded_at = CURRENT_TIMESTAMP, updated_at = CURRENT_TIMESTAMP
                 WHERE id = :id'
            )->execute(['id' => $invitationId]);

            $this->logActivity($workgroupId, $userId, 'invitation_accepted', $userId, [
                'invitation_id' => $invitationId,
                'membership_id' => $membershipId,
                'role' => $targetRole,
            ]);

            $this->db->commit();
            return [
                'invitation' => $this->fetchInvitationById($invitationId),
                'membership_id' => $membershipId,
                'role' => $targetRole,
            ];
        } catch (PDOException $e) {
            if ($this->db->inTransaction()) {
                $this->db->rollBack();
            }
            if ((string) $e->getCode() === '23000') {
                throw new RuntimeException('شما هم‌اکنون عضو فعال این کارگروه هستید.', 409, $e);
            }
            throw $e;
        } catch (Throwable $e) {
            if ($this->db->inTransaction()) {
                $this->db->rollBack();
            }
            throw $e;
        }
    }

    public function declineInvitation(array $currentUser, int $invitationId): array
    {
        $userId = (int) ($currentUser['id'] ?? 0);
        if ($userId <= 0) {
            throw new RuntimeException('کاربر احراز هویت نشده است.', 401);
        }

        $this->db->beginTransaction();
        try {
            $invStmt = $this->db->prepare('SELECT * FROM sharaf_workgroup_invitations WHERE id = :id FOR UPDATE');
            $invStmt->execute(['id' => $invitationId]);
            $inv = $invStmt->fetch(PDO::FETCH_ASSOC);
            if (!$inv) {
                $this->db->rollBack();
                throw new RuntimeException('دعوت‌نامه مورد نظر یافت نشد.', 404);
            }
            if ((int) $inv['target_user_id'] !== $userId) {
                $this->db->rollBack();
                throw new RuntimeException('شما گیرنده مجاز این دعوت‌نامه نیستید.', 403);
            }
            if ((string) $inv['status'] !== 'pending') {
                $this->db->rollBack();
                throw new RuntimeException('این دعوت‌نامه دیگر در وضعیت انتظار نیست.', 409);
            }

            $workgroupId = (int) $inv['workgroup_id'];
            if (strtotime((string) $inv['expires_at']) <= time()) {
                $this->db->prepare(
                    'UPDATE sharaf_workgroup_invitations SET status = "expired", updated_at = CURRENT_TIMESTAMP WHERE id = :id'
                )->execute(['id' => $invitationId]);
                $this->logActivity($workgroupId, $userId, 'invitation_expired', $userId, ['invitation_id' => $invitationId]);
                $this->db->commit();
                throw new RuntimeException('مهلت پاسخ به این دعوت‌نامه به پایان رسیده است.', 410);
            }

            $this->db->prepare(
                'UPDATE sharaf_workgroup_invitations
                 SET status = "declined", responded_at = CURRENT_TIMESTAMP, updated_at = CURRENT_TIMESTAMP
                 WHERE id = :id'
            )->execute(['id' => $invitationId]);

            $this->logActivity($workgroupId, $userId, 'invitation_declined', $userId, [
                'invitation_id' => $invitationId,
            ]);

            $this->db->commit();
            return $this->fetchInvitationById($invitationId);
        } catch (Throwable $e) {
            if ($this->db->inTransaction()) {
                $this->db->rollBack();
            }
            throw $e;
        }
    }

    public function revokeInvitation(array $currentUser, int $invitationId): array
    {
        $actorId = (int) ($currentUser['id'] ?? 0);
        $isVirtualAdmin = $actorId <= 0
            && !empty($currentUser['is_admin_panel_actor'])
            && (int) ($currentUser['main_user_id'] ?? 0) > 0
            && (string) ($currentUser['role_id'] ?? '') === 'admin';
        if ($actorId <= 0 && !$isVirtualAdmin) {
            throw new RuntimeException('کاربر احراز هویت نشده است.', 401);
        }

        $this->db->beginTransaction();
        try {
            $invStmt = $this->db->prepare('SELECT * FROM sharaf_workgroup_invitations WHERE id = :id FOR UPDATE');
            $invStmt->execute(['id' => $invitationId]);
            $inv = $invStmt->fetch(PDO::FETCH_ASSOC);
            if (!$inv) {
                $this->db->rollBack();
                throw new RuntimeException('دعوت‌نامه مورد نظر یافت نشد.', 404);
            }

            $workgroupId = (int) $inv['workgroup_id'];
            $wg = $this->fetchWorkgroup($workgroupId);
            if (!$wg) {
                $this->db->rollBack();
                throw new RuntimeException('کارگروه مرتبط یافت نشد.', 404);
            }

            $isInviter = (int) $inv['inviter_user_id'] === $actorId;
            if (!$isInviter) {
                $this->assertCanManageWorkgroupInvitations($wg, $currentUser);
            }

            if ((string) $inv['status'] !== 'pending') {
                $this->db->rollBack();
                throw new RuntimeException('تنها دعوت‌نامه‌های در انتظار پاسخ قابل لغو هستند.', 409);
            }

            $this->db->prepare(
                'UPDATE sharaf_workgroup_invitations
                 SET status = "revoked", updated_at = CURRENT_TIMESTAMP
                 WHERE id = :id'
            )->execute(['id' => $invitationId]);

            $meta = ['invitation_id' => $invitationId];
            if ($actorId <= 0 && !empty($currentUser['main_user_id'])) {
                $meta['admin_user_id'] = (int) $currentUser['main_user_id'];
            }
            $this->logActivity($workgroupId, $actorId, 'invitation_revoked', (int) $inv['target_user_id'], $meta);

            $this->db->commit();
            return $this->fetchInvitationById($invitationId);
        } catch (Throwable $e) {
            if ($this->db->inTransaction()) {
                $this->db->rollBack();
            }
            throw $e;
        }
    }

    private function resolveExpiresAt(array $body): string
    {
        if (isset($body['expires_at']) && is_string($body['expires_at']) && trim($body['expires_at']) !== '') {
            $ts = strtotime(trim($body['expires_at']));
            if ($ts === false || $ts <= time()) {
                throw new InvalidArgumentException('تاریخ انقضا باید در آینده و معتبر باشد.');
            }
            return date('Y-m-d H:i:s', $ts);
        }

        $days = isset($body['expires_in_days']) ? (int) $body['expires_in_days'] : 7;
        if ($days < 1 || $days > 90) {
            throw new InvalidArgumentException('بازه اعتبار دعوت‌نامه باید بین ۱ تا ۹۰ روز باشد.');
        }
        return date('Y-m-d H:i:s', time() + ($days * 86400));
    }

    private function assertCanManageWorkgroupInvitations(array $wg, array $currentUser): void
    {
        $roleId = (string) ($currentUser['role_id'] ?? '');
        if (in_array($roleId, self::GLOBAL_ADMIN_ROLES, true)) {
            return;
        }
        $userId = (int) ($currentUser['id'] ?? 0);
        $leadUserId = isset($wg['lead_user_id']) && $wg['lead_user_id'] !== null ? (int) $wg['lead_user_id'] : 0;
        if ($userId > 0 && $leadUserId > 0 && $userId === $leadUserId) {
            return;
        }
        throw new RuntimeException('شما مجوز مدیریت دعوت‌نامه‌های این کارگروه را ندارید.', 403);
    }

    private function fetchWorkgroup(int $workgroupId): ?array
    {
        $stmt = $this->db->prepare('SELECT * FROM sharaf_workgroups WHERE id = :id LIMIT 1');
        $stmt->execute(['id' => $workgroupId]);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);
        return $row ?: null;
    }

    private function fetchInvitationById(int $invitationId): array
    {
        $stmt = $this->db->prepare(
            'SELECT wi.*, w.name_fa AS workgroup_name, w.issue_id,
                    tu.full_name AS target_name, tu.role_id AS target_global_role,
                    iu.full_name AS inviter_name
             FROM sharaf_workgroup_invitations wi
             JOIN sharaf_workgroups w ON w.id = wi.workgroup_id
             JOIN sharaf_users tu ON tu.id = wi.target_user_id
             JOIN sharaf_users iu ON iu.id = wi.inviter_user_id
             WHERE wi.id = :id LIMIT 1'
        );
        $stmt->execute(['id' => $invitationId]);
        return $stmt->fetch(PDO::FETCH_ASSOC) ?: [];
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
