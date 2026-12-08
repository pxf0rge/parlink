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
        $inv = $this->invitationModel->findById($invitationId);
        if (!$inv) {
            throw new RuntimeException("دعوت‌نامه مورد نظر یافت نشد.");
        }

        $issueId = (string) $inv['issue_id'];
        $existing = $this->collabModel->getStatus($userId, $issueId);
        $prevStatus = (string) ($existing['join_status'] ?? 'none');

        $status = match ($action) {
            'accept' => 'accepted',
            'decline' => 'declined',
            'reopen' => 'none',
            default => throw new RuntimeException("عملیات نامعتبر است. گزینه‌های مجاز: accept, decline, reopen"),
        };

        $this->collabModel->setStatus($userId, $issueId, $status, $invitationId, $action === 'accept');

        // Award +10 Impact Points only on first acceptance
        if ($action === 'accept' && $prevStatus !== 'accepted') {
            $this->userModel->addImpactPoints($userId, 10);
        }

        return [
            'success' => true,
            'message' => match ($action) {
                'accept' => 'دعوت با موفقیت پذیرفته شد و میز کار فعال گردید.',
                'reopen' => 'دعوت دوباره برای بررسی شما بازگشایی شد.',
                default => 'پاسخ شما به دعوت ثبت شد.',
            },
            'join_status' => $status,
            'issue_id' => $issueId,
        ];
    }
}
