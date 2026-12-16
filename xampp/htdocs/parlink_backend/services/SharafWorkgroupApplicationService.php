<?php

declare(strict_types=1);

namespace Parlink\Services;

use InvalidArgumentException;
use PDO;
use PDOException;
use RuntimeException;
use Throwable;

final class SharafWorkgroupApplicationService
{
    private const GLOBAL_ADMIN_ROLES = ['admin', 'network_secretary', 'coordinator'];

    public function __construct(private readonly PDO $db)
    {
    }

    public function listWorkgroups(?array $currentUser = null): array
    {
        $userId = isset($currentUser['id']) ? (int) $currentUser['id'] : 0;

        $sql = 'SELECT w.id, w.issue_id, w.name_fa, w.lead_name, w.lead_user_id, w.target_role, w.status, w.created_at,
                       i.title_fa AS issue_title, i.commission_name,
                       (SELECT COUNT(*) FROM sharaf_workgroup_members m WHERE m.workgroup_id = w.id AND m.status = "active") AS active_members_count
                FROM sharaf_workgroups w
                JOIN sharaf_issues i ON i.id = w.issue_id AND i.is_active = 1
                WHERE w.status = "active"
                ORDER BY w.id ASC';
        $rows = $this->db->query($sql)->fetchAll(PDO::FETCH_ASSOC) ?: [];

        if ($userId > 0 && !empty($rows)) {
            $memStmt = $this->db->prepare(
                'SELECT status FROM sharaf_workgroup_members WHERE workgroup_id = :w AND user_id = :u ORDER BY id DESC LIMIT 1'
            );
            $appStmt = $this->db->prepare(
                'SELECT status FROM sharaf_workgroup_applications WHERE workgroup_id = :w AND user_id = :u ORDER BY id DESC LIMIT 1'
            );
            foreach ($rows as &$row) {
                $row['id'] = (int) $row['id'];
                $row['lead_user_id'] = $row['lead_user_id'] !== null ? (int) $row['lead_user_id'] : null;
                $row['active_members_count'] = (int) ($row['active_members_count'] ?? 0);
                $memStmt->execute(['w' => $row['id'], 'u' => $userId]);
                $row['my_membership_status'] = $memStmt->fetchColumn() ?: 'none';
                $appStmt->execute(['w' => $row['id'], 'u' => $userId]);
                $row['my_application_status'] = $appStmt->fetchColumn() ?: 'none';
            }
            unset($row);
        } else {
            foreach ($rows as &$row) {
                $row['id'] = (int) $row['id'];
                $row['lead_user_id'] = $row['lead_user_id'] !== null ? (int) $row['lead_user_id'] : null;
                $row['active_members_count'] = (int) ($row['active_members_count'] ?? 0);
                $row['my_membership_status'] = 'none';
                $row['my_application_status'] = 'none';
            }
            unset($row);
        }

        return $rows;
    }

