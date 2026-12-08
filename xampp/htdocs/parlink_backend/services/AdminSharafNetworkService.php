<?php

declare(strict_types=1);

namespace Parlink\Services;

use InvalidArgumentException;
use PDO;
use RuntimeException;
use Parlink\Models\SharafFeedback;
use Parlink\Models\SharafIssue;
use Parlink\Models\SharafRecord;
use Parlink\Models\SharafRole;

/**
 * سرویس مدیریت دعوت‌نامه‌های همکاری و ارسال‌های تخصصی شبکه شرف (پژوهش، پایلوت، تجربه، گزارش میدانی، پرسش رسانه‌ای و درخواست حمایت/شتاب‌دهی).
 */
final class AdminSharafNetworkService
{
    private readonly SharafIssue $issueModel;
    private readonly SharafRecord $recordModel;
    private readonly SharafFeedback $feedbackModel;
    private readonly SharafRole $roleModel;
    private readonly SharafReviewService $reviewService;

    public function __construct(private readonly PDO $db)
    {
        $this->issueModel = new SharafIssue($this->db);
        $this->recordModel = new SharafRecord($this->db);
        $this->feedbackModel = new SharafFeedback($this->db);
        $this->roleModel = new SharafRole($this->db);
        $this->reviewService = new SharafReviewService($this->db);
    }

    /**
     * @param array<string,mixed> $query
     * @return array<string,mixed>
     */
    public function listInvitations(array $query): array
    {
        $search = trim((string) ($query['q'] ?? ''));
        $issueId = trim((string) ($query['issue_id'] ?? ''));
        $roleId = trim((string) ($query['target_role_id'] ?? ''));
        $status = trim((string) ($query['status'] ?? ''));

        $where = ['1=1'];
        $params = [];

        if ($issueId !== '') {
            $where[] = 'inv.issue_id = :issue_id';
            $params['issue_id'] = $issueId;
        }
        if ($roleId !== '') {
            $where[] = 'inv.target_role_id = :role_id';
            $params['role_id'] = $roleId;
        }
        if ($status !== '') {
            $where[] = 'inv.status = :status';
            $params['status'] = $status;
        }
        if ($search !== '') {
            $where[] = '(inv.title_fa LIKE :q1 OR inv.task_description_fa LIKE :q2 OR inv.required_skills LIKE :q3)';
            $like = '%' . $search . '%';
            $params['q1'] = $like;
            $params['q2'] = $like;
            $params['q3'] = $like;
        }

        $sqlWhere = implode(' AND ', $where);
        $sql = "SELECT inv.*, i.title_fa AS issue_title, i.commission_name, r.title_fa AS role_title_fa,
                       (SELECT COUNT(*) FROM sharaf_collaborations c WHERE c.issue_id = inv.issue_id AND c.join_status = 'accepted') AS accepted_count,
                       (SELECT COUNT(*) FROM sharaf_collaborations c WHERE c.issue_id = inv.issue_id AND c.join_status = 'pending') AS pending_count
                FROM sharaf_invitations inv
                LEFT JOIN sharaf_issues i ON i.id = inv.issue_id
                LEFT JOIN sharaf_roles r ON r.id = inv.target_role_id
                WHERE {$sqlWhere}
                ORDER BY FIELD(inv.status, 'open', 'closed'), inv.id DESC";
        $stmt = $this->db->prepare($sql);
        $stmt->execute($params);
        $rows = $stmt->fetchAll(PDO::FETCH_ASSOC) ?: [];

        foreach ($rows as &$row) {
            $row['id'] = (int) $row['id'];
            $row['accepted_count'] = (int) ($row['accepted_count'] ?? 0);
            $row['pending_count'] = (int) ($row['pending_count'] ?? 0);
        }
        unset($row);

        $totalCount = (int) $this->db->query('SELECT COUNT(*) FROM sharaf_invitations')->fetchColumn();
        $openCount = (int) $this->db->query('SELECT COUNT(*) FROM sharaf_invitations WHERE status = "open"')->fetchColumn();
        $acceptedTotal = (int) $this->db->query('SELECT COUNT(*) FROM sharaf_collaborations WHERE join_status = "accepted"')->fetchColumn();

        return [
            'invitations' => $rows,
            'overview' => [
                'total' => $totalCount,
                'open' => $openCount,
                'closed' => max(0, $totalCount - $openCount),
                'acceptedTotal' => $acceptedTotal,
            ],
            'issues' => $this->issueModel->getAll(null, null, null, null, null, true),
            'roles' => $this->roleModel->getAll(),
        ];
    }

