<?php

declare(strict_types=1);

namespace Parlink\Services;

use InvalidArgumentException;
use PDO;
use RuntimeException;
use Parlink\Models\SharafFeedback;
use Parlink\Models\SharafIssue;
use Parlink\Models\SharafRecord;

/**
 * سرویس مدیریت بخش «پارلینک شرف» در پنل ادمین (فعلاً با تمرکز کامل بر فعالیت دانشجویی).
 */
final class AdminSharafService
{
    private const ALLOWED_FORM_KINDS = ['assignment', 'research', 'field', 'pilot', 'lesson'];

    private readonly SharafRecord $recordModel;
    private readonly SharafFeedback $feedbackModel;
    private readonly SharafIssue $issueModel;
    private readonly SharafReviewService $reviewService;

    public function __construct(private readonly PDO $db)
    {
        $this->recordModel = new SharafRecord($this->db);
        $this->feedbackModel = new SharafFeedback($this->db);
        $this->issueModel = new SharafIssue($this->db);
        $this->reviewService = new SharafReviewService($this->db);
    }

    /**
     * خلاصه آمار فعالیت‌های دانشجویی و لیست مسائل فعال.
     *
     * @return array<string,mixed>
     */
    public function getStudentActivityOverview(): array
    {
        $tasksTotal = (int) $this->db->query('SELECT COUNT(*) FROM sharaf_student_tasks')->fetchColumn();
        $tasksActive = (int) $this->db->query('SELECT COUNT(*) FROM sharaf_student_tasks WHERE is_active = 1')->fetchColumn();
        $claimsTotal = (int) $this->db->query('SELECT COUNT(*) FROM sharaf_student_task_claims')->fetchColumn();

        $statusCounts = [
            'draft' => 0,
            'submitted' => 0,
            'reviewing' => 0,
            'revise_requested' => 0,
            'approved' => 0,
            'packet_ready' => 0,
            'archived' => 0,
        ];
        $stmt = $this->db->query(
            'SELECT status, COUNT(*) AS cnt FROM sharaf_records WHERE kind IN ("assignment", "student") GROUP BY status'
        );
        foreach ($stmt->fetchAll(PDO::FETCH_ASSOC) ?: [] as $row) {
            $st = (string) ($row['status'] ?? '');
            if (array_key_exists($st, $statusCounts)) {
                $statusCounts[$st] = (int) $row['cnt'];
            }
        }

        $totalNonDraft = $statusCounts['submitted']
            + $statusCounts['reviewing']
            + $statusCounts['revise_requested']
            + $statusCounts['approved']
            + $statusCounts['packet_ready']
            + $statusCounts['archived'];

        return [
            'tasksTotal' => $tasksTotal,
            'tasksActive' => $tasksActive,
            'claimsTotal' => $claimsTotal,
            'submissionsTotal' => $totalNonDraft,
            'pendingReviewCount' => $statusCounts['submitted'] + $statusCounts['reviewing'],
            'reviseRequestedCount' => $statusCounts['revise_requested'],
            'approvedCount' => $statusCounts['approved'] + $statusCounts['packet_ready'],
            'draftCount' => $statusCounts['draft'],
            'issues' => $this->issueModel->getAll(),
        ];
    }

