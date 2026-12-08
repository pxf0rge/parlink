<?php

declare(strict_types=1);

namespace Parlink\Services;

use PDO;
use RuntimeException;
use InvalidArgumentException;
use Parlink\Models\SharafRecord;
use Parlink\Models\SharafFeedback;
use Parlink\Models\SharafUser;

final class SharafReviewService
{
    private readonly SharafRecord $recordModel;
    private readonly SharafFeedback $feedbackModel;
    private readonly SharafUser $userModel;

    public function __construct(private readonly PDO $db)
    {
        $this->recordModel = new SharafRecord($this->db);
        $this->feedbackModel = new SharafFeedback($this->db);
        $this->userModel = new SharafUser($this->db);
    }

    public function reviewAction(array $reviewerUser, string $recordId, array $data): array
    {
        $reviewerRole = (string) ($reviewerUser['role_id'] ?? $reviewerUser['role'] ?? '');
        $allowedRoles = ['workgroup_lead', 'network_secretary', 'mp_office', 'admin'];

        if (!in_array($reviewerRole, $allowedRoles, true) && empty($reviewerUser['is_coordinator'])) {
            throw new RuntimeException("شما دسترسی داوری یا تأیید این مشارکت را ندارید.");
        }

        $decision = trim((string) ($data['decision'] ?? ''));
        $feedbackText = trim((string) ($data['feedback_text'] ?? ''));
        $reviewerNotes = trim((string) ($data['reviewer_notes'] ?? ''));

        if (!in_array($decision, ['revision_requested', 'approved'], true)) {
            throw new InvalidArgumentException("تصمیم داوری نامعتبر است. گزینه‌های مجاز: revision_requested, approved");
        }

        if ($feedbackText === '') {
            throw new InvalidArgumentException("متن بازخورد داوری الزامی است.");
        }

        $record = $this->recordModel->findById($recordId);
        if (!$record) {
            throw new RuntimeException("رکورد مورد نظر یافت نشد.");
        }

        $targetStatus = $decision === 'revision_requested' ? 'revise_requested' : 'approved';
        $authorUserId = (int) $record['user_id'];
        $reviewerUserId = !empty($reviewerUser['id']) ? (int) $reviewerUser['id'] : null;

        $this->db->beginTransaction();
        try {
            // 1. Insert feedback
            $this->feedbackModel->addFeedback(
                $recordId,
                $reviewerUserId,
                $reviewerRole,
                $decision,
                $feedbackText
            );

            // 2. Update record status
            $this->recordModel->setStatus($recordId, $targetStatus);

            if (in_array((string) $record['kind'], ['assignment', 'student'], true)) {
                $this->db->prepare(
                    'UPDATE sharaf_student_task_claims SET status = "reviewed" WHERE record_id = :rid'
                )->execute(['rid' => $recordId]);
            }

            // 3. If approved, award author +20 points and 'effective_researcher' badge
            if ($decision === 'approved') {
                $this->userModel->addImpactPoints($authorUserId, 20);
                $this->userModel->awardBadge($authorUserId, 'effective_researcher');
                
                // If proposal had revisions (version >= 2), award continuous_partner badge
                $versions = $this->recordModel->getVersions($recordId);
                if (count($versions) >= 2) {
                    $this->userModel->awardBadge($authorUserId, 'continuous_partner');
                }
            }

            $this->db->commit();

            return [
                'success' => true,
                'message' => 'بازخورد داوری با موفقیت ثبت شد و وضعیت رکورد به‌روز گردید.',
                'record_id' => $recordId,
                'new_status' => $targetStatus,
            ];
        } catch (\Throwable $e) {
            $this->db->rollBack();
            throw $e;
        }
    }

    public function getQueue(?string $issueId = null, ?string $kind = null, ?string $submissionDate = null): array
    {
        return $this->recordModel->getReviewQueue($issueId, $kind, $submissionDate);
    }
}