    /**
     * @param array<string,mixed> $data
     * @return array<string,mixed>
     */
    public function createInvitation(array $data): array
    {
        $validated = $this->validateInvitationPayload($data);
        $stmt = $this->db->prepare(
            'INSERT INTO sharaf_invitations (issue_id, target_role_id, title_fa, task_description_fa, required_skills, status)
             VALUES (:issue_id, :target_role_id, :title_fa, :task_description_fa, :required_skills, :status)'
        );
        $stmt->execute($validated);
        return $this->getInvitation((int) $this->db->lastInsertId());
    }

    /**
     * @param array<string,mixed> $data
     * @return array<string,mixed>
     */
    public function updateInvitation(int $id, array $data): array
    {
        $existing = $this->getInvitation($id);
        $merged = array_merge($existing, $data);
        $validated = $this->validateInvitationPayload($merged);
        $validated['id'] = $id;

        $this->db->prepare(
            'UPDATE sharaf_invitations SET
                issue_id = :issue_id,
                target_role_id = :target_role_id,
                title_fa = :title_fa,
                task_description_fa = :task_description_fa,
                required_skills = :required_skills,
                status = :status
             WHERE id = :id'
        )->execute($validated);

        return $this->getInvitation($id);
    }

    /** @return array<string,mixed> */
    public function toggleInvitationStatus(int $id, array $data): array
    {
        $existing = $this->getInvitation($id);
        $next = trim((string) ($data['status'] ?? ''));
        if (!in_array($next, ['open', 'closed'], true)) {
            $next = ($existing['status'] === 'open') ? 'closed' : 'open';
        }
        $this->db->prepare('UPDATE sharaf_invitations SET status = :st WHERE id = :id')
            ->execute(['st' => $next, 'id' => $id]);
        return $this->getInvitation($id);
    }

    public function deleteInvitation(int $id): void
    {
        $this->getInvitation($id);
        $this->db->prepare('DELETE FROM sharaf_invitations WHERE id = :id')->execute(['id' => $id]);
    }

