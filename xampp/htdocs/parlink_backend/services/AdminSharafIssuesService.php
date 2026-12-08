<?php

declare(strict_types=1);

namespace Parlink\Services;

use InvalidArgumentException;
use PDO;
use RuntimeException;
use Parlink\Models\SharafFeedback;
use Parlink\Models\SharafIssue;
use Parlink\Models\SharafRecord;
use Parlink\Models\SharafUser;

/**
 * سرویس مدیریت مسائل راهبردی، کارگروه‌ها، اعلام آمادگی‌ها و پیشنهادهای مسئله جدید در پنل ادمین شرف.
 */
final class AdminSharafIssuesService
{
    private readonly SharafIssue $issueModel;
    private readonly SharafRecord $recordModel;
    private readonly SharafFeedback $feedbackModel;
    private readonly SharafUser $userModel;
    private readonly SharafReviewService $reviewService;

    public function __construct(private readonly PDO $db)
    {
        $this->issueModel = new SharafIssue($this->db);
        $this->recordModel = new SharafRecord($this->db);
        $this->feedbackModel = new SharafFeedback($this->db);
        $this->userModel = new SharafUser($this->db);
        $this->reviewService = new SharafReviewService($this->db);
    }

    /** @return array<string,mixed> */
    public function getOverview(): array
    {
        $issuesTotal = (int) $this->db->query('SELECT COUNT(*) FROM sharaf_issues')->fetchColumn();
        $issuesActive = (int) $this->db->query('SELECT COUNT(*) FROM sharaf_issues WHERE is_active = 1')->fetchColumn();
        $workgroupsActive = (int) $this->db->query('SELECT COUNT(*) FROM sharaf_workgroups WHERE status = "active"')->fetchColumn();
        $pendingCollabs = (int) $this->db->query('SELECT COUNT(*) FROM sharaf_collaborations WHERE join_status = "pending"')->fetchColumn();
        $proposalsPending = (int) $this->db->query(
            'SELECT COUNT(*) FROM sharaf_records WHERE kind = "issue" AND status IN ("submitted", "reviewing", "revise_requested")'
        )->fetchColumn();

        return [
            'issuesTotal' => $issuesTotal,
            'issuesActive' => $issuesActive,
            'workgroupsActive' => $workgroupsActive,
            'pendingCollaborators' => $pendingCollabs,
            'proposalsPending' => $proposalsPending,
            'categories' => $this->issueModel->getCategories(false),
        ];
    }

    /**
     * @param array<string,mixed> $query
     * @return array<string,mixed>
     */
    public function listIssues(array $query): array
    {
        $search = trim((string) ($query['q'] ?? ''));
        $priority = trim((string) ($query['priority_level'] ?? ($query['priority'] ?? '')));
        $category = trim((string) ($query['category'] ?? ''));
        $isActiveFilter = $query['is_active'] ?? null;

        $issues = $this->issueModel->getAll(
            $priority !== '' ? $priority : null,
            $search !== '' ? $search : null,
            $category !== '' ? $category : null,
            null,
            null,
            true
        );

        if ($isActiveFilter !== null && $isActiveFilter !== '') {
            $wantActive = ((string) $isActiveFilter === '1' || $isActiveFilter === 'true');
            $issues = array_values(array_filter(
                $issues,
                static fn (array $item): bool => (bool) ($item['is_active'] ?? false) === $wantActive
            ));
        }

        // Attach pending collaborators count per issue
        $pendingStmt = $this->db->query(
            'SELECT issue_id, COUNT(*) AS cnt FROM sharaf_collaborations WHERE join_status = "pending" GROUP BY issue_id'
        );
        $pendingByIssue = [];
        foreach ($pendingStmt->fetchAll(PDO::FETCH_ASSOC) ?: [] as $row) {
            $pendingByIssue[(string) $row['issue_id']] = (int) $row['cnt'];
        }
        foreach ($issues as &$iss) {
            $iid = (string) $iss['id'];
            $iss['pending_collaborators_count'] = $pendingByIssue[$iid] ?? 0;
        }
        unset($iss);

        return [
            'issues' => $issues,
            'overview' => $this->getOverview(),
        ];
    }

