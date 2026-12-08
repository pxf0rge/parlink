<?php

declare(strict_types=1);

namespace Parlink\Services;

use PDO;
use RuntimeException;
use InvalidArgumentException;
use Parlink\Models\SharafRecord;
use Parlink\Models\SharafFeedback;
use Parlink\Models\SharafUser;
use Parlink\Models\SharafIssue;

final class SharafRecordService
{
    private readonly SharafRecord $recordModel;
    private readonly SharafFeedback $feedbackModel;
    private readonly SharafUser $userModel;
    private readonly SharafIssue $issueModel;

    public function __construct(private readonly PDO $db)
    {
        $this->recordModel = new SharafRecord($this->db);
        $this->feedbackModel = new SharafFeedback($this->db);
        $this->userModel = new SharafUser($this->db);
        $this->issueModel = new SharafIssue($this->db);
    }

    public function create(array $currentUser, array $data): array
    {
        $userId = (int) $currentUser['id'];
        $roleId = (string) $currentUser['role_id'];
        $issueId = trim((string) ($data['issue_id'] ?? ''));
        $title = trim((string) ($data['title'] ?? ''));
        $kind = trim((string) ($data['kind'] ?? ''));
        $fields = (array) ($data['fields'] ?? []);
        $rawVisibility = trim((string) ($data['visibility'] ?? 'group_only'));
        $rawStatus = trim((string) ($data['status'] ?? ''));
        $isDraft = ($rawStatus === 'draft') || ($rawVisibility === 'draft');
        $visibility = in_array($rawVisibility, ['group_only', 'public_summary', 'parliament_only'], true)
            ? $rawVisibility
            : 'group_only';
        $targetStatus = $isDraft ? 'draft' : 'submitted';

        if ($title === '') {
            throw new InvalidArgumentException("عنوان مشارکت الزامی است.");
        }

        if (in_array($kind, ['issue', 'support', 'output'], true)) {
            $resolvedIssue = ($issueId !== '' && !in_array($issueId, ['general', 'proposed'], true))
                ? $this->issueModel->findById($issueId)
                : null;
            if (!$resolvedIssue) {
                $firstIssueId = (string) ($this->db->query(
                    'SELECT id FROM sharaf_issues WHERE is_active = 1 ORDER BY sort_order ASC, created_at ASC LIMIT 1'
                )->fetchColumn() ?: '');
                if ($firstIssueId === '') {
                    throw new InvalidArgumentException("مسئله راهبردی معتبر الزامی است.");
                }
                $issueId = $firstIssueId;
                if ($kind === 'issue') {
                    $fields['proposal_mode'] = 'new_issue';
                }
            }
        } elseif ($issueId === '' || !$this->issueModel->findById($issueId)) {
            throw new InvalidArgumentException("مسئله راهبردی معتبر الزامی است.");
        }

        if ($kind === 'student') {
            $kind = 'assignment';
        }
        $fields = $this->normalizeKindFields($kind, $fields);

        if (!$isDraft) {
            // Validate specific fields per role kind on final submission
            $this->validateKindFields($kind, $fields);

            // NGO specific privacy check
            if ($kind === 'field' && empty($fields['safe_anon_check'])) {
                throw new InvalidArgumentException("تأیید عدم وجود اطلاعات شناسایی اشخاص در گزارش میدانی الزامی است.");
            }
        }

        $recordId = $this->recordModel->createRecord(
            $userId,
            $issueId,
            $kind,
            $title,
            $fields,
            $visibility,
            $targetStatus
        );

        if ($kind === 'assignment' && !$isDraft) {
            $this->linkStudentTaskSubmission($userId, $issueId, $recordId, $fields);
        }

        return [
            'success' => true,
            'message' => $isDraft
                ? 'پیش‌نویس شما در سوابق ارسال ذخیره شد و هنوز برای کارگروه ارسال نشده است.'
                : 'پیشنهاد / گزارش تخصصی شما با موفقیت ثبت شد و در صف بررسی قرار گرفت.',
            'record_id' => $recordId,
            'version' => 1,
            'status' => $targetStatus,
            'visibility' => $visibility,
        ];
    }

