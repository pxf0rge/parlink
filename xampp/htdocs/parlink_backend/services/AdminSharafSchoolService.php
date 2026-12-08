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
 * سرویس مدیریت مأموریت‌های کاوش دانش‌آموزی (کاتالوگ موقعیت‌ها و ارسال‌های مدارس) در پنل ادمین شرف.
 */
final class AdminSharafSchoolService
{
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
     * آمار کلی مأموریت‌های دانش‌آموزی و فهرست مسائل شرف.
     *
     * @return array<string,mixed>
     */
    public function getOverview(): array
    {
        $observationsTotal = (int) $this->db->query(
            'SELECT COUNT(*) FROM sharaf_school_observations'
        )->fetchColumn();
        $observationsActive = (int) $this->db->query(
            'SELECT COUNT(*) FROM sharaf_school_observations WHERE is_active = 1'
        )->fetchColumn();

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
            'SELECT status, COUNT(*) AS cnt FROM sharaf_records WHERE kind = "mission" GROUP BY status'
        );
        foreach ($stmt->fetchAll(PDO::FETCH_ASSOC) ?: [] as $row) {
            $st = (string) ($row['status'] ?? '');
            if (array_key_exists($st, $statusCounts)) {
                $statusCounts[$st] = (int) $row['cnt'];
            }
        }

        $submissionsTotal = $statusCounts['submitted']
            + $statusCounts['reviewing']
            + $statusCounts['revise_requested']
            + $statusCounts['approved']
            + $statusCounts['packet_ready']
            + $statusCounts['archived'];

        $feedbacksCount = (int) $this->db->query(
            'SELECT COUNT(*) FROM sharaf_feedbacks f
             JOIN sharaf_records r ON r.id = f.record_id
             WHERE r.kind = "mission"'
        )->fetchColumn();