    /** @return array<string,mixed> */
    public function getInvitation(int $id): array
    {
        $stmt = $this->db->prepare(
            'SELECT inv.*, i.title_fa AS issue_title, r.title_fa AS role_title_fa
             FROM sharaf_invitations inv
             LEFT JOIN sharaf_issues i ON i.id = inv.issue_id
             LEFT JOIN sharaf_roles r ON r.id = inv.target_role_id
             WHERE inv.id = :id LIMIT 1'
        );
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!$row) {
            throw new RuntimeException('INVITATION_NOT_FOUND');
        }
        $row['id'] = (int) $row['id'];
        return $row;
    }

    /**
     * فهرست ارسال‌ها و درخواست‌های همکاری/شتاب‌دهی شبکه شرف
     *
     * @param array<string,mixed> $query
     * @return array<string,mixed>
     */
    public function listSubmissions(array $query): array
    {
        $search = trim((string) ($query['q'] ?? ''));
        $kind = trim((string) ($query['kind'] ?? ''));
        $status = trim((string) ($query['status'] ?? ''));
        $issueId = trim((string) ($query['issue_id'] ?? ''));
        $page = max(1, (int) ($query['page'] ?? 1));
        $perPage = max(1, min(100, (int) ($query['perPage'] ?? 20)));

        $where = ['1=1'];
        $params = [];

        if ($kind !== '') {
            $where[] = 'r.kind = :kind';
            $params['kind'] = $kind;
        }
        if ($status !== '') {
            $where[] = 'r.status = :status';
            $params['status'] = $status;
        }
        if ($issueId !== '') {
            $where[] = 'r.issue_id = :issue_id';
            $params['issue_id'] = $issueId;
        }
        if ($search !== '') {
            $where[] = '(r.title LIKE :q1 OR u.full_name LIKE :q2 OR u.phone LIKE :q3 OR CAST(r.fields_data AS CHAR) LIKE :q4)';
            $like = '%' . $search . '%';
            $params['q1'] = $like;
            $params['q2'] = $like;
            $params['q3'] = $like;
            $params['q4'] = $like;
        }

        $sqlWhere = implode(' AND ', $where);
        $sql = "SELECT r.*, u.full_name AS author_name, u.phone AS author_phone, u.role_id AS author_role,
                       u.organization AS author_org, i.title_fa AS issue_title, i.commission_name,
                       (SELECT COUNT(*) FROM sharaf_feedbacks f WHERE f.record_id = r.id) AS feedback_count
                FROM sharaf_records r
                JOIN sharaf_users u ON u.id = r.user_id
                LEFT JOIN sharaf_issues i ON i.id = r.issue_id
                WHERE {$sqlWhere}
                ORDER BY FIELD(r.status, 'submitted', 'reviewing', 'revise_requested', 'approved', 'packet_ready', 'draft', 'archived'), r.updated_at DESC";
        $stmt = $this->db->prepare($sql);
        $stmt->execute($params);
        $all = $stmt->fetchAll(PDO::FETCH_ASSOC) ?: [];

        $total = count($all);
        $totalPages = max(1, (int) ceil($total / $perPage));
        $page = min($page, $totalPages);
        $slice = array_slice($all, ($page - 1) * $perPage, $perPage);

        $items = [];
        foreach ($slice as $row) {
            $fields = json_decode((string) ($row['fields_data'] ?? '{}'), true) ?: [];
            $items[] = [
                'id' => (string) $row['id'],
                'user_id' => (int) $row['user_id'],
                'author_name' => (string) ($row['author_name'] ?: 'عضو شبکه'),
                'author_phone' => (string) ($row['author_phone'] ?? ''),
                'author_role' => (string) ($row['author_role'] ?? ''),
                'author_org' => (string) ($row['author_org'] ?? ''),
                'issue_id' => (string) $row['issue_id'],
                'issue_title' => (string) ($row['issue_title'] ?? $row['issue_id']),
                'kind' => (string) $row['kind'],
                'title' => (string) $row['title'],
                'version' => (int) $row['version'],
                'status' => (string) $row['status'],
                'visibility' => (string) $row['visibility'],
                'has_attachment' => !empty($fields['attachment_url']),
                'attachment_name' => $fields['attachment_name'] ?? null,
                'feedback_count' => (int) ($row['feedback_count'] ?? 0),
                'created_at' => (string) $row['created_at'],
                'updated_at' => (string) $row['updated_at'],
            ];
        }

        $pendingCount = (int) $this->db->query('SELECT COUNT(*) FROM sharaf_records WHERE status IN ("submitted", "reviewing")')->fetchColumn();
        $supportCount = (int) $this->db->query('SELECT COUNT(*) FROM sharaf_records WHERE kind = "support" AND status != "draft"')->fetchColumn();
        $approvedCount = (int) $this->db->query('SELECT COUNT(*) FROM sharaf_records WHERE status IN ("approved", "packet_ready")')->fetchColumn();
        $allTotal = (int) $this->db->query('SELECT COUNT(*) FROM sharaf_records')->fetchColumn();

        return [
            'items' => $items,
            'page' => $page,
            'perPage' => $perPage,
            'total' => $total,
            'totalPages' => $totalPages,
            'overview' => [
                'total' => $allTotal,
                'pending' => $pendingCount,
                'support' => $supportCount,
                'approved' => $approvedCount,
            ],
            'issues' => $this->issueModel->getAll(null, null, null, null, null, true),
        ];
    }

    /** @return array<string,mixed> */
    public function getSubmissionDetail(string $recordId): array
    {
        $record = $this->recordModel->findById($recordId);
        if (!$record) {
            throw new RuntimeException('SUBMISSION_NOT_FOUND');
        }
        $fields = (array) ($record['fields_data'] ?? []);
        $record['attachment_url'] = $fields['attachment_url'] ?? null;
        $record['attachment_name'] = $fields['attachment_name'] ?? null;
        $record['attachment_size'] = isset($fields['attachment_size']) ? (int) $fields['attachment_size'] : null;

        return [
            'record' => $record,
            'versions' => $this->recordModel->getVersions($recordId),
            'feedbacks' => $this->feedbackModel->getByRecord($recordId),
        ];
    }

    /**
     * @param array<string,mixed> $adminUser
     * @param array<string,mixed> $data
     * @return array<string,mixed>
     */
    public function reviewSubmission(array $adminUser, string $recordId, array $data): array
    {
        $record = $this->recordModel->findById($recordId);
        if (!$record) {
            throw new RuntimeException('SUBMISSION_NOT_FOUND');
        }
        if ((string) $record['status'] === 'draft') {
            throw new RuntimeException('DRAFT_CANNOT_BE_REVIEWED');
        }

        $decision = trim((string) ($data['decision'] ?? ''));
        $feedbackText = trim((string) ($data['feedback_text'] ?? ''));

        if ($decision === 'reviewing' || $decision === 'archived') {
            $this->db->beginTransaction();
            try {
                if ($feedbackText !== '') {
                    $this->feedbackModel->addFeedback($recordId, null, 'admin', 'comment', $feedbackText);
                }
                $this->recordModel->setStatus($recordId, $decision);
                $this->db->commit();
                return [
                    'success' => true,
                    'message' => $decision === 'reviewing'
                        ? 'وضعیت ارسال به «در حال بررسی» تغییر یافت.'
                        : 'مورد در سوابق شبکه بایگانی شد.',
                    'record_id' => $recordId,
                    'new_status' => $decision,
                ];
            } catch (\Throwable $e) {
                $this->db->rollBack();
                throw $e;
            }
        }

        if ($feedbackText === '' && $decision === 'approved') {
            $feedbackText = 'پیشنهاد / گزارش شما توسط دبیرخانه شرف تأیید شد.';
        }

        return $this->reviewService->reviewAction([
            'id' => null,
            'role_id' => 'admin',
            'is_coordinator' => true,
        ], $recordId, [
            'decision' => $decision,
            'feedback_text' => $feedbackText,
        ]);
    }

    public function deleteSubmission(string $recordId): void
    {
        $record = $this->recordModel->findById($recordId);
        if (!$record) {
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
    private function validateInvitationPayload(array $data): array
    {
        $issueId = trim((string) ($data['issue_id'] ?? ''));
        $targetRoleId = trim((string) ($data['target_role_id'] ?? ''));
        $titleFa = trim((string) ($data['title_fa'] ?? ''));
        $taskDescFa = trim((string) ($data['task_description_fa'] ?? ''));
        $requiredSkills = trim((string) ($data['required_skills'] ?? ''));
        $status = trim((string) ($data['status'] ?? 'open'));

        if ($issueId === '' || $targetRoleId === '' || $titleFa === '' || $taskDescFa === '') {
            throw new InvalidArgumentException('INVITATION_VALIDATION');
        }
        if (!$this->issueModel->findById($issueId, null, null, true)) {
            throw new InvalidArgumentException('ISSUE_NOT_FOUND');
        }
        if (!$this->roleModel->exists($targetRoleId)) {
            throw new InvalidArgumentException('ROLE_NOT_FOUND');
        }
        if (!in_array($status, ['open', 'closed'], true)) {
            $status = 'open';
        }

        return [
            'issue_id' => $issueId,
            'target_role_id' => $targetRoleId,
            'title_fa' => $titleFa,
            'task_description_fa' => $taskDescFa,
            'required_skills' => $requiredSkills,
            'status' => $status,
        ];
    }
}