    public function update(array $currentUser, string $recordId, array $data): array
    {
        $userId = (int) $currentUser['id'];
        $record = $this->recordModel->findById($recordId);

        if (!$record) {
            throw new RuntimeException("رکورد مورد نظر یافت نشد.");
        }

        // Owner verification
        if ((int) $record['user_id'] !== $userId) {
            throw new RuntimeException("شما اجازه ویرایش این رکورد را ندارید.");
        }

        $currentStatus = (string) ($record['status'] ?? '');
        if (!in_array($currentStatus, ['draft', 'revise_requested'], true)) {
            throw new RuntimeException(
                "این مورد پس از ارسال قابل ویرایش نیست؛ فقط در صورت ثبت درخواست اصلاح از سوی کارگروه می‌توانید آن را ویرایش کنید."
            );
        }

        $title = trim((string) ($data['title'] ?? $record['title']));
        if ($title === '') {
            throw new InvalidArgumentException("عنوان مشارکت الزامی است.");
        }
        $fields = (array) ($data['fields'] ?? $record['fields_data']);
        $changeSummary = isset($data['change_summary']) ? trim((string) $data['change_summary']) : null;
        $rawVisibility = trim((string) ($data['visibility'] ?? ($record['visibility'] ?? 'group_only')));
        $rawStatus = trim((string) ($data['status'] ?? ''));

        $wantsDraft = ($currentStatus === 'draft') && (($rawStatus === 'draft') || ($rawVisibility === 'draft'));
        $visibility = in_array($rawVisibility, ['group_only', 'public_summary', 'parliament_only'], true)
            ? $rawVisibility
            : (string) ($record['visibility'] ?: 'group_only');

        $normalizedKind = $record['kind'] === 'student' ? 'assignment' : $record['kind'];
        $fields = $this->normalizeKindFields($normalizedKind, $fields);

        if (!$wantsDraft) {
            $this->validateKindFields($normalizedKind, $fields);
        }

        if ($currentStatus === 'draft') {
            $submitNow = !$wantsDraft;
            $version = $this->recordModel->updateDraft($recordId, $title, $fields, $visibility, $submitNow);
            $newStatus = $submitNow ? 'submitted' : 'draft';
            if ($normalizedKind === 'assignment' && $submitNow) {
                $this->linkStudentTaskSubmission($userId, (string) $record['issue_id'], $recordId, $fields);
            }
            return [
                'success' => true,
                'message' => $submitNow
                    ? 'پیش‌نویس نهایی و برای بررسی کارگروه ارسال شد.'
                    : 'پیش‌نویس در سوابق ارسال شما به‌روزرسانی شد.',
                'record_id' => $recordId,
                'version' => $version,
                'status' => $newStatus,
                'visibility' => $visibility,
            ];
        }

        $newVersion = $this->recordModel->submitRevision($recordId, $title, $fields, $changeSummary, $visibility);

        if ($normalizedKind === 'assignment') {
            $this->linkStudentTaskSubmission($userId, (string) $record['issue_id'], $recordId, $fields);
        }

        return [
            'success' => true,
            'message' => "نگارش {$newVersion} با موفقیت ثبت شد و وضعیت رکورد به حالت «ارسال‌شده» تغییر یافت.",
            'record_id' => $recordId,
            'version' => $newVersion,
            'status' => 'submitted',
            'visibility' => $visibility,
        ];
    }

    public function getDetail(string $recordId, array $currentUser): array
    {
        $record = $this->recordModel->findById($recordId);
        if (!$record) {
            throw new RuntimeException("رکورد مورد نظر یافت نشد.");
        }

        $versions = $this->recordModel->getVersions($recordId);
        $feedbacks = $this->feedbackModel->getByRecord($recordId);

        return [
            'record' => $record,
            'versions' => $versions,
            'feedbacks' => $feedbacks,
        ];
    }

    public function getMyRecords(int $userId, ?string $issueId = null): array
    {
        $records = $this->recordModel->getByUser($userId, $issueId);
        foreach ($records as &$rec) {
            $rec['feedbacks'] = $this->feedbackModel->getByRecord($rec['id']);
        }
        return $records;
    }