    /** @return array<string,mixed> */
    public function getIssueDetail(string $id): array
    {
        $issue = $this->issueModel->findById($id, null, null, true);
        if (!$issue) {
            throw new RuntimeException('ISSUE_NOT_FOUND');
        }

        $wgStmt = $this->db->prepare('SELECT * FROM sharaf_workgroups WHERE issue_id = :id ORDER BY id ASC');
        $wgStmt->execute(['id' => $id]);
        $workgroups = $wgStmt->fetchAll(PDO::FETCH_ASSOC) ?: [];

        $invStmt = $this->db->prepare('SELECT * FROM sharaf_invitations WHERE issue_id = :id ORDER BY id DESC');
        $invStmt->execute(['id' => $id]);
        $invitations = $invStmt->fetchAll(PDO::FETCH_ASSOC) ?: [];

        $colStmt = $this->db->prepare(
            'SELECT c.*, u.full_name, u.phone, u.role_id, u.organization, u.job_title, u.focus_area
             FROM sharaf_collaborations c
             JOIN sharaf_users u ON u.id = c.user_id
             WHERE c.issue_id = :id AND c.join_status != "none"
             ORDER BY CASE c.join_status WHEN "pending" THEN 1 WHEN "accepted" THEN 2 ELSE 3 END, c.updated_at DESC'
        );
        $colStmt->execute(['id' => $id]);
        $collaborators = $colStmt->fetchAll(PDO::FETCH_ASSOC) ?: [];

        return [
            'issue' => $issue,
            'workgroups' => $workgroups,
            'invitations' => $invitations,
            'collaborators' => $collaborators,
        ];
    }

    /**
     * @param array<string,mixed> $data
     * @return array<string,mixed>
     */
    public function createIssue(array $data): array
    {
        $validated = $this->validateIssuePayload($data, null);
        $dupCheck = $this->db->prepare('SELECT 1 FROM sharaf_issues WHERE id = :id LIMIT 1');
        $dupCheck->execute(['id' => $validated['id']]);
        if ($dupCheck->fetchColumn()) {
            throw new InvalidArgumentException('ISSUE_ID_EXISTS');
        }

        $stmt = $this->db->prepare(
            'INSERT INTO sharaf_issues (
                id, title_fa, subtitle_fa, summary_fa, commission_name, description_fa,
                expected_output_fa, owner_name_fa, visibility_note_fa, timeframe_fa,
                skills_json, role_reasons_json, priority_level, icon, is_active, sort_order
            ) VALUES (
                :id, :title_fa, :subtitle_fa, :summary_fa, :commission_name, :description_fa,
                :expected_output_fa, :owner_name_fa, :visibility_note_fa, :timeframe_fa,
                :skills_json, :role_reasons_json, :priority_level, :icon, :is_active, :sort_order
            )'
        );
        $stmt->execute($validated);