    public function submitApplication(array $currentUser, int $workgroupId, array $body): array
    {
        $userId = (int) ($currentUser['id'] ?? 0);
        if ($userId <= 0) {
            throw new RuntimeException('کاربر احراز هویت نشده است.', 401);
        }

        if (array_key_exists('user_id', $body) && (int) $body['user_id'] !== $userId) {
            throw new RuntimeException('امکان ثبت درخواست به جای کاربر دیگر وجود ندارد.', 403);
        }

        if (isset($body['message']) && !is_string($body['message'])) {
            throw new InvalidArgumentException('فرمت متن درخواست نامعتبر است.');
        }

        $message = trim((string) ($body['message'] ?? ''));
        if (mb_strlen($message, 'UTF-8') > 1000) {
            throw new InvalidArgumentException('متن درخواست نمی‌تواند بیشتر از ۱۰۰۰ کاراکتر باشد.');
        }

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
            if ((string) ($wg['status'] ?? '') !== 'active' || (int) ($wg['issue_active'] ?? 0) !== 1) {
                $this->db->rollBack();
                throw new RuntimeException('این کارگروه در حال حاضر امکان پذیرش درخواست جدید ندارد.', 422);
            }

            $memStmt = $this->db->prepare(
                'SELECT id, status FROM sharaf_workgroup_members
                 WHERE workgroup_id = :w AND user_id = :u
                 ORDER BY id DESC
                 FOR UPDATE'
            );
            $memStmt->execute(['w' => $workgroupId, 'u' => $userId]);
            $memRows = $memStmt->fetchAll(PDO::FETCH_ASSOC) ?: [];
            foreach ($memRows as $m) {
                if ((string) $m['status'] === 'active') {
                    $this->db->rollBack();
                    throw new RuntimeException('شما هم‌اکنون عضو فعال این کارگروه هستید.', 409);
                }
                if ((string) $m['status'] === 'suspended') {
                    $this->db->rollBack();
                    throw new RuntimeException('عضویت شما در این کارگروه تعلیق شده است.', 403);
                }
            }

            $dupStmt = $this->db->prepare(
                'SELECT id FROM sharaf_workgroup_applications
                 WHERE workgroup_id = :w AND user_id = :u AND status = "pending"
                 LIMIT 1
                 FOR UPDATE'
            );
            $dupStmt->execute(['w' => $workgroupId, 'u' => $userId]);
            if ($dupStmt->fetchColumn() !== false) {
                $this->db->rollBack();
                throw new RuntimeException('درخواست در انتظار بررسی برای این کارگروه قبلاً ثبت شده است.', 409);
            }

            $insStmt = $this->db->prepare(
                'INSERT INTO sharaf_workgroup_applications (workgroup_id, user_id, message, status)
                 VALUES (:w, :u, :msg, "pending")'
            );
            $insStmt->execute([
                'w' => $workgroupId,
                'u' => $userId,
                'msg' => $message !== '' ? $message : null,
            ]);
            $appId = (int) $this->db->lastInsertId();

            $this->logActivity($workgroupId, $userId, 'application_submitted', $userId, [
                'application_id' => $appId,
            ]);

            $this->db->commit();
            return $this->fetchApplicationById($appId);
        } catch (PDOException $e) {
            if ($this->db->inTransaction()) {
                $this->db->rollBack();
            }
            if ((string) $e->getCode() === '23000') {
                throw new RuntimeException('درخواست در انتظار بررسی برای این کارگروه قبلاً ثبت شده است.', 409, $e);
            }
            throw $e;
        } catch (Throwable $e) {
            if ($this->db->inTransaction()) {
                $this->db->rollBack();
            }
            throw $e;
        }
    }

    public function getMyApplications(int $userId): array
    {
        $stmt = $this->db->prepare(
            'SELECT a.*, w.name_fa AS workgroup_name, w.issue_id, i.title_fa AS issue_title
             FROM sharaf_workgroup_applications a
             JOIN sharaf_workgroups w ON w.id = a.workgroup_id
             JOIN sharaf_issues i ON i.id = w.issue_id
             WHERE a.user_id = :u
             ORDER BY a.created_at DESC, a.id DESC'
        );
        $stmt->execute(['u' => $userId]);
        return $stmt->fetchAll(PDO::FETCH_ASSOC) ?: [];
    }

    public function listWorkgroupApplications(array $currentUser, int $workgroupId, ?string $status = 'pending'): array
    {
        $wg = $this->fetchWorkgroup($workgroupId);
        if (!$wg) {
            throw new RuntimeException('کارگروه مورد نظر یافت نشد.', 404);
        }
        $this->assertCanReview($wg, $currentUser);

        $where = ['a.workgroup_id = :w'];
        $params = ['w' => $workgroupId];
        if ($status !== null && $status !== '' && $status !== 'all') {
            if (!in_array($status, ['pending', 'approved', 'rejected', 'cancelled'], true)) {
                throw new InvalidArgumentException('وضعیت فیلتر نامعتبر است.');
            }
            $where[] = 'a.status = :st';
            $params['st'] = $status;
        }

        $sql = 'SELECT a.*, u.full_name, u.role_id, u.organization, u.job_title, u.focus_area
                FROM sharaf_workgroup_applications a
                JOIN sharaf_users u ON u.id = a.user_id
                WHERE ' . implode(' AND ', $where) . '
                ORDER BY FIELD(a.status, "pending", "approved", "rejected", "cancelled"), a.created_at ASC, a.id ASC';
        $stmt = $this->db->prepare($sql);
        $stmt->execute($params);
        return $stmt->fetchAll(PDO::FETCH_ASSOC) ?: [];
    }

    public function getApplicationDetail(array $currentUser, int $applicationId): array
    {
        $app = $this->fetchApplicationById($applicationId);
        if (!$app) {
            throw new RuntimeException('درخواست عضویت یافت نشد.', 404);
        }
        $wg = $this->fetchWorkgroup((int) $app['workgroup_id']);
        if (!$wg) {
            throw new RuntimeException('کارگروه مرتبط یافت نشد.', 404);
        }

        $userId = (int) ($currentUser['id'] ?? 0);
        if ((int) $app['user_id'] !== $userId) {
            $this->assertCanReview($wg, $currentUser);
        }

        return $app;
    }

    public function cancelApplication(array $currentUser, int $applicationId): array
    {
        $userId = (int) ($currentUser['id'] ?? 0);
        $this->db->beginTransaction();
        try {
            $stmt = $this->db->prepare('SELECT * FROM sharaf_workgroup_applications WHERE id = :id FOR UPDATE');
            $stmt->execute(['id' => $applicationId]);
            $app = $stmt->fetch(PDO::FETCH_ASSOC);

            if (!$app) {
                $this->db->rollBack();
                throw new RuntimeException('درخواست عضویت یافت نشد.', 404);
            }
            if ((int) $app['user_id'] !== $userId) {
                $this->db->rollBack();
                throw new RuntimeException('شما مجاز به لغو این درخواست نیستید.', 403);
            }
            if ((string) $app['status'] !== 'pending') {
                $this->db->rollBack();
                throw new RuntimeException('تنها درخواست‌های در انتظار بررسی قابل لغو هستند.', 409);
            }

            $this->db->prepare(
                'UPDATE sharaf_workgroup_applications SET status = "cancelled", updated_at = CURRENT_TIMESTAMP WHERE id = :id'
            )->execute(['id' => $applicationId]);

            $this->logActivity((int) $app['workgroup_id'], $userId, 'application_cancelled', $userId, [
                'application_id' => $applicationId,
            ]);

            $this->db->commit();
            return $this->fetchApplicationById($applicationId);
        } catch (Throwable $e) {
            if ($this->db->inTransaction()) {
                $this->db->rollBack();
            }
            throw $e;
        }
    }

    public function approveApplication(array $currentUser, int $applicationId): array
    {
        $actorId = (int) ($currentUser['id'] ?? 0);
        $this->db->beginTransaction();
        try {
            $appStmt = $this->db->prepare('SELECT * FROM sharaf_workgroup_applications WHERE id = :id FOR UPDATE');
            $appStmt->execute(['id' => $applicationId]);
            $app = $appStmt->fetch(PDO::FETCH_ASSOC);
            if (!$app) {
                $this->db->rollBack();
                throw new RuntimeException('درخواست عضویت یافت نشد.', 404);
            }

            $workgroupId = (int) $app['workgroup_id'];
            $applicantId = (int) $app['user_id'];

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
                throw new RuntimeException('کارگروه مرتبط یافت نشد.', 404);
            }

            $this->assertCanReview($wg, $currentUser);

            if ((string) $app['status'] !== 'pending') {
                $this->db->rollBack();
                throw new RuntimeException('این درخواست پیش‌تر تعیین تکلیف شده است.', 409);
            }
            if ((string) $wg['status'] !== 'active' || (int) $wg['issue_active'] !== 1) {
                $this->db->rollBack();
                throw new RuntimeException('کارگروه غیرفعال است و امکان تأیید عضویت وجود ندارد.', 422);
            }

            $memCheck = $this->db->prepare(
                'SELECT id, status FROM sharaf_workgroup_members
                 WHERE workgroup_id = :w AND user_id = :u
                 FOR UPDATE'
            );
            $memCheck->execute(['w' => $workgroupId, 'u' => $applicantId]);
            foreach ($memCheck->fetchAll(PDO::FETCH_ASSOC) ?: [] as $m) {
                if ((string) $m['status'] === 'active') {
                    $this->db->rollBack();
                    throw new RuntimeException('متقاضی هم‌اکنون عضو فعال این کارگروه است.', 409);
                }
                if ((string) $m['status'] === 'suspended') {
                    $this->db->rollBack();
                    throw new RuntimeException('عضویت متقاضی در این کارگروه تعلیق شده است.', 403);
                }
            }

            // Insert new active membership row (historical left/removed rows remain intact)
            $insMem = $this->db->prepare(
                'INSERT INTO sharaf_workgroup_members (workgroup_id, user_id, role, status, joined_at)
                 VALUES (:w, :u, "member", "active", CURRENT_TIMESTAMP)'
            );
            $insMem->execute(['w' => $workgroupId, 'u' => $applicantId]);
            $membershipId = (int) $this->db->lastInsertId();

            $this->db->prepare(
                'UPDATE sharaf_workgroup_applications
                 SET status = "approved", reviewed_by = :rb, reviewed_at = CURRENT_TIMESTAMP, updated_at = CURRENT_TIMESTAMP
                 WHERE id = :id'
            )->execute(['rb' => $actorId > 0 ? $actorId : null, 'id' => $applicationId]);

            $meta = [
                'application_id' => $applicationId,
                'membership_id' => $membershipId,
                'role' => 'member',
            ];
            if ($actorId <= 0 && !empty($currentUser['main_user_id'])) {
                $meta['admin_user_id'] = (int) $currentUser['main_user_id'];
            }
            $this->logActivity($workgroupId, $actorId, 'application_approved', $applicantId, $meta);

            $this->db->commit();
            return [
                'application' => $this->fetchApplicationById($applicationId),
                'membership_id' => $membershipId,
                'role' => 'member',
            ];
        } catch (PDOException $e) {
            if ($this->db->inTransaction()) {
                $this->db->rollBack();
            }
            if ((string) $e->getCode() === '23000') {
                throw new RuntimeException('متقاضی هم‌اکنون عضو فعال این کارگروه است.', 409, $e);
            }
            throw $e;
        } catch (Throwable $e) {
            if ($this->db->inTransaction()) {
                $this->db->rollBack();
            }
            throw $e;
        }
    }

    public function rejectApplication(array $currentUser, int $applicationId, ?string $reason = null): array
    {
        if ($reason !== null && mb_strlen(trim($reason), 'UTF-8') > 500) {
            throw new InvalidArgumentException('دلیل رد درخواست نمی‌تواند بیشتر از ۵۰۰ کاراکتر باشد.');
        }
        $cleanReason = $reason !== null && trim($reason) !== '' ? trim($reason) : null;
        $actorId = (int) ($currentUser['id'] ?? 0);

        $this->db->beginTransaction();
        try {
            $appStmt = $this->db->prepare('SELECT * FROM sharaf_workgroup_applications WHERE id = :id FOR UPDATE');
            $appStmt->execute(['id' => $applicationId]);
            $app = $appStmt->fetch(PDO::FETCH_ASSOC);
            if (!$app) {
                $this->db->rollBack();
                throw new RuntimeException('درخواست عضویت یافت نشد.', 404);
            }

            $workgroupId = (int) $app['workgroup_id'];
            $wg = $this->fetchWorkgroup($workgroupId);
            if (!$wg) {
                $this->db->rollBack();
                throw new RuntimeException('کارگروه مرتبط یافت نشد.', 404);
            }

            $this->assertCanReview($wg, $currentUser);

            if ((string) $app['status'] !== 'pending') {
                $this->db->rollBack();
                throw new RuntimeException('این درخواست پیش‌تر تعیین تکلیف شده است.', 409);
            }

            $this->db->prepare(
                'UPDATE sharaf_workgroup_applications
                 SET status = "rejected", reviewed_by = :rb, reviewed_at = CURRENT_TIMESTAMP,
                     rejection_reason = :reason, updated_at = CURRENT_TIMESTAMP
                 WHERE id = :id'
            )->execute([
                'rb' => $actorId > 0 ? $actorId : null,
                'reason' => $cleanReason,
                'id' => $applicationId,
            ]);

            $meta = [
                'application_id' => $applicationId,
                'has_reason' => $cleanReason !== null,
            ];
            if ($actorId <= 0 && !empty($currentUser['main_user_id'])) {
                $meta['admin_user_id'] = (int) $currentUser['main_user_id'];
            }
            $this->logActivity($workgroupId, $actorId, 'application_rejected', (int) $app['user_id'], $meta);

            $this->db->commit();
            return $this->fetchApplicationById($applicationId);
        } catch (Throwable $e) {
            if ($this->db->inTransaction()) {
                $this->db->rollBack();
            }
            throw $e;
        }
    }

    private function assertCanReview(array $wg, array $currentUser): void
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
        throw new RuntimeException('شما مجوز بررسی درخواست‌های این کارگروه را ندارید.', 403);
    }

    private function fetchWorkgroup(int $workgroupId): ?array
    {
        $stmt = $this->db->prepare('SELECT * FROM sharaf_workgroups WHERE id = :id LIMIT 1');
        $stmt->execute(['id' => $workgroupId]);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);
        return $row ?: null;
    }

    private function fetchApplicationById(int $applicationId): array
    {
        $stmt = $this->db->prepare(
            'SELECT a.*, w.name_fa AS workgroup_name, w.issue_id,
                    u.full_name, u.role_id, u.organization, u.job_title
             FROM sharaf_workgroup_applications a
             JOIN sharaf_workgroups w ON w.id = a.workgroup_id
             JOIN sharaf_users u ON u.id = a.user_id
             WHERE a.id = :id LIMIT 1'
        );
        $stmt->execute(['id' => $applicationId]);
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