    /**
     * فهرست کامل فعالیت‌های دانشجویی همراه با آمار مشارکت و فیلتر.
     *
     * @param array<string,mixed> $query
     * @return array<string,mixed>
     */
    public function listStudentTasks(array $query): array
    {
        $search = trim((string) ($query['q'] ?? ''));
        $issueId = trim((string) ($query['issue_id'] ?? ''));
        $isActive = $query['is_active'] ?? null;

        $where = ['1=1'];
        $params = [];

        if ($issueId !== '') {
            $where[] = 't.issue_id = :issue_id';
            $params['issue_id'] = $issueId;
        }
        if ($isActive !== null && $isActive !== '') {
            $where[] = 't.is_active = :is_active';
            $params['is_active'] = ((string) $isActive === '1' || $isActive === 'true') ? 1 : 0;
        }
        if ($search !== '') {
            $where[] = '(t.title_fa LIKE :q1 OR t.summary_fa LIKE :q2 OR t.mentor_name_fa LIKE :q3 OR t.badge_label_fa LIKE :q4)';
            $like = '%' . $search . '%';
            $params['q1'] = $like;
            $params['q2'] = $like;
            $params['q3'] = $like;
            $params['q4'] = $like;
        }

        $sqlWhere = implode(' AND ', $where);
        $sql = "SELECT t.*, i.title_fa AS issue_title, i.commission_name,
                       (SELECT COUNT(*) FROM sharaf_student_task_claims c WHERE c.task_id = t.id) AS claims_count
                FROM sharaf_student_tasks t
                LEFT JOIN sharaf_issues i ON i.id = t.issue_id
                WHERE {$sqlWhere}
                ORDER BY t.sort_order ASC, t.id ASC";
        $stmt = $this->db->prepare($sql);
        $stmt->execute($params);
        $rows = $stmt->fetchAll(PDO::FETCH_ASSOC) ?: [];

        // شمارش ارسال‌های غیرپیش‌نویس هر فعالیت
        $subStatsByTask = $this->computeSubmissionStatsByTask();

        $tasks = [];
        foreach ($rows as $row) {
            $tid = (int) $row['id'];
            $approaches = json_decode((string) ($row['approaches_json'] ?? '[]'), true);
            if (!is_array($approaches)) {
                $approaches = [];
            }
            $stStats = $subStatsByTask[$tid] ?? [
                'submitted' => 0,
                'pending_review' => 0,
                'approved' => 0,
                'revise_requested' => 0,
                'draft' => 0,
            ];
            $tasks[] = [
                'id' => $tid,
                'issue_id' => (string) $row['issue_id'],
                'issue_title' => (string) ($row['issue_title'] ?? $row['issue_id']),
                'commission_name' => (string) ($row['commission_name'] ?? ''),
                'target_role_id' => (string) ($row['target_role_id'] ?? 'student'),
                'badge_label_fa' => (string) $row['badge_label_fa'],
                'title_fa' => (string) $row['title_fa'],
                'summary_fa' => (string) $row['summary_fa'],
                'approaches' => $approaches,
                'expected_output_fa' => (string) $row['expected_output_fa'],
                'mentor_name_fa' => (string) $row['mentor_name_fa'],
                'form_kind' => (string) ($row['form_kind'] ?: 'assignment'),
                'points_reward' => (int) $row['points_reward'],
                'sort_order' => (int) $row['sort_order'],
                'is_active' => (int) $row['is_active'] === 1,
                'claims_count' => (int) ($row['claims_count'] ?? 0),
                'submitted_count' => $stStats['submitted'],
                'pending_review_count' => $stStats['pending_review'],
                'approved_count' => $stStats['approved'],
                'revise_requested_count' => $stStats['revise_requested'],
                'draft_count' => $stStats['draft'],
                'created_at' => (string) ($row['created_at'] ?? ''),
                'updated_at' => (string) ($row['updated_at'] ?? ''),
            ];
        }

        return [
            'tasks' => $tasks,
            'overview' => $this->getStudentActivityOverview(),
        ];
    }

