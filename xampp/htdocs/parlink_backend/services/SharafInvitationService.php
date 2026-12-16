<?php

declare(strict_types=1);

namespace Parlink\Services;

use PDO;
use RuntimeException;
use Parlink\Models\SharafInvitation;
use Parlink\Models\SharafCollaboration;
use Parlink\Models\SharafUser;

final class SharafInvitationService
{
    private readonly SharafInvitation $invitationModel;
    private readonly SharafCollaboration $collabModel;
    private readonly SharafUser $userModel;

    public function __construct(private readonly PDO $db)
    {
        $this->invitationModel = new SharafInvitation($this->db);
        $this->collabModel = new SharafCollaboration($this->db);
        $this->userModel = new SharafUser($this->db);
    }

    public function getMyInvitations(array $user): array
    {
        $roleId = (string) $user['role_id'];
        $invitations = $this->invitationModel->getForUserRole($roleId);

        foreach ($invitations as &$inv) {
            $collab = $this->collabModel->getStatus((int) $user['id'], $inv['issue_id']);
            $inv['user_join_status'] = $collab['join_status'] ?? 'none';
            $inv['claimed_task'] = (bool) ($collab['claimed_task'] ?? false);
        }

        return $invitations;
    }

    public function getMyCollaborations(array $user): array
    {
        return $this->collabModel->getUserCollaborations((int) $user['id']);
    }

    public function respond(int $userId, int $invitationId, string $action): array
    {
        if (!in_array($action, ['accept', 'decline', 'reopen'], true)) {
            throw new RuntimeException('عملیات نامعتبر است. گزینه‌های مجاز: accept, decline, reopen', 422);
        }

        $this->db->beginTransaction();
        try {
            $userStmt = $this->db->prepare('SELECT id, role_id, impact_score FROM sharaf_users WHERE id = :id FOR UPDATE');
            $userStmt->execute(['id' => $userId]);
            $userRow = $userStmt->fetch(PDO::FETCH_ASSOC);
            if (!$userRow) {
                $this->db->rollBack();
                throw new RuntimeException('حساب کاربری یافت نشد.', 404);
            }

            $invStmt = $this->db->prepare('SELECT * FROM sharaf_invitations WHERE id = :id LIMIT 1');
            $invStmt->execute(['id' => $invitationId]);
            $inv = $invStmt->fetch(PDO::FETCH_ASSOC);
            if (!$inv) {
                $this->db->rollBack();
                throw new RuntimeException('دعوت‌نامه مورد نظر یافت نشد.', 404);
            }

            $issueId = (string) $inv['issue_id'];
            $issueStmt = $this->db->prepare('SELECT id, is_active FROM sharaf_issues WHERE id = :id LIMIT 1');
            $issueStmt->execute(['id' => $issueId]);
            $issueRow = $issueStmt->fetch(PDO::FETCH_ASSOC);
            if (!$issueRow || (int) ($issueRow['is_active'] ?? 0) !== 1) {
                $this->db->rollBack();
                throw new RuntimeException('مسئله مرتبط با این دعوت‌نامه فعال نیست.', 422);
            }

            $wgStmt = $this->db->prepare(
                'SELECT COUNT(*) AS total_cnt, SUM(CASE WHEN status = "active" THEN 1 ELSE 0 END) AS active_cnt
                 FROM sharaf_workgroups WHERE issue_id = :issue_id'
            );
            $wgStmt->execute(['issue_id' => $issueId]);
            $wgStats = $wgStmt->fetch(PDO::FETCH_ASSOC) ?: [];
            if ((int) ($wgStats['total_cnt'] ?? 0) > 0 && (int) ($wgStats['active_cnt'] ?? 0) === 0) {
                $this->db->rollBack();
                throw new RuntimeException('کارگروه فعالی برای این مسئله وجود ندارد.', 422);
            }

            $collabStmt = $this->db->prepare(
                'SELECT * FROM sharaf_collaborations WHERE user_id = :u AND issue_id = :i FOR UPDATE'
            );
            $collabStmt->execute(['u' => $userId, 'i' => $issueId]);
            $existing = $collabStmt->fetch(PDO::FETCH_ASSOC);
            $prevStatus = (string) ($existing['join_status'] ?? 'none');

            if ($action === 'accept' || $action === 'reopen') {
                if ((string) ($inv['status'] ?? '') !== 'open') {
                    $this->db->rollBack();
                    throw new RuntimeException('این دعوت‌نامه بسته شده است.', 409);
                }
                if (!empty($inv['expires_at']) && strtotime((string) $inv['expires_at']) <= time()) {
                    $this->db->rollBack();
                    throw new RuntimeException('مهلت پذیرش این دعوت‌نامه به پایان رسیده است.', 410);
                }
                if (!$this->isRoleCompatible((string) ($userRow['role_id'] ?? ''), (string) ($inv['target_role_id'] ?? ''))) {
                    $this->db->rollBack();
                    throw new RuntimeException('این دعوت‌نامه متناسب با نقش تخصصی شما نیست.', 403);
                }
            }

            if ($action === 'accept') {
                if ($prevStatus === 'accepted') {
                    $this->db->rollBack();
                    throw new RuntimeException('این دعوت‌نامه پیش‌تر توسط شما پذیرفته شده است.', 409);
                }
                if ($prevStatus === 'declined') {
                    $this->db->rollBack();
                    throw new RuntimeException('این دعوت‌نامه قبلاً رد شده است. ابتدا آن را بازگشایی کنید.', 409);
                }
            }

            if ($action === 'reopen' && $prevStatus !== 'declined') {
                $this->db->rollBack();
                throw new RuntimeException('تنها دعوت‌نامه‌های ردشده قابل بازگشایی هستند.', 409);
            }

            $status = match ($action) {
                'accept' => 'accepted',
                'decline' => 'declined',
                'reopen' => 'none',
            };

            $this->collabModel->setStatus($userId, $issueId, $status, $invitationId, $action === 'accept');

            $pointsAwarded = 0;
            if ($action === 'accept' && $prevStatus !== 'accepted') {
                $this->userModel->addImpactPoints($userId, 10);
                $pointsAwarded = 10;
            }

            $this->db->commit();

            return [
                'success' => true,
                'message' => match ($action) {
                    'accept' => 'دعوت با موفقیت پذیرفته شد و میز کار فعال گردید.',
                    'reopen' => 'دعوت دوباره برای بررسی شما بازگشایی شد.',
                    default => 'پاسخ شما به دعوت ثبت شد.',
                },
                'join_status' => $status,
                'issue_id' => $issueId,
                'points_awarded' => $pointsAwarded,
            ];
        } catch (\Throwable $e) {
            if ($this->db->inTransaction()) {
                $this->db->rollBack();
            }
            throw $e;
        }
    }

    private function isRoleCompatible(string $userRole, string $targetRole): bool
    {
        if ($userRole === '' || $targetRole === '') {
            return false;
        }
        $aliases = match ($userRole) {
            'university_prof', 'academia' => ['academia', 'university_prof'],
            'specialist', 'expert' => ['expert', 'specialist'],
            'young_innovator', 'innovation' => ['innovation', 'young_innovator'],
            'civic_lead', 'ngo' => ['ngo', 'civic_lead'],
            'press_rep', 'media' => ['media', 'press_rep'],
            'mp_rep', 'mp_office' => ['mp_office', 'mp_rep'],
            default => [$userRole],
        };
        return in_array($targetRole, $aliases, true);
    }
}