    public function getRecordsByIssue(string $issueId, ?string $status = null): array
    {
        return $this->recordModel->getByIssue($issueId, $status);
    }

    private function linkStudentTaskSubmission(int $userId, string $issueId, string $recordId, array $fields): void
    {
        try {
            $taskId = isset($fields['student_task_id']) ? (int) $fields['student_task_id'] : 0;
            if ($taskId <= 0) {
                $tStmt = $this->db->prepare(
                    'SELECT id FROM sharaf_student_tasks WHERE issue_id = :issue AND is_active = 1 ORDER BY sort_order ASC LIMIT 1'
                );
                $tStmt->execute(['issue' => $issueId]);
                $taskId = (int) ($tStmt->fetchColumn() ?: 0);
            }
            if ($taskId <= 0) {
                return;
            }
            $this->db->prepare(
                'INSERT INTO sharaf_student_task_claims (task_id, user_id, record_id, status, points_awarded)
                 VALUES (:tid, :uid, :rid, "submitted", 0)
                 ON DUPLICATE KEY UPDATE
                    record_id = VALUES(record_id),
                    status = "submitted"'
            )->execute([
                'tid' => $taskId,
                'uid' => $userId,
                'rid' => $recordId,
            ]);
        } catch (\Throwable) {
            // Do not fail record creation if student task tracking table is not yet migrated
        }
    }

    private function normalizeKindFields(string $kind, array $fields): array
    {
        $copyIfEmpty = static function (array &$f, string $target, array $sources): void {
            if (!empty($f[$target]) && trim((string) $f[$target]) !== '') {
                return;
            }
            foreach ($sources as $src) {
                if (!empty($f[$src]) && trim((string) $f[$src]) !== '') {
                    $f[$target] = (string) $f[$src];
                    return;
                }
            }
        };

        switch ($kind) {
            case 'assignment':
                $copyIfEmpty($fields, 'approach_comparison', ['summary']);
                break;
            case 'research':
                $copyIfEmpty($fields, 'methodology', ['summary']);
                $copyIfEmpty($fields, 'key_evidence', ['evidence', 'summary']);
                $copyIfEmpty($fields, 'policy_recommendation', ['use']);
                break;
            case 'pilot':
                $copyIfEmpty($fields, 'tech_solution', ['summary']);
                $copyIfEmpty($fields, 'target_scale', ['needs', 'measure', 'summary']);
                break;
            case 'lesson':
                $copyIfEmpty($fields, 'executive_experience', ['summary']);
                $copyIfEmpty($fields, 'obstacles_encountered', ['limit', 'lesson', 'summary']);
                break;
            case 'field':
                $copyIfEmpty($fields, 'location_province', ['location', 'province', 'area']);
                $copyIfEmpty($fields, 'observations', ['summary', 'description', 'evidence']);
                $copyIfEmpty($fields, 'community_impact', ['suggestion', 'impact']);
                break;
            case 'question':
                $copyIfEmpty($fields, 'press_angle', ['summary']);
                $copyIfEmpty($fields, 'evidence_summary', ['source', 'summary']);
                break;
        }
        return $fields;
    }

    private function validateKindFields(string $kind, array $fields): void
    {
        $requiredMap = [
            'research' => ['methodology', 'key_evidence'],
            'pilot' => ['tech_solution', 'target_scale'],
            'lesson' => ['executive_experience', 'obstacles_encountered'],
            'field' => ['location_province', 'observations'],
            'assignment' => ['approach_comparison'],
            'mission' => ['observation_choice', 'idea_text'],
            'question' => ['press_angle', 'evidence_summary'],
            'issue' => ['summary'],
            'support' => ['summary'],
            'output' => ['summary'],
        ];

        $required = $requiredMap[$kind] ?? [];
        foreach ($required as $f) {
            if (empty($fields[$f]) || trim((string) $fields[$f]) === '') {
                throw new InvalidArgumentException("تکمیل فیلد «{$f}» برای این نوع پیشنهاد الزامی است.");
            }
        }
    }
}
