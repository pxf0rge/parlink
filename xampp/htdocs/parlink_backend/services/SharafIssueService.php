<?php

declare(strict_types=1);

namespace Parlink\Services;

use PDO;
use RuntimeException;
use Parlink\Models\SharafFeedback;
use Parlink\Models\SharafIssue;
use Parlink\Models\SharafCollaboration;
use Parlink\Models\SharafInvitation;
use Parlink\Models\SharafRecord;

final class SharafIssueService
{
    private readonly SharafIssue $issueModel;
    private readonly SharafCollaboration $collabModel;
    private readonly SharafInvitation $invitationModel;
    private readonly SharafRecord $recordModel;
    private readonly SharafFeedback $feedbackModel;

    public function __construct(private readonly PDO $db)
    {
        $this->issueModel = new SharafIssue($this->db);
        $this->collabModel = new SharafCollaboration($this->db);
        $this->invitationModel = new SharafInvitation($this->db);
        $this->recordModel = new SharafRecord($this->db);
        $this->feedbackModel = new SharafFeedback($this->db);
    }

    public function listIssues(
        ?string $priority = null,
        ?string $search = null,
        ?string $category = null,
        ?array $currentUser = null
    ): array {
        $userId = isset($currentUser['id']) ? (int) $currentUser['id'] : null;
        $roleId = isset($currentUser['role_id']) ? (string) $currentUser['role_id'] : null;

        return $this->issueModel->getAll($priority, $search, $category, $userId, $roleId);
    }

    /** @return list<string> */
    public function listCategories(): array
    {
        return $this->issueModel->getCategories(true);
    }

    public function getIssueDetail(string $issueId, ?array $currentUser = null): array
    {
        $userId = isset($currentUser['id']) ? (int) $currentUser['id'] : null;
        $userRole = isset($currentUser['role_id']) ? (string) $currentUser['role_id'] : null;

        $issue = $this->issueModel->findById($issueId, $userRole, $userId);
        if (!$issue) {
            throw new RuntimeException("مسئله مورد نظر یافت نشد.");
        }

        $workgroups = $this->issueModel->getWorkgroups($issueId);
        $invitations = $userRole ? $this->invitationModel->getForUserRole($userRole, $issueId) : [];

        $userStatus = 'none';
        $claimedTask = false;
        if ($userId) {
            $collab = $this->collabModel->getStatus($userId, $issueId);
            $userStatus = $collab['join_status'] ?? 'none';
            $claimedTask = (bool) ($collab['claimed_task'] ?? false);
            foreach ($invitations as &$inv) {
                $inv['user_join_status'] = $userStatus;
            }
            unset($inv);
        }

        return [
            'issue' => $issue,
            'workgroups' => $workgroups,
            'invitations' => $invitations,
            'user_join_status' => $userStatus,
            'claimed_task' => $claimedTask,
        ];
    }

    public function applyForIssue(
        int $userId,
        string $issueId,
        ?int $invitationId = null,
        bool $claimedTask = false
    ): array {
        $issue = $this->issueModel->findById($issueId);
        if (!$issue) {
            throw new RuntimeException("مسئله مورد نظر یافت نشد.");
        }

        $existing = $this->collabModel->getStatus($userId, $issueId);
        $currentStatus = (string) ($existing['join_status'] ?? 'none');
        if ($currentStatus === 'accepted') {
            return [
                'success' => true,
                'message' => 'عضویت شما در کارگروه این مسئله پیش‌تر تأیید شده است.',
                'join_status' => 'accepted',
            ];
        }

        $this->collabModel->setStatus($userId, $issueId, 'pending', $invitationId, $claimedTask);

        return [
            'success' => true,
            'message' => 'اعلام آمادگی شما برای همراهی در این مسئله ثبت شد.',
            'join_status' => 'pending',
        ];
    }

    public function getMyIssueProposals(int $userId): array
    {
        $records = $this->recordModel->getByUser($userId);
        $proposals = [];
        foreach ($records as $rec) {
            if ((string) ($rec['kind'] ?? '') !== 'issue') {
                continue;
            }
            $rec['feedbacks'] = $this->feedbackModel->getByRecord((string) $rec['id']);
            $proposals[] = $rec;
        }
        return $proposals;
    }
}
