<?php

declare(strict_types=1);

namespace Parlink\Api\Sharaf;

use PDO;
use Throwable;
use Parlink\Core\Response;
use Parlink\Middleware\SharafAuthMiddleware;
use Parlink\Utils\Request;

final class SharafWorkspaceController
{
    private bool $messagesTableEnsured = false;

    public function __construct(
        private readonly PDO $db,
        private readonly ?SharafAuthMiddleware $authMiddleware = null
    ) {
    }

    private function ensureMessagesTable(): void
    {
        if ($this->messagesTableEnsured) {
            return;
        }
        $this->db->exec(
            'CREATE TABLE IF NOT EXISTS `sharaf_workspace_messages` (
                `id` BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
                `issue_id` VARCHAR(64) NOT NULL,
                `user_id` BIGINT UNSIGNED NOT NULL,
                `author_name` VARCHAR(150) NOT NULL,
                `author_role` VARCHAR(100) NOT NULL,
                `message_text` TEXT NOT NULL,
                `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
                INDEX `idx_wm_issue` (`issue_id`),
                CONSTRAINT `fk_sharaf_wm_issue` FOREIGN KEY (`issue_id`) REFERENCES `sharaf_issues` (`id`) ON DELETE CASCADE
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;'
        );
        $this->messagesTableEnsured = true;
    }

    /**
     * Verify issue existence and user membership or privileged administrative role.
     * Returns the issue row on success, or sends 404/403 and exits.
     */
    private function authorizeWorkspaceAccess(string $issueId, array $currentUser): array
    {
        $issueId = trim($issueId);
        if ($issueId === '') {
            Response::error('ISSUE_NOT_FOUND', 'مسئله مورد نظر یافت نشد.', 404);
        }

        $issueStmt = $this->db->prepare(
            'SELECT id, title_fa, commission_name, expected_output_fa, owner_name_fa
             FROM sharaf_issues
             WHERE id = :id
             LIMIT 1'
        );
        $issueStmt->execute(['id' => $issueId]);
        $issue = $issueStmt->fetch(PDO::FETCH_ASSOC);
        if (!$issue) {
            Response::error('ISSUE_NOT_FOUND', 'مسئله مورد نظر یافت نشد.', 404);
        }

        $userId = (int) ($currentUser['id'] ?? 0);
        $roleId = (string) ($currentUser['role_id'] ?? '');
        $privilegedRoles = ['workgroup_lead', 'network_secretary', 'mp_office', 'admin'];
        $isPrivileged = in_array($roleId, $privilegedRoles, true) || !empty($currentUser['is_coordinator']);

        if (!$isPrivileged) {
            if ($userId <= 0) {
                Response::error('FORBIDDEN', 'شما دسترسی به فضای کار این مسئله را ندارید.', 403);
            }
            $collabStmt = $this->db->prepare(
                'SELECT 1 FROM sharaf_collaborations
                 WHERE issue_id = :issue_id AND user_id = :user_id AND join_status = "accepted"
                 LIMIT 1'
            );
            $collabStmt->execute([
                'issue_id' => $issueId,
                'user_id' => $userId,
            ]);
            if (!$collabStmt->fetchColumn()) {
                Response::error('FORBIDDEN', 'شما دسترسی به فضای کار این مسئله را ندارید.', 403);
            }
        }

        return $issue;
    }

    public function overview(string $issueId, array $currentUser): void
    {
        $currentUserId = isset($currentUser['id']) ? (int) $currentUser['id'] : 0;

        try {
            $issue = $this->authorizeWorkspaceAccess($issueId, $currentUser);

            $wgStmt = $this->db->prepare(
                'SELECT id, issue_id, name_fa, lead_name, target_role, status
                 FROM sharaf_workgroups
                 WHERE issue_id = :issue_id AND status = "active"
                 ORDER BY id ASC'
            );
            $wgStmt->execute(['issue_id' => $issueId]);
            $workgroups = $wgStmt->fetchAll(PDO::FETCH_ASSOC) ?: [];

            $memberStmt = $this->db->prepare(
                'SELECT u.id, u.full_name, u.role_id, u.organization, u.job_title,
                        COALESCE(r.title_fa, u.role_id) AS role_title,
                        c.join_status, c.updated_at
                 FROM sharaf_collaborations c
                 JOIN sharaf_users u ON u.id = c.user_id
                 LEFT JOIN sharaf_roles r ON r.id = u.role_id
                 WHERE c.issue_id = :issue_id
                   AND c.join_status IN ("accepted", "pending")
                 ORDER BY FIELD(c.join_status, "accepted", "pending"), c.updated_at DESC'
            );
            $memberStmt->execute(['issue_id' => $issueId]);
            $rawMembers = $memberStmt->fetchAll(PDO::FETCH_ASSOC) ?: [];

            $members = [];
            $acceptedCount = 0;
            $pendingCount = 0;
            foreach ($rawMembers as $row) {
                $status = (string) ($row['join_status'] ?? 'pending');
                if ($status === 'accepted') {
                    $acceptedCount++;
                } else {
                    $pendingCount++;
                }
                $isSchool = ((string) ($row['role_id'] ?? '')) === 'school';
                $members[] = [
                    'user_id' => (int) $row['id'],
                    'full_name' => $isSchool ? 'دانش‌آموز پژوهشگر' : (string) ($row['full_name'] ?? 'همکار'),
                    'role_id' => (string) ($row['role_id'] ?? ''),
                    'role_title' => (string) ($row['role_title'] ?? ''),
                    'organization' => $isSchool ? 'مدرسه' : (string) ($row['organization'] ?? ''),
                    'job_title' => $isSchool ? '' : (string) ($row['job_title'] ?? ''),
                    'join_status' => $status,
                    'is_me' => $currentUserId > 0 && (int) $row['id'] === $currentUserId,
                ];
            }

            $statsStmt = $this->db->prepare(
                'SELECT
                    COUNT(CASE WHEN status != "draft" AND status != "archived" THEN 1 END) AS total_outputs_count,
                    COUNT(CASE WHEN status IN ("approved", "packet_ready") THEN 1 END) AS approved_outputs_count
                 FROM sharaf_records
                 WHERE issue_id = :issue_id'
            );
            $statsStmt->execute(['issue_id' => $issueId]);
            $statsRow = $statsStmt->fetch(PDO::FETCH_ASSOC) ?: [];

            $outStmt = $this->db->prepare(
                'SELECT r.id, r.title, r.kind, r.status, r.version, r.created_at,
                        u.role_id, u.full_name, u.organization
                 FROM sharaf_records r
                 JOIN sharaf_users u ON u.id = r.user_id
                 WHERE r.issue_id = :issue_id
                   AND r.status IN ("submitted", "reviewing", "approved", "packet_ready")
                 ORDER BY FIELD(r.status, "packet_ready", "approved", "reviewing", "submitted"), r.updated_at DESC
                 LIMIT 8'
            );
            $outStmt->execute(['issue_id' => $issueId]);
            $rawOutputs = $outStmt->fetchAll(PDO::FETCH_ASSOC) ?: [];
            $recentOutputs = [];
            foreach ($rawOutputs as $out) {
                $isSchool = ((string) ($out['role_id'] ?? '')) === 'school';
                $recentOutputs[] = [
                    'id' => (string) $out['id'],
                    'title' => (string) $out['title'],
                    'kind' => (string) $out['kind'],
                    'status' => (string) $out['status'],
                    'version' => (int) ($out['version'] ?? 1),
                    'author_label' => $isSchool
                        ? 'دانش‌آموز پژوهشگر'
                        : (!empty($out['organization']) ? (string) $out['organization'] : (string) ($out['full_name'] ?? 'عضو کارگروه')),
                    'created_at' => (string) ($out['created_at'] ?? ''),
                ];
            }

            Response::success([
                'data' => [
                    'issue' => $issue,
                    'workgroups' => $workgroups,
                    'members' => $members,
                    'recent_outputs' => $recentOutputs,
                    'stats' => [
                        'accepted_members_count' => $acceptedCount,
                        'pending_members_count' => $pendingCount,
                        'total_outputs_count' => (int) ($statsRow['total_outputs_count'] ?? 0),
                        'approved_outputs_count' => (int) ($statsRow['approved_outputs_count'] ?? 0),
                    ],
                ],
            ]);
        } catch (Throwable $e) {
            Response::error('WORKSPACE_OVERVIEW_FAILED', 'خطا در دریافت اطلاعات فضای کار.', 500);
        }
    }

    public function getMessages(string $issueId, array $currentUser): void
    {
        try {
            $this->authorizeWorkspaceAccess($issueId, $currentUser);
            $this->ensureMessagesTable();
            $stmt = $this->db->prepare(
                'SELECT id, issue_id, user_id, author_name, author_role, message_text, created_at,
                        DATE_FORMAT(created_at, "%H:%i") AS time
                 FROM sharaf_workspace_messages
                 WHERE issue_id = :issue_id
                 ORDER BY id ASC'
            );
            $stmt->execute(['issue_id' => $issueId]);
            $messages = $stmt->fetchAll(PDO::FETCH_ASSOC);

            Response::success(['data' => $messages]);
        } catch (Throwable $e) {
            Response::error('MESSAGES_FETCH_FAILED', 'خطا در دریافت پیام‌ها.', 500);
        }
    }

    public function postMessage(string $issueId, array $currentUser): void
    {
        $body = Request::jsonBody();
        $text = trim((string) ($body['message_text'] ?? $body['text'] ?? ''));

        if ($text === '') {
            Response::error('VALIDATION_ERROR', 'متن پیام نمی‌تواند خالی باشد.', 422);
        }
        if (mb_strlen($text, 'UTF-8') > 2000) {
            Response::error('VALIDATION_ERROR', 'متن پیام نمی‌تواند بیشتر از ۲۰۰۰ کاراکتر باشد.', 422);
        }
        if (isset($body['attachments']) && !is_array($body['attachments'])) {
            Response::error('VALIDATION_ERROR', 'فرمت پیوست نامعتبر است.', 422);
        }

        try {
            $this->authorizeWorkspaceAccess($issueId, $currentUser);
            $this->ensureMessagesTable();
            $isSchool = ((string) ($currentUser['role_id'] ?? '')) === 'school';
            $authorName = $isSchool
                ? 'دانش‌آموز پژوهشگر'
                : trim((string) ($currentUser['full_name'] ?? 'همکار متخصص'));
            if ($authorName === '') {
                $authorName = 'همکار متخصص';
            }
            $authorRole = trim((string) ($currentUser['role_title'] ?? $currentUser['role_id'] ?? 'کارشناس'));

            $stmt = $this->db->prepare(
                'INSERT INTO sharaf_workspace_messages (issue_id, user_id, author_name, author_role, message_text, created_at)
                 VALUES (:issue_id, :user_id, :author_name, :author_role, :message_text, CURRENT_TIMESTAMP)'
            );
            $stmt->execute([
                'issue_id' => $issueId,
                'user_id' => (int) ($currentUser['id'] ?? 0),
                'author_name' => $authorName,
                'author_role' => $authorRole,
                'message_text' => $text,
            ]);

            $id = (int) $this->db->lastInsertId();

            $fetchStmt = $this->db->prepare(
                'SELECT id, issue_id, user_id, author_name, author_role, message_text, created_at,
                        DATE_FORMAT(created_at, "%H:%i") AS time
                 FROM sharaf_workspace_messages
                 WHERE id = :id LIMIT 1'
            );
            $fetchStmt->execute(['id' => $id]);
            $msg = $fetchStmt->fetch(PDO::FETCH_ASSOC);

            Response::success(['data' => $msg]);
        } catch (Throwable $e) {
            Response::error('MESSAGE_SEND_FAILED', 'خطا در ارسال پیام.', 500);
        }
    }
}