        return [
            'observationsTotal' => $observationsTotal,
            'observationsActive' => $observationsActive,
            'submissionsTotal' => $submissionsTotal,
            'pendingReviewCount' => $statusCounts['submitted'] + $statusCounts['reviewing'],
            'reviseRequestedCount' => $statusCounts['revise_requested'],
            'approvedCount' => $statusCounts['approved'] + $statusCounts['packet_ready'],
            'draftCount' => $statusCounts['draft'],
            'feedbacksCount' => $feedbacksCount,
            'issues' => $this->issueModel->getAll(null, null, null, null, null, true),
        ];
    }

    /**
     * فهرست موقعیت‌های کاوش دانش‌آموزی همراه با تعداد مشارکت‌های ثبت‌شده.
     *
     * @param array<string,mixed> $query
     * @return array<string,mixed>
     */
    public function listObservations(array $query): array
    {
        $search = trim((string) ($query['q'] ?? ''));
        $issueId = trim((string) ($query['issue_id'] ?? ''));
        $isActive = $query['is_active'] ?? null;

        $where = ['1=1'];
        $params = [];

        if ($issueId !== '') {
            $where[] = 'o.issue_id = :issue_id';
            $params['issue_id'] = $issueId;
        }
        if ($isActive !== null && $isActive !== '') {
            $where[] = 'o.is_active = :is_active';
            $params['is_active'] = ((string) $isActive === '1' || $isActive === 'true' || $isActive === true) ? 1 : 0;
        }
        if ($search !== '') {
            $where[] = '(o.id LIKE :q1 OR o.title_fa LIKE :q2 OR o.description_fa LIKE :q3)';
            $like = '%' . $search . '%';
            $params['q1'] = $like;
            $params['q2'] = $like;
            $params['q3'] = $like;
        }

        $sqlWhere = implode(' AND ', $where);
        $sql = "SELECT o.*, i.title_fa AS issue_title, i.commission_name
                FROM sharaf_school_observations o
                LEFT JOIN sharaf_issues i ON i.id = o.issue_id
                WHERE {$sqlWhere}
                ORDER BY o.sort_order ASC, o.created_at ASC, o.id ASC";
        $stmt = $this->db->prepare($sql);
        $stmt->execute($params);
        $rows = $stmt->fetchAll(PDO::FETCH_ASSOC) ?: [];

        $usageMap = $this->computeObservationUsageStats();
        $items = [];
        foreach ($rows as $row) {
            $items[] = $this->formatObservationRow($row, $usageMap);
        }

        return [
            'observations' => $items,
            'overview' => $this->getOverview(),
        ];
    }

    /** @return array<string,mixed> */
    public function getObservation(string $id): array
    {
        $stmt = $this->db->prepare(
            'SELECT o.*, i.title_fa AS issue_title, i.commission_name
             FROM sharaf_school_observations o
             LEFT JOIN sharaf_issues i ON i.id = o.issue_id
             WHERE o.id = :id LIMIT 1'
        );
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!$row) {
            throw new RuntimeException('OBSERVATION_NOT_FOUND');
        }
        return $this->formatObservationRow($row, $this->computeObservationUsageStats());
    }

    /**
     * @param array<string,mixed> $data
     * @return array<string,mixed>
     */
    public function createObservation(array $data): array
    {
        $validated = $this->validateObservationPayload($data);

        $customId = trim((string) ($data['id'] ?? ''));
        if ($customId !== '') {
            if (!preg_match('/^[a-z0-9_-]{3,64}$/i', $customId)) {
                throw new InvalidArgumentException('OBSERVATION_VALIDATION');
            }
            $exists = $this->db->prepare('SELECT id FROM sharaf_school_observations WHERE id = :id LIMIT 1');
            $exists->execute(['id' => $customId]);
            if ($exists->fetchColumn()) {
                throw new InvalidArgumentException('OBSERVATION_ID_EXISTS');
            }
            $id = strtolower($customId);
        } else {
            $id = 'obs_' . preg_replace('/[^a-z0-9]/i', '', substr($validated['issue_id'], 0, 8)) . '_' . bin2hex(random_bytes(4));
        }

        $stmt = $this->db->prepare(
            'INSERT INTO sharaf_school_observations (
                id, issue_id, title_fa, description_fa, points_reward, sort_order, is_active
            ) VALUES (
                :id, :issue_id, :title_fa, :description_fa, :points_reward, :sort_order, :is_active
            )'
        );
        $stmt->execute([
            'id' => $id,
            'issue_id' => $validated['issue_id'],
            'title_fa' => $validated['title_fa'],
            'description_fa' => $validated['description_fa'],
            'points_reward' => $validated['points_reward'],
            'sort_order' => $validated['sort_order'],
            'is_active' => $validated['is_active'],
        ]);

        return $this->getObservation($id);
    }

    /**
     * @param array<string,mixed> $data
     * @return array<string,mixed>
     */
    public function updateObservation(string $id, array $data): array
    {
        $existing = $this->getObservation($id);
        $merged = array_merge($existing, $data);
        $validated = $this->validateObservationPayload($merged);

        $stmt = $this->db->prepare(
            'UPDATE sharaf_school_observations SET
                issue_id = :issue_id,
                title_fa = :title_fa,
                description_fa = :description_fa,
                points_reward = :points_reward,
                sort_order = :sort_order,
                is_active = :is_active
             WHERE id = :id'
        );
        $stmt->execute([
            'id' => $id,
            'issue_id' => $validated['issue_id'],
            'title_fa' => $validated['title_fa'],
            'description_fa' => $validated['description_fa'],
            'points_reward' => $validated['points_reward'],
            'sort_order' => $validated['sort_order'],
            'is_active' => $validated['is_active'],
        ]);

        return $this->getObservation($id);
    }

    /**
     * @param array<string,mixed> $data
     * @return array<string,mixed>
     */
    public function toggleObservation(string $id, array $data): array
    {
        $existing = $this->getObservation($id);
        if (array_key_exists('is_active', $data)) {
            $nextActive = ($data['is_active'] === true || $data['is_active'] === 1 || (string) $data['is_active'] === '1' || (string) $data['is_active'] === 'true') ? 1 : 0;
        } else {
            $nextActive = $existing['is_active'] ? 0 : 1;
        }

        $this->db->prepare('UPDATE sharaf_school_observations SET is_active = :active WHERE id = :id')
            ->execute(['active' => $nextActive, 'id' => $id]);

        return $this->getObservation($id);
    }

    public function deleteObservation(string $id, bool $force = false): void
    {
        $existing = $this->getObservation($id);
        $usage = (int) ($existing['usage_count'] ?? 0);
        if ($usage > 0 && !$force) {
            throw new RuntimeException('OBSERVATION_HAS_SUBMISSIONS');
        }

        $this->db->prepare('DELETE FROM sharaf_school_observations WHERE id = :id')
            ->execute(['id' => $id]);
    }

    /**
     * فهرست ایده‌ها و مأموریت‌های دانش‌آموزی (kind = 'mission').
     *
     * @param array<string,mixed> $query
     * @return array<string,mixed>
     */
    public function listMissionSubmissions(array $query): array
    {
        $page = max(1, (int) ($query['page'] ?? 1));
        $perPage = min(100, max(1, (int) ($query['perPage'] ?? 20)));
        $issueId = trim((string) ($query['issue_id'] ?? ''));
        $status = trim((string) ($query['status'] ?? ''));
        $obsFilter = trim((string) ($query['observation'] ?? ''));
        $search = trim((string) ($query['q'] ?? ''));

        $where = ['r.kind = "mission"'];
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
            $where[] = '(r.title LIKE :q1 OR r.fields_data LIKE :q2 OR u.full_name LIKE :q3 OR u.phone LIKE :q4 OR COALESCE(u.organization, "") LIKE :q5 OR r.id LIKE :q6)';
            $like = '%' . $search . '%';
            $params['q1'] = $like;
            $params['q2'] = $like;
            $params['q3'] = $like;
            $params['q4'] = $like;
            $params['q5'] = $like;
            $params['q6'] = $like;
        }

        $sqlWhere = implode(' AND ', $where);
        $stmt = $this->db->prepare(
            "SELECT r.*, u.full_name AS student_name, u.phone AS student_phone,
                    u.role_id AS student_role, u.organization AS student_org,
                    u.impact_score AS student_impact_score,
                    i.title_fa AS issue_title, i.commission_name,
                    (SELECT COUNT(*) FROM sharaf_feedbacks f WHERE f.record_id = r.id) AS feedbacks_count
             FROM sharaf_records r
             JOIN sharaf_users u ON u.id = r.user_id
             LEFT JOIN sharaf_issues i ON i.id = r.issue_id
             WHERE {$sqlWhere}
             ORDER BY FIELD(r.status, 'submitted', 'reviewing', 'revise_requested', 'approved', 'packet_ready', 'draft', 'archived'), r.updated_at DESC"
        );
        $stmt->execute($params);
        $rows = $stmt->fetchAll(PDO::FETCH_ASSOC) ?: [];

        $filtered = [];
        foreach ($rows as $row) {
            $fields = $this->decodeJson((string) ($row['fields_data'] ?? ''));
            $obsChoice = trim((string) ($fields['observation_choice'] ?? ''));
            if ($obsFilter !== '' && $obsChoice !== $obsFilter) {
                continue;
            }
            $ideaText = trim((string) ($fields['idea_text'] ?? ''));
            $stage = $obsChoice !== '' ? ($ideaText !== '' ? 3 : 2) : 1;

            $filtered[] = [
                'id' => (string) $row['id'],
                'user_id' => (int) $row['user_id'],
                'student_name' => (string) ($row['student_name'] ?? 'دانش‌آموز پژوهشگر'),
                'student_phone' => (string) ($row['student_phone'] ?? ''),
                'student_role' => (string) ($row['student_role'] ?? 'school'),
                'student_org' => (string) ($row['student_org'] ?? ''),
                'student_impact_score' => (int) ($row['student_impact_score'] ?? 0),
                'is_school_privacy_protected' => ((string) ($row['student_role'] ?? '')) === 'school',
                'issue_id' => (string) $row['issue_id'],
                'issue_title' => (string) ($row['issue_title'] ?? $row['issue_id']),
                'commission_name' => (string) ($row['commission_name'] ?? ''),
                'title' => (string) $row['title'],
                'observation_choice' => $obsChoice,
                'idea_text' => $ideaText,
                'stage' => $stage,
                'version' => (int) ($row['version'] ?? 1),
                'status' => (string) $row['status'],
                'feedbacks_count' => (int) ($row['feedbacks_count'] ?? 0),
                'created_at' => (string) $row['created_at'],
                'updated_at' => (string) $row['updated_at'],
            ];
        }

        $total = count($filtered);
        $totalPages = max(1, (int) ceil($total / $perPage));
        $page = min($page, $totalPages);
        $slice = array_slice($filtered, ($page - 1) * $perPage, $perPage);

        return [
            'items' => $slice,
            'page' => $page,
            'perPage' => $perPage,
            'total' => $total,
            'totalPages' => $totalPages,
            'overview' => $this->getOverview(),
        ];
    }

    /** @return array<string,mixed> */
    public function getMissionSubmissionDetail(string $recordId): array
    {
        $stmt = $this->db->prepare(
            'SELECT r.*, u.full_name AS student_name, u.phone AS student_phone,
                    u.role_id AS student_role, u.organization AS student_org,
                    u.job_title AS student_job, u.focus_area AS student_focus,
                    u.impact_score AS student_impact_score,
                    i.title_fa AS issue_title, i.commission_name
             FROM sharaf_records r
             JOIN sharaf_users u ON u.id = r.user_id
             LEFT JOIN sharaf_issues i ON i.id = r.issue_id
             WHERE r.id = :id AND r.kind = "mission"
             LIMIT 1'
        );
        $stmt->execute(['id' => $recordId]);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!$row) {
            throw new RuntimeException('MISSION_SUBMISSION_NOT_FOUND');
        }

        $fields = $this->decodeJson((string) ($row['fields_data'] ?? ''));
        $obsChoice = trim((string) ($fields['observation_choice'] ?? ''));
        $ideaText = trim((string) ($fields['idea_text'] ?? ''));
        $stage = $obsChoice !== '' ? ($ideaText !== '' ? 3 : 2) : 1;

        return [
            'record' => [
                'id' => (string) $row['id'],
                'user_id' => (int) $row['user_id'],
                'student_name' => (string) ($row['student_name'] ?? 'دانش‌آموز پژوهشگر'),
                'student_phone' => (string) ($row['student_phone'] ?? ''),
                'student_role' => (string) ($row['student_role'] ?? 'school'),
                'student_org' => (string) ($row['student_org'] ?? ''),
                'student_job' => (string) ($row['student_job'] ?? ''),
                'student_focus' => (string) ($row['student_focus'] ?? ''),
                'student_impact_score' => (int) ($row['student_impact_score'] ?? 0),
                'is_school_privacy_protected' => ((string) ($row['student_role'] ?? '')) === 'school',
                'issue_id' => (string) $row['issue_id'],
                'issue_title' => (string) ($row['issue_title'] ?? $row['issue_id']),
                'commission_name' => (string) ($row['commission_name'] ?? ''),
                'kind' => (string) $row['kind'],
                'title' => (string) $row['title'],
                'observation_choice' => $obsChoice,
                'idea_text' => $ideaText,
                'stage' => $stage,
                'version' => (int) ($row['version'] ?? 1),
                'status' => (string) $row['status'],
                'visibility' => (string) $row['visibility'],
                'fields_data' => $fields,
                'created_at' => (string) $row['created_at'],
                'updated_at' => (string) $row['updated_at'],
            ],
            'versions' => $this->recordModel->getVersions($recordId),
            'feedbacks' => $this->feedbackModel->getByRecord($recordId),
        ];
    }

    /**
     * ثبت بازخورد مربی یا نتیجه داوری مأموریت دانش‌آموزی.
     *
     * @param array<string,mixed> $adminUser
     * @param array<string,mixed> $data
     * @return array<string,mixed>
     */
    public function reviewMissionSubmission(array $adminUser, string $recordId, array $data): array
    {
        $record = $this->recordModel->findById($recordId);
        if (!$record || (string) $record['kind'] !== 'mission') {
            throw new RuntimeException('MISSION_SUBMISSION_NOT_FOUND');
        }

        $decision = trim((string) ($data['decision'] ?? ''));
        $feedbackText = trim((string) ($data['feedback_text'] ?? ''));

        if ($decision === 'comment') {
            if ($feedbackText === '') {
                throw new InvalidArgumentException('FEEDBACK_REQUIRED');
            }
            $this->feedbackModel->addFeedback($recordId, null, 'admin', 'comment', $feedbackText);
            return [
                'success' => true,
                'message' => 'یادداشت و بازخورد مربی برای دانش‌آموز ثبت شد.',
                'record_id' => $recordId,
                'new_status' => (string) $record['status'],
            ];
        }

        if ((string) $record['status'] === 'draft') {
            throw new RuntimeException('DRAFT_CANNOT_BE_REVIEWED');
        }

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
                    'message' => 'وضعیت مأموریت به «در حال بررسی» تغییر یافت.',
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

    public function deleteMissionSubmission(string $recordId): void
    {
        $record = $this->recordModel->findById($recordId);
        if (!$record || (string) $record['kind'] !== 'mission') {
            throw new RuntimeException('MISSION_SUBMISSION_NOT_FOUND');
        }
        $this->db->prepare('DELETE FROM sharaf_records WHERE id = :id')->execute(['id' => $recordId]);
    }

    /**
     * @param array<string,mixed> $data
     * @return array<string,mixed>
     */
    private function validateObservationPayload(array $data): array
    {
        $issueId = trim((string) ($data['issue_id'] ?? ''));
        $titleFa = trim((string) ($data['title_fa'] ?? ($data['title'] ?? '')));
        $descriptionFa = trim((string) ($data['description_fa'] ?? ($data['description'] ?? '')));
        $pointsReward = max(0, min(500, (int) ($data['points_reward'] ?? 10)));
        $sortOrder = (int) ($data['sort_order'] ?? 0);
        $isActive = !isset($data['is_active'])
            ? 1
            : (($data['is_active'] === true || $data['is_active'] === 1 || (string) $data['is_active'] === '1' || (string) $data['is_active'] === 'true') ? 1 : 0);

        if ($issueId === '' || $titleFa === '' || $descriptionFa === '') {
            throw new InvalidArgumentException('OBSERVATION_VALIDATION');
        }

        if (!$this->issueModel->findById($issueId, null, null, true)) {
            throw new InvalidArgumentException('ISSUE_NOT_FOUND');
        }

        return [
            'issue_id' => $issueId,
            'title_fa' => $titleFa,
            'description_fa' => $descriptionFa,
            'points_reward' => $pointsReward,
            'sort_order' => $sortOrder,
            'is_active' => $isActive,
        ];
    }

    /** @return array<string,array<string,int>> */
    private function computeObservationUsageStats(): array
    {
        $stmt = $this->db->query('SELECT status, fields_data FROM sharaf_records WHERE kind = "mission"');
        $map = [];
        foreach ($stmt->fetchAll(PDO::FETCH_ASSOC) ?: [] as $row) {
            $fields = $this->decodeJson((string) ($row['fields_data'] ?? ''));
            $obs = trim((string) ($fields['observation_choice'] ?? ''));
            if ($obs === '') {
                continue;
            }
            if (!isset($map[$obs])) {
                $map[$obs] = ['usage' => 0, 'submitted' => 0, 'approved' => 0];
            }
            $map[$obs]['usage']++;
            $st = (string) ($row['status'] ?? '');
            if ($st !== 'draft') {
                $map[$obs]['submitted']++;
            }
            if (in_array($st, ['approved', 'packet_ready'], true)) {
                $map[$obs]['approved']++;
            }
        }
        return $map;
    }

    /**
     * @param array<string,mixed> $row
     * @param array<string,array<string,int>> $usageMap
     * @return array<string,mixed>
     */
    private function formatObservationRow(array $row, array $usageMap): array
    {
        $titleFa = (string) $row['title_fa'];
        $stats = $usageMap[$titleFa] ?? ['usage' => 0, 'submitted' => 0, 'approved' => 0];
        return [
            'id' => (string) $row['id'],
            'issue_id' => (string) $row['issue_id'],
            'issue_title' => (string) ($row['issue_title'] ?? $row['issue_id']),
            'commission_name' => (string) ($row['commission_name'] ?? ''),
            'title_fa' => $titleFa,
            'description_fa' => (string) $row['description_fa'],
            'points_reward' => (int) ($row['points_reward'] ?? 10),
            'sort_order' => (int) ($row['sort_order'] ?? 0),
            'is_active' => ((int) ($row['is_active'] ?? 1)) === 1,
            'usage_count' => $stats['usage'],
            'submitted_count' => $stats['submitted'],
            'approved_count' => $stats['approved'],
            'created_at' => (string) ($row['created_at'] ?? ''),
        ];
    }

    /** @return array<string,mixed> */
    private function decodeJson(string $json): array
    {
        if ($json === '') {
            return [];
        }
        $decoded = json_decode($json, true);
        return is_array($decoded) ? $decoded : [];
    }
}