    /**
     * جزئیات یک فعالیت دانشجویی.
     *
     * @return array<string,mixed>
     */
    public function getStudentTask(int $id): array
    {
        $stmt = $this->db->prepare(
            'SELECT t.*, i.title_fa AS issue_title, i.commission_name,
                    (SELECT COUNT(*) FROM sharaf_student_task_claims c WHERE c.task_id = t.id) AS claims_count
             FROM sharaf_student_tasks t
             LEFT JOIN sharaf_issues i ON i.id = t.issue_id
             WHERE t.id = :id LIMIT 1'
        );
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!$row) {
            throw new RuntimeException('STUDENT_TASK_NOT_FOUND');
        }
        $approaches = json_decode((string) ($row['approaches_json'] ?? '[]'), true);
        if (!is_array($approaches)) {
            $approaches = [];
        }
        $row['id'] = (int) $row['id'];
        $row['points_reward'] = (int) $row['points_reward'];
        $row['sort_order'] = (int) $row['sort_order'];
        $row['is_active'] = (int) $row['is_active'] === 1;
        $row['claims_count'] = (int) ($row['claims_count'] ?? 0);
        $row['approaches'] = $approaches;
        return $row;
    }

    /**
     * ایجاد فعالیت دانشجویی جدید.
     *
     * @param array<string,mixed> $data
     * @return array<string,mixed>
     */
    public function createStudentTask(array $data): array
    {
        $validated = $this->validateTaskPayload($data);

        $stmt = $this->db->prepare(
            'INSERT INTO sharaf_student_tasks (
                issue_id, target_role_id, badge_label_fa, title_fa, summary_fa,
                approaches_json, expected_output_fa, mentor_name_fa, form_kind,
                points_reward, sort_order, is_active
            ) VALUES (
                :issue_id, "student", :badge_label_fa, :title_fa, :summary_fa,
                :approaches_json, :expected_output_fa, :mentor_name_fa, :form_kind,
                :points_reward, :sort_order, :is_active
            )'
        );
        $stmt->execute($validated);
        $newId = (int) $this->db->lastInsertId();
        return $this->getStudentTask($newId);
    }

    /**
     * ویرایش کامل یا جزئی یک فعالیت دانشجویی.
     *
     * @param array<string,mixed> $data
     * @return array<string,mixed>
     */
    public function updateStudentTask(int $id, array $data): array
    {
        $existing = $this->getStudentTask($id);
        $merged = array_merge($existing, $data);
        $validated = $this->validateTaskPayload($merged);
        $validated['id'] = $id;

        $stmt = $this->db->prepare(
            'UPDATE sharaf_student_tasks SET
                issue_id = :issue_id,
                badge_label_fa = :badge_label_fa,
                title_fa = :title_fa,
                summary_fa = :summary_fa,
                approaches_json = :approaches_json,
                expected_output_fa = :expected_output_fa,
                mentor_name_fa = :mentor_name_fa,
                form_kind = :form_kind,
                points_reward = :points_reward,
                sort_order = :sort_order,
                is_active = :is_active
             WHERE id = :id'
        );
        $stmt->execute($validated);
        return $this->getStudentTask($id);
    }

    /**
     * تغییر وضعیت فعال/غیرفعال فعالیت دانشجویی.
     *
     * @param array<string,mixed> $data
     * @return array<string,mixed>
     */
    public function toggleStudentTask(int $id, array $data): array
    {
        $existing = $this->getStudentTask($id);
        if (array_key_exists('is_active', $data)) {
            $nextActive = ((string) $data['is_active'] === '1' || $data['is_active'] === true || $data['is_active'] === 1) ? 1 : 0;
        } else {
            $nextActive = $existing['is_active'] ? 0 : 1;
        }

        $stmt = $this->db->prepare('UPDATE sharaf_student_tasks SET is_active = :active WHERE id = :id');
        $stmt->execute(['active' => $nextActive, 'id' => $id]);
        return $this->getStudentTask($id);
    }

    /**
     * حذف فعالیت دانشجویی (با محافظت از داده‌های مشارکت ثبت‌شده مگر با تایید force).
     */
    public function deleteStudentTask(int $id, bool $force = false): void
    {
        $this->getStudentTask($id);

        $claimsStmt = $this->db->prepare('SELECT COUNT(*) FROM sharaf_student_task_claims WHERE task_id = :id');
        $claimsStmt->execute(['id' => $id]);
        $claimsCount = (int) $claimsStmt->fetchColumn();

        if ($claimsCount > 0 && !$force) {
            throw new RuntimeException('TASK_HAS_CLAIMS');
        }

        $this->db->prepare('DELETE FROM sharaf_student_tasks WHERE id = :id')->execute(['id' => $id]);
    }

    /**
     * فهرست صفحه‌بندی‌شده پاسخ‌ها و ارسال‌های دانشجویان برای مدیریت و داوری ادمین.
     *
     * @param array<string,mixed> $query
     * @return array<string,mixed>
     */
    public function listStudentSubmissions(array $query): array
    {
        $page = max(1, (int) ($query['page'] ?? 1));
        $perPage = min(100, max(1, (int) ($query['perPage'] ?? 20)));
        $taskFilter = (int) ($query['task_id'] ?? 0);
        $issueId = trim((string) ($query['issue_id'] ?? ''));
        $status = trim((string) ($query['status'] ?? ''));
        $search = trim((string) ($query['q'] ?? ''));

        $tasksMap = $this->loadAllTasksIndexed();
        $firstTaskByIssue = [];
        foreach ($tasksMap as $tid => $tRow) {
            $iid = (string) $tRow['issue_id'];
            if (!isset($firstTaskByIssue[$iid])) {
                $firstTaskByIssue[$iid] = $tid;
            }
        }

        $claimsByRecordId = [];
        $claimsStmt = $this->db->query(
            'SELECT record_id, task_id FROM sharaf_student_task_claims WHERE record_id IS NOT NULL'
        );
        foreach ($claimsStmt->fetchAll(PDO::FETCH_ASSOC) ?: [] as $cl) {
            $claimsByRecordId[(string) $cl['record_id']] = (int) $cl['task_id'];
        }

        $where = ['r.kind IN ("assignment", "student")'];
        $params = [];

        if ($issueId !== '') {
            $where[] = 'r.issue_id = :issue_id';
            $params['issue_id'] = $issueId;
        }
        if ($status !== '') {
            $where[] = 'r.status = :status';
            $params['status'] = $status;
        }
        if ($search !== '') {
            $where[] = '(r.title LIKE :q1 OR u.full_name LIKE :q2 OR u.phone LIKE :q3 OR r.id LIKE :q4)';
            $like = '%' . $search . '%';
            $params['q1'] = $like;
            $params['q2'] = $like;
            $params['q3'] = $like;
            $params['q4'] = $like;
        }

        $sqlWhere = implode(' AND ', $where);
        $stmt = $this->db->prepare(
            "SELECT r.*, u.full_name AS student_name, u.phone AS student_phone,
                    u.organization AS student_org, u.impact_score AS student_impact_score,
                    i.title_fa AS issue_title
             FROM sharaf_records r
             JOIN sharaf_users u ON u.id = r.user_id
             LEFT JOIN sharaf_issues i ON i.id = r.issue_id
             WHERE {$sqlWhere}
             ORDER BY r.updated_at DESC"
        );
        $stmt->execute($params);
        $rows = $stmt->fetchAll(PDO::FETCH_ASSOC) ?: [];

        $filtered = [];
        foreach ($rows as $row) {
            $fields = json_decode((string) ($row['fields_data'] ?? '{}'), true) ?: [];
            $recId = (string) $row['id'];
            $matchedTaskId = $this->resolveTaskIdForRecord($row, $fields, $claimsByRecordId, $firstTaskByIssue);

            if ($taskFilter > 0 && $matchedTaskId !== $taskFilter) {
                continue;
            }

            $feedbacks = $this->feedbackModel->getByRecord($recId);
            $lastFeedback = !empty($feedbacks) ? $feedbacks[count($feedbacks) - 1] : null;
            $taskInfo = $matchedTaskId > 0 ? ($tasksMap[$matchedTaskId] ?? null) : null;

            $filtered[] = [
                'id' => $recId,
                'user_id' => (int) $row['user_id'],
                'student_name' => (string) ($row['student_name'] ?: 'دانشجوی شرف'),
                'student_phone' => (string) ($row['student_phone'] ?? ''),
                'student_org' => (string) ($row['student_org'] ?? ''),
                'student_impact_score' => (int) ($row['student_impact_score'] ?? 0),
                'issue_id' => (string) $row['issue_id'],
                'issue_title' => (string) ($row['issue_title'] ?? $row['issue_id']),
                'task_id' => $matchedTaskId > 0 ? $matchedTaskId : null,
                'task_title' => $taskInfo ? (string) $taskInfo['title_fa'] : 'فعالیت دانشجویی',
                'kind' => (string) $row['kind'],
                'title' => (string) $row['title'],
                'version' => (int) $row['version'],
                'status' => (string) $row['status'],
                'visibility' => (string) $row['visibility'],
                'summary' => (string) ($fields['summary'] ?? $fields['approach_comparison'] ?? ''),
                'question' => (string) ($fields['question'] ?? $fields['open_question'] ?? ''),
                'attachment_url' => $fields['attachment_url'] ?? null,
                'attachment_name' => $fields['attachment_name'] ?? null,
                'attachment_size' => isset($fields['attachment_size']) ? (int) $fields['attachment_size'] : null,
                'feedbacks_count' => count($feedbacks),
                'last_feedback' => $lastFeedback,
                'created_at' => (string) $row['created_at'],
                'updated_at' => (string) $row['updated_at'],
            ];
        }

        $total = count($filtered);
        $totalPages = (int) max(1, ceil($total / $perPage));
        $page = min($page, $totalPages);
        $offset = ($page - 1) * $perPage;
        $pageItems = array_slice($filtered, $offset, $perPage);

        return [
            'items' => $pageItems,
            'page' => $page,
            'perPage' => $perPage,
            'total' => $total,
            'totalPages' => $totalPages,
            'tasks' => array_values(array_map(static fn (array $t): array => [
                'id' => (int) $t['id'],
                'title_fa' => (string) $t['title_fa'],
                'issue_id' => (string) $t['issue_id'],
            ], $tasksMap)),
            'issues' => $this->issueModel->getAll(),
        ];
    }

    /**
     * جزئیات کامل یک ارسال دانشجویی شامل تاریخچه نگارش‌ها و بازخوردها.
     *
     * @return array<string,mixed>
     */
    public function getStudentSubmissionDetail(string $recordId): array
    {
        $stmt = $this->db->prepare(
            'SELECT r.*, u.full_name AS student_name, u.phone AS student_phone,
                    u.organization AS student_org, u.job_title AS student_job,
                    u.focus_area AS student_focus, u.impact_score AS student_impact_score,
                    i.title_fa AS issue_title, i.commission_name
             FROM sharaf_records r
             JOIN sharaf_users u ON u.id = r.user_id
             LEFT JOIN sharaf_issues i ON i.id = r.issue_id
             WHERE r.id = :id AND r.kind IN ("assignment", "student") LIMIT 1'
        );
        $stmt->execute(['id' => $recordId]);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!$row) {
            throw new RuntimeException('SUBMISSION_NOT_FOUND');
        }

        $fields = json_decode((string) ($row['fields_data'] ?? '{}'), true) ?: [];
        $tasksMap = $this->loadAllTasksIndexed();
        $firstTaskByIssue = [];
        foreach ($tasksMap as $tid => $tRow) {
            $iid = (string) $tRow['issue_id'];
            if (!isset($firstTaskByIssue[$iid])) {
                $firstTaskByIssue[$iid] = $tid;
            }
        }
        $claimsByRecordId = [];
        $clStmt = $this->db->prepare('SELECT record_id, task_id FROM sharaf_student_task_claims WHERE record_id = :rid LIMIT 1');
        $clStmt->execute(['rid' => $recordId]);
        if ($cl = $clStmt->fetch(PDO::FETCH_ASSOC)) {
            $claimsByRecordId[(string) $cl['record_id']] = (int) $cl['task_id'];
        }
        $taskId = $this->resolveTaskIdForRecord($row, $fields, $claimsByRecordId, $firstTaskByIssue);

        return [
            'record' => [
                'id' => (string) $row['id'],
                'user_id' => (int) $row['user_id'],
                'student_name' => (string) ($row['student_name'] ?: 'دانشجوی شرف'),
                'student_phone' => (string) ($row['student_phone'] ?? ''),
                'student_org' => (string) ($row['student_org'] ?? ''),
                'student_job' => (string) ($row['student_job'] ?? ''),
                'student_focus' => (string) ($row['student_focus'] ?? ''),
                'student_impact_score' => (int) ($row['student_impact_score'] ?? 0),
                'issue_id' => (string) $row['issue_id'],
                'issue_title' => (string) ($row['issue_title'] ?? $row['issue_id']),
                'commission_name' => (string) ($row['commission_name'] ?? ''),
                'task_id' => $taskId > 0 ? $taskId : null,
                'task_title' => ($taskId > 0 && isset($tasksMap[$taskId])) ? (string) $tasksMap[$taskId]['title_fa'] : 'فعالیت دانشجویی',
                'kind' => (string) $row['kind'],
                'title' => (string) $row['title'],
                'version' => (int) $row['version'],
                'status' => (string) $row['status'],
                'visibility' => (string) $row['visibility'],
                'fields_data' => $fields,
                'attachment_url' => $fields['attachment_url'] ?? null,
                'attachment_name' => $fields['attachment_name'] ?? null,
                'attachment_size' => isset($fields['attachment_size']) ? (int) $fields['attachment_size'] : null,
                'created_at' => (string) $row['created_at'],
                'updated_at' => (string) $row['updated_at'],
            ],
            'versions' => $this->recordModel->getVersions($recordId),
            'feedbacks' => $this->feedbackModel->getByRecord($recordId),
        ];
    }

    /**
     * ثبت نتیجه داوری یا تغییر وضعیت و ارسال بازخورد برای دانشجو.
     *
     * @param array<string,mixed> $adminUser
     * @param array<string,mixed> $data
     * @return array<string,mixed>
     */
    public function reviewStudentSubmission(array $adminUser, string $recordId, array $data): array
    {
        $record = $this->recordModel->findById($recordId);
        if (!$record || !in_array((string) $record['kind'], ['assignment', 'student'], true)) {
            throw new RuntimeException('SUBMISSION_NOT_FOUND');
        }

        if ((string) $record['status'] === 'draft') {
            throw new RuntimeException('DRAFT_CANNOT_BE_REVIEWED');
        }

        $decision = trim((string) ($data['decision'] ?? ''));
        $feedbackText = trim((string) ($data['feedback_text'] ?? ''));

        if ($decision === 'reviewing') {
            $this->db->beginTransaction();
            try {
                if ($feedbackText !== '') {
                    $this->feedbackModel->addFeedback($recordId, null, 'admin', 'comment', $feedbackText);
                }
                $this->recordModel->setStatus($recordId, 'reviewing');
                $this->db->commit();
                return [
                    'success' => true,
                    'message' => 'وضعیت ارسال به «در حال بررسی» تغییر یافت.',
                    'record_id' => $recordId,
                    'new_status' => 'reviewing',
                ];
            } catch (\Throwable $e) {
                $this->db->rollBack();
                throw $e;
            }
        }

        return $this->reviewService->reviewAction([
            'id' => null,
            'role_id' => 'admin',
            'is_coordinator' => true,
        ], $recordId, [
            'decision' => $decision,
            'feedback_text' => $feedbackText,
            'reviewer_notes' => (string) ($data['reviewer_notes'] ?? ''),
        ]);
    }

    /**
     * حذف یک رکورد ارسال دانشجویی و بازنشانی لینک آن در claim مرتبط.
     */
    public function deleteStudentSubmission(string $recordId): void
    {
        $record = $this->recordModel->findById($recordId);
        if (!$record || !in_array((string) $record['kind'], ['assignment', 'student'], true)) {
            throw new RuntimeException('SUBMISSION_NOT_FOUND');
        }

        $this->db->beginTransaction();
        try {
            $this->db->prepare(
                'UPDATE sharaf_student_task_claims SET record_id = NULL, status = "claimed" WHERE record_id = :rid'
            )->execute(['rid' => $recordId]);
            $this->db->prepare('DELETE FROM sharaf_records WHERE id = :id')->execute(['id' => $recordId]);
            $this->db->commit();
        } catch (\Throwable $e) {
            $this->db->rollBack();
            throw $e;
        }
    }

    /**
     * @param array<string,mixed> $data
     * @return array<string,mixed>
     */
    private function validateTaskPayload(array $data): array
    {
        $issueId = trim((string) ($data['issue_id'] ?? ''));
        $titleFa = trim((string) ($data['title_fa'] ?? ''));
        $summaryFa = trim((string) ($data['summary_fa'] ?? ''));
        $expectedOutputFa = trim((string) ($data['expected_output_fa'] ?? ''));
        $mentorNameFa = trim((string) ($data['mentor_name_fa'] ?? ''));
        $badgeLabelFa = trim((string) ($data['badge_label_fa'] ?? 'فعالیت مقدماتی · با بازخورد راهنما'));
        $formKind = trim((string) ($data['form_kind'] ?? 'assignment'));
        $pointsReward = max(0, min(500, (int) ($data['points_reward'] ?? 10)));
        $sortOrder = (int) ($data['sort_order'] ?? 0);
        $isActive = !isset($data['is_active'])
            ? 1
            : ((($data['is_active'] === true || $data['is_active'] === 1 || (string) $data['is_active'] === '1' || (string) $data['is_active'] === 'true')) ? 1 : 0);

        if ($issueId === '' || $titleFa === '' || $summaryFa === '' || $expectedOutputFa === '' || $mentorNameFa === '') {
            throw new InvalidArgumentException('VALIDATION');
        }

        $issueStmt = $this->db->prepare('SELECT id FROM sharaf_issues WHERE id = :id AND is_active = 1 LIMIT 1');
        $issueStmt->execute(['id' => $issueId]);
        if (!$issueStmt->fetchColumn()) {
            throw new InvalidArgumentException('ISSUE_NOT_FOUND');
        }

        if (!in_array($formKind, self::ALLOWED_FORM_KINDS, true)) {
            $formKind = 'assignment';
        }
        if ($badgeLabelFa === '') {
            $badgeLabelFa = 'فعالیت مقدماتی · با بازخورد راهنما';
        }

        $rawApproaches = $data['approaches'] ?? [];
        if (is_string($rawApproaches)) {
            $decoded = json_decode($rawApproaches, true);
            $rawApproaches = is_array($decoded) ? $decoded : [];
        }
        $cleanApproaches = [];
        if (is_array($rawApproaches)) {
            foreach ($rawApproaches as $item) {
                if (!is_array($item)) {
                    continue;
                }
                $t = trim((string) ($item['title'] ?? ''));
                $b = trim((string) ($item['body'] ?? ''));
                if ($t !== '' || $b !== '') {
                    $cleanApproaches[] = [
                        'title' => $t !== '' ? $t : 'رویکرد / محور پیشنهادی',
                        'body' => $b,
                    ];
                }
            }
        }
        if (empty($cleanApproaches)) {
            throw new InvalidArgumentException('APPROACHES_REQUIRED');
        }

        $encodedApproaches = json_encode($cleanApproaches, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
        if ($encodedApproaches === false) {
            throw new InvalidArgumentException('VALIDATION');
        }

        return [
            'issue_id' => $issueId,
            'badge_label_fa' => $badgeLabelFa,
            'title_fa' => $titleFa,
            'summary_fa' => $summaryFa,
            'approaches_json' => $encodedApproaches,
            'expected_output_fa' => $expectedOutputFa,
            'mentor_name_fa' => $mentorNameFa,
            'form_kind' => $formKind,
            'points_reward' => $pointsReward,
            'sort_order' => $sortOrder,
            'is_active' => $isActive,
        ];
    }

    /** @return array<int,array<string,mixed>> */
    private function loadAllTasksIndexed(): array
    {
        $rows = $this->db->query('SELECT id, issue_id, title_fa FROM sharaf_student_tasks ORDER BY sort_order ASC, id ASC')
            ->fetchAll(PDO::FETCH_ASSOC) ?: [];
        $map = [];
        foreach ($rows as $row) {
            $map[(int) $row['id']] = $row;
        }
        return $map;
    }

    /**
     * @param array<string,mixed> $recordRow
     * @param array<string,mixed> $fields
     * @param array<string,int> $claimsByRecordId
     * @param array<string,int> $firstTaskByIssue
     */
    private function resolveTaskIdForRecord(
        array $recordRow,
        array $fields,
        array $claimsByRecordId,
        array $firstTaskByIssue
    ): int {
        $fieldTaskId = (int) ($fields['student_task_id'] ?? 0);
        if ($fieldTaskId > 0) {
            return $fieldTaskId;
        }
        $recId = (string) ($recordRow['id'] ?? '');
        if ($recId !== '' && isset($claimsByRecordId[$recId])) {
            return $claimsByRecordId[$recId];
        }
        $issueId = (string) ($recordRow['issue_id'] ?? '');
        return $firstTaskByIssue[$issueId] ?? 0;
    }

    /** @return array<int,array<string,int>> */
    private function computeSubmissionStatsByTask(): array
    {
        $tasksMap = $this->loadAllTasksIndexed();
        $firstTaskByIssue = [];
        foreach ($tasksMap as $tid => $tRow) {
            $iid = (string) $tRow['issue_id'];
            if (!isset($firstTaskByIssue[$iid])) {
                $firstTaskByIssue[$iid] = $tid;
            }
        }
        $claimsByRecordId = [];
        $claimsRows = $this->db->query(
            'SELECT record_id, task_id FROM sharaf_student_task_claims WHERE record_id IS NOT NULL'
        )->fetchAll(PDO::FETCH_ASSOC) ?: [];
        foreach ($claimsRows as $cl) {
            $claimsByRecordId[(string) $cl['record_id']] = (int) $cl['task_id'];
        }

        $stats = [];
        $recRows = $this->db->query(
            'SELECT id, issue_id, status, fields_data FROM sharaf_records WHERE kind IN ("assignment", "student")'
        )->fetchAll(PDO::FETCH_ASSOC) ?: [];
        foreach ($recRows as $rec) {
            $fields = json_decode((string) ($rec['fields_data'] ?? '{}'), true) ?: [];
            $tid = $this->resolveTaskIdForRecord($rec, $fields, $claimsByRecordId, $firstTaskByIssue);
            if ($tid <= 0) {
                continue;
            }
            if (!isset($stats[$tid])) {
                $stats[$tid] = [
                    'submitted' => 0,
                    'pending_review' => 0,
                    'approved' => 0,
                    'revise_requested' => 0,
                    'draft' => 0,
                ];
            }
            $st = (string) ($rec['status'] ?? 'submitted');
            if ($st === 'draft') {
                $stats[$tid]['draft']++;
                continue;
            }
            $stats[$tid]['submitted']++;
            if ($st === 'submitted' || $st === 'reviewing') {
                $stats[$tid]['pending_review']++;
            } elseif ($st === 'approved' || $st === 'packet_ready') {
                $stats[$tid]['approved']++;
            } elseif ($st === 'revise_requested') {
                $stats[$tid]['revise_requested']++;
            }
        }
        return $stats;
    }
}