        return $this->issueModel->findById($validated['id'], null, null, true) ?? [];
    }

    /**
     * @param array<string,mixed> $data
     * @return array<string,mixed>
     */
    public function updateIssue(string $id, array $data): array
    {
        $existing = $this->issueModel->findById($id, null, null, true);
        if (!$existing) {
            throw new RuntimeException('ISSUE_NOT_FOUND');
        }
        $merged = array_merge($existing, $data);
        $validated = $this->validateIssuePayload($merged, $id);

        $stmt = $this->db->prepare(
            'UPDATE sharaf_issues SET
                title_fa = :title_fa,
                subtitle_fa = :subtitle_fa,
                summary_fa = :summary_fa,
                commission_name = :commission_name,
                description_fa = :description_fa,
                expected_output_fa = :expected_output_fa,
                owner_name_fa = :owner_name_fa,
                visibility_note_fa = :visibility_note_fa,
                timeframe_fa = :timeframe_fa,
                skills_json = :skills_json,
                role_reasons_json = :role_reasons_json,
                priority_level = :priority_level,
                icon = :icon,
                is_active = :is_active,
                sort_order = :sort_order
             WHERE id = :id'
        );
        $stmt->execute($validated);

        return $this->issueModel->findById($id, null, null, true) ?? [];
    }

    /** @return array<string,mixed> */
    public function toggleIssue(string $id, array $data): array
    {
        $existing = $this->issueModel->findById($id, null, null, true);
        if (!$existing) {
            throw new RuntimeException('ISSUE_NOT_FOUND');
        }
        if (array_key_exists('is_active', $data)) {
            $nextActive = ((string) $data['is_active'] === '1' || $data['is_active'] === true || $data['is_active'] === 1) ? 1 : 0;
        } else {
            $nextActive = $existing['is_active'] ? 0 : 1;
        }
        $this->db->prepare('UPDATE sharaf_issues SET is_active = :active WHERE id = :id')
            ->execute(['active' => $nextActive, 'id' => $id]);

        return $this->issueModel->findById($id, null, null, true) ?? [];
    }

    public function deleteIssue(string $id, bool $force = false): void
    {
        $existing = $this->issueModel->findById($id, null, null, true);
        if (!$existing) {
            throw new RuntimeException('ISSUE_NOT_FOUND');
        }

        $recCountStmt = $this->db->prepare('SELECT COUNT(*) FROM sharaf_records WHERE issue_id = :id');
        $recCountStmt->execute(['id' => $id]);
        $recCount = (int) $recCountStmt->fetchColumn();

        $taskCountStmt = $this->db->prepare('SELECT COUNT(*) FROM sharaf_student_tasks WHERE issue_id = :id');
        $taskCountStmt->execute(['id' => $id]);
        $taskCount = (int) $taskCountStmt->fetchColumn();

        if (($recCount > 0 || $taskCount > 0) && !$force) {
            throw new RuntimeException('ISSUE_HAS_DATA');
        }

        $this->db->prepare('DELETE FROM sharaf_issues WHERE id = :id')->execute(['id' => $id]);
    }

    /** @return array<string,mixed> */
    public function createWorkgroup(string $issueId, array $data): array
    {
        $issue = $this->issueModel->findById($issueId, null, null, true);
        if (!$issue) {
            throw new RuntimeException('ISSUE_NOT_FOUND');
        }
        $nameFa = trim((string) ($data['name_fa'] ?? ''));
        $leadName = trim((string) ($data['lead_name'] ?? ''));
        $targetRole = trim((string) ($data['target_role'] ?? ''));
        if ($nameFa === '' || $leadName === '') {
            throw new InvalidArgumentException('WORKGROUP_VALIDATION');
        }
        $stmt = $this->db->prepare(
            'INSERT INTO sharaf_workgroups (issue_id, name_fa, lead_name, target_role, status)
             VALUES (:issue_id, :name_fa, :lead_name, :target_role, "active")'
        );
        $stmt->execute([
            'issue_id' => $issueId,
            'name_fa' => $nameFa,
            'lead_name' => $leadName,
            'target_role' => $targetRole !== '' ? $targetRole : null,
        ]);
        $id = (int) $this->db->lastInsertId();
        $rowStmt = $this->db->prepare('SELECT * FROM sharaf_workgroups WHERE id = :id LIMIT 1');
        $rowStmt->execute(['id' => $id]);
        return $rowStmt->fetch(PDO::FETCH_ASSOC) ?: [];
    }

    public function deleteWorkgroup(int $workgroupId): void
    {
        $stmt = $this->db->prepare('DELETE FROM sharaf_workgroups WHERE id = :id');
        $stmt->execute(['id' => $workgroupId]);
        if ($stmt->rowCount() === 0) {
            throw new RuntimeException('WORKGROUP_NOT_FOUND');
        }
    }

    /** @return array<string,mixed> */
    public function decideCollaborator(int $collabId, array $data): array
    {
        $stmt = $this->db->prepare('SELECT * FROM sharaf_collaborations WHERE id = :id LIMIT 1');
        $stmt->execute(['id' => $collabId]);
        $collab = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!$collab) {
            throw new RuntimeException('COLLABORATION_NOT_FOUND');
        }

        $decision = trim((string) ($data['decision'] ?? $data['join_status'] ?? ''));
        $nextStatus = match ($decision) {
            'accept', 'accepted' => 'accepted',
            'decline', 'declined', 'reject' => 'declined',
            'pending' => 'pending',
            default => throw new InvalidArgumentException('INVALID_DECISION'),
        };

        $prevStatus = (string) ($collab['join_status'] ?? 'none');
        $this->db->prepare(
            'UPDATE sharaf_collaborations SET join_status = :status, updated_at = CURRENT_TIMESTAMP WHERE id = :id'
        )->execute(['status' => $nextStatus, 'id' => $collabId]);

        if ($nextStatus === 'accepted' && $prevStatus !== 'accepted') {
            $this->userModel->addImpactPoints((int) $collab['user_id'], 10);
        }

        return [
            'success' => true,
            'id' => $collabId,
            'issue_id' => (string) $collab['issue_id'],
            'join_status' => $nextStatus,
        ];
    }

    /**
     * @param array<string,mixed> $query
     * @return array<string,mixed>
     */
    public function listIssueProposals(array $query): array
    {
        $search = trim((string) ($query['q'] ?? ''));
        $status = trim((string) ($query['status'] ?? ''));

        $where = ['r.kind = "issue"'];
        $params = [];
        if ($status !== '') {
            $where[] = 'r.status = :status';
            $params['status'] = $status;
        }
        if ($search !== '') {
            $where[] = '(r.title LIKE :q1 OR u.full_name LIKE :q2 OR CAST(r.fields_data AS CHAR) LIKE :q3)';
            $like = '%' . $search . '%';
            $params['q1'] = $like;
            $params['q2'] = $like;
            $params['q3'] = $like;
        }

        $sqlWhere = implode(' AND ', $where);
        $sql = "SELECT r.*, u.full_name AS author_name, u.phone AS author_phone, u.role_id AS author_role,
                       u.organization AS author_org
                FROM sharaf_records r
                JOIN sharaf_users u ON u.id = r.user_id
                WHERE {$sqlWhere}
                ORDER BY FIELD(r.status, 'submitted', 'reviewing', 'revise_requested', 'approved', 'packet_ready', 'draft', 'archived'), r.updated_at DESC";
        $stmt = $this->db->prepare($sql);
        $stmt->execute($params);
        $rows = $stmt->fetchAll(PDO::FETCH_ASSOC) ?: [];

        $items = [];
        foreach ($rows as $row) {
            $fields = json_decode((string) ($row['fields_data'] ?? '{}'), true) ?: [];
            $feedbacks = $this->feedbackModel->getByRecord((string) $row['id']);
            $items[] = [
                'id' => (string) $row['id'],
                'user_id' => (int) $row['user_id'],
                'author_name' => (string) ($row['author_name'] ?: 'عضو شبکه'),
                'author_phone' => (string) ($row['author_phone'] ?? ''),
                'author_role' => (string) ($row['author_role'] ?? ''),
                'author_org' => (string) ($row['author_org'] ?? ''),
                'issue_id' => (string) $row['issue_id'],
                'title' => (string) $row['title'],
                'status' => (string) $row['status'],
                'visibility' => (string) $row['visibility'],
                'version' => (int) $row['version'],
                'fields_data' => $fields,
                'summary' => (string) ($fields['summary'] ?? ''),
                'evidence' => (string) ($fields['evidence'] ?? ''),
                'expected_output' => (string) ($fields['output'] ?? ''),
                'category' => (string) ($fields['category'] ?? ''),
                'published_issue_id' => $fields['published_issue_id'] ?? null,
                'attachment_url' => $fields['attachment_url'] ?? null,
                'attachment_name' => $fields['attachment_name'] ?? null,
                'attachment_size' => isset($fields['attachment_size']) ? (int) $fields['attachment_size'] : null,
                'feedbacks' => $feedbacks,
                'created_at' => (string) $row['created_at'],
                'updated_at' => (string) $row['updated_at'],
            ];
        }

        return [
            'items' => $items,
            'overview' => $this->getOverview(),
        ];
    }

    /**
     * بررسی پیشنهاد مسئله جدید و (در صورت انتخاب گزینه انتشار) افزودن مستقیم به مسائل مرتبط.
     *
     * @param array<string,mixed> $adminUser
     * @param array<string,mixed> $data
     * @return array<string,mixed>
     */
    public function reviewIssueProposal(array $adminUser, string $recordId, array $data): array
    {
        $record = $this->recordModel->findById($recordId);
        if (!$record || (string) ($record['kind'] ?? '') !== 'issue') {
            throw new RuntimeException('PROPOSAL_NOT_FOUND');
        }
        if ((string) $record['status'] === 'draft') {
            throw new RuntimeException('DRAFT_CANNOT_BE_REVIEWED');
        }

        $decision = trim((string) ($data['decision'] ?? ''));
        $feedbackText = trim((string) ($data['feedback_text'] ?? ''));

        if ($decision === 'publish') {
            $fields = (array) ($record['fields_data'] ?? []);
            $newIssueId = trim((string) ($data['issue_slug'] ?? ($fields['published_issue_id'] ?? '')));
            if ($newIssueId === '') {
                $newIssueId = 'prop_' . substr(bin2hex(random_bytes(4)), 0, 8);
            }

            $existingIssue = $this->issueModel->findById($newIssueId, null, null, true);
            $summaryText = trim((string) ($data['summary_fa'] ?? ($fields['summary'] ?? $record['title'])));
            $descText = trim((string) ($data['description_fa'] ?? $summaryText));
            $commission = trim((string) ($data['commission_name'] ?? ($fields['category'] ?? 'موضوع پیشنهادی شبکه')));
            if ($commission === '') {
                $commission = 'موضوع پیشنهادی شبکه';
            }
            $skills = $data['skills'] ?? ['پژوهش', 'شواهد میدانی', 'تحلیل سیاستی'];
            if (!$existingIssue) {
                $createdIssue = $this->createIssue([
                    'id' => $newIssueId,
                    'title_fa' => trim((string) ($data['title_fa'] ?? $record['title'])),
                    'subtitle_fa' => mb_substr($summaryText, 0, 120),
                    'summary_fa' => $summaryText,
                    'commission_name' => $commission,
                    'description_fa' => $descText,
                    'expected_output_fa' => trim((string) ($data['expected_output_fa'] ?? ($fields['output'] ?? 'گزارش مشترک کارگروه'))),
                    'owner_name_fa' => trim((string) ($data['owner_name_fa'] ?? 'دبیر شبکه راهبردی فرهیختگان')),
                    'visibility_note_fa' => 'پیشنهاد تأییدشده توسط دبیرخانه شرف؛ آماده مشارکت اعضاست.',
                    'timeframe_fa' => 'دو هفته پس از تشکیل گروه',
                    'skills' => $skills,
                    'priority_level' => (string) ($data['priority_level'] ?? 'high'),
                    'sort_order' => (int) ($data['sort_order'] ?? 50),
                    'is_active' => true,
                ]);
            } else {
                $createdIssue = $existingIssue;
            }

            $fields['published_issue_id'] = (string) ($createdIssue['id'] ?? $newIssueId);
            $this->db->prepare(
                'UPDATE sharaf_records SET fields_data = :fields, updated_at = CURRENT_TIMESTAMP WHERE id = :id'
            )->execute([
                'fields' => json_encode($fields, JSON_UNESCAPED_UNICODE),
                'id' => $recordId,
            ]);

            $reviewRes = $this->reviewService->reviewAction([
                'id' => null,
                'role_id' => 'admin',
                'is_coordinator' => true,
            ], $recordId, [
                'decision' => 'approved',
                'feedback_text' => $feedbackText !== ''
                    ? $feedbackText
                    : 'پیشنهاد شما تأیید شد و در بخش «مسائل مرتبط» شبکه شرف منتشر گردید.',
            ]);
            $reviewRes['published_issue'] = $createdIssue;
            return $reviewRes;
        }

        if ($decision === 'reviewing' || $decision === 'archived' || $decision === 'reject') {
            $nextStatus = $decision === 'reviewing' ? 'reviewing' : 'archived';
            $this->db->beginTransaction();
            try {
                if ($feedbackText !== '') {
                    $this->feedbackModel->addFeedback($recordId, null, 'admin', 'comment', $feedbackText);
                }
                $this->recordModel->setStatus($recordId, $nextStatus);
                $this->db->commit();
                return [
                    'success' => true,
                    'message' => $nextStatus === 'reviewing'
                        ? 'وضعیت پیشنهاد به «در حال بررسی» تغییر یافت.'
                        : 'پیشنهاد مسئله بایگانی شد.',
                    'record_id' => $recordId,
                    'new_status' => $nextStatus,
                ];
            } catch (\Throwable $e) {
                $this->db->rollBack();
                throw $e;
            }
        }

        $mappedDecision = match ($decision) {
            'approve', 'approved' => 'approved',
            'revise', 'revision_requested', 'revise_requested' => 'revision_requested',
            default => $decision,
        };
        if ($feedbackText === '' && $mappedDecision === 'approved') {
            $feedbackText = 'پیشنهاد مسئله شما مورد تأیید دبیرخانه قرار گرفت.';
        }

        return $this->reviewService->reviewAction([
            'id' => null,
            'role_id' => 'admin',
            'is_coordinator' => true,
        ], $recordId, [
            'decision' => $mappedDecision,
            'feedback_text' => $feedbackText,
        ]);
    }

    /**
     * @param array<string,mixed> $data
     * @return array<string,mixed>
     */
    private function validateIssuePayload(array $data, ?string $forcedId): array
    {
        $rawId = $forcedId ?? trim((string) ($data['id'] ?? ''));
        if ($rawId === '') {
            $rawId = 'issue_' . substr(bin2hex(random_bytes(4)), 0, 8);
        }
        $cleanId = strtolower((string) preg_replace('/[^a-zA-Z0-9_-]/', '_', $rawId));
        if (strlen($cleanId) < 2) {
            throw new InvalidArgumentException('ISSUE_VALIDATION');
        }

        $titleFa = trim((string) ($data['title_fa'] ?? ($data['title'] ?? '')));
        $commissionName = trim((string) ($data['commission_name'] ?? ''));
        $summaryFa = trim((string) ($data['summary_fa'] ?? ($data['summary'] ?? '')));
        $subtitleFa = trim((string) ($data['subtitle_fa'] ?? ''));
        $descriptionFa = trim((string) ($data['description_fa'] ?? ''));

        if ($titleFa === '' || $commissionName === '') {
            throw new InvalidArgumentException('ISSUE_VALIDATION');
        }
        if ($summaryFa === '' && $descriptionFa === '' && $subtitleFa === '') {
            throw new InvalidArgumentException('ISSUE_VALIDATION');
        }
        if ($summaryFa === '') {
            $summaryFa = $descriptionFa !== '' ? $descriptionFa : $subtitleFa;
        }
        if ($descriptionFa === '') {
            $descriptionFa = $summaryFa;
        }
        if ($subtitleFa === '') {
            $subtitleFa = mb_substr($summaryFa, 0, 140);
        }

        $expectedOutputFa = trim((string) ($data['expected_output_fa'] ?? ($data['output'] ?? '')));
        $ownerNameFa = trim((string) ($data['owner_name_fa'] ?? ($data['owner'] ?? '')));
        $visibilityNoteFa = trim((string) ($data['visibility_note_fa'] ?? ($data['visibility'] ?? '')));
        $timeframeFa = trim((string) ($data['timeframe_fa'] ?? ($data['timeframe'] ?? '')));

        $priorityLevel = trim((string) ($data['priority_level'] ?? 'high'));
        if (!in_array($priorityLevel, ['urgent', 'high', 'normal'], true)) {
            $priorityLevel = 'high';
        }
        $icon = trim((string) ($data['icon'] ?? 'target'));
        if ($icon === '') {
            $icon = 'target';
        }
        $sortOrder = (int) ($data['sort_order'] ?? 100);
        $isActive = !isset($data['is_active'])
            ? 1
            : ((($data['is_active'] === true || $data['is_active'] === 1 || (string) $data['is_active'] === '1' || (string) $data['is_active'] === 'true')) ? 1 : 0);

        $rawSkills = $data['skills'] ?? $data['skills_json'] ?? [];
        if (is_string($rawSkills)) {
            $decoded = json_decode($rawSkills, true);
            if (is_array($decoded)) {
                $rawSkills = $decoded;
            } else {
                $rawSkills = preg_split('/[،,\n]+/u', $rawSkills) ?: [];
            }
        }
        $skills = [];
        if (is_array($rawSkills)) {
            foreach ($rawSkills as $s) {
                $trimmed = trim((string) $s);
                if ($trimmed !== '' && !in_array($trimmed, $skills, true)) {
                    $skills[] = $trimmed;
                }
            }
        }

        $rawReasons = $data['role_reasons'] ?? $data['role_reasons_json'] ?? [];
        if (is_string($rawReasons)) {
            $decodedR = json_decode($rawReasons, true);
            $rawReasons = is_array($decodedR) ? $decodedR : [];
        }
        $reasons = [];
        if (is_array($rawReasons)) {
            foreach ($rawReasons as $k => $v) {
                $kt = trim((string) $k);
                $vt = trim((string) $v);
                if ($kt !== '' && $vt !== '') {
                    $reasons[$kt] = $vt;
                }
            }
        }

        return [
            'id' => $cleanId,
            'title_fa' => $titleFa,
            'subtitle_fa' => $subtitleFa,
            'summary_fa' => $summaryFa,
            'commission_name' => $commissionName,
            'description_fa' => $descriptionFa,
            'expected_output_fa' => $expectedOutputFa !== '' ? $expectedOutputFa : null,
            'owner_name_fa' => $ownerNameFa !== '' ? $ownerNameFa : null,
            'visibility_note_fa' => $visibilityNoteFa !== '' ? $visibilityNoteFa : null,
            'timeframe_fa' => $timeframeFa !== '' ? $timeframeFa : null,
            'skills_json' => json_encode($skills, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES),
            'role_reasons_json' => empty($reasons) ? null : json_encode($reasons, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES),
            'priority_level' => $priorityLevel,
            'icon' => $icon,
            'is_active' => $isActive,
            'sort_order' => $sortOrder,
        ];
    }
}
