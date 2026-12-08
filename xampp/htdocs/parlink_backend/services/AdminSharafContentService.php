<?php

declare(strict_types=1);

namespace Parlink\Services;

use InvalidArgumentException;
use PDO;
use RuntimeException;
use Parlink\Models\SharafIssue;
use Parlink\Models\SharafRole;

/**
 * سرویس مدیریت محتوای پویا و تعاملات جدید پارلینک شرف در پنل ادمین:
 * 1) رویدادها و نشست‌های تخصصی (sharaf_events)
 * 2) بسته‌های رسانه‌ای و استماع کمیسیون (sharaf_presskit_briefs)
 * 3) نظارت و ارسال اعلان در پیام‌های میز کار مسائل (sharaf_workspace_messages)
 */
final class AdminSharafContentService
{
    private readonly SharafIssue $issueModel;
    private readonly SharafRole $roleModel;
    private readonly SharafHomeService $homeService;
    private readonly SharafCivicMediaService $civicMediaService;

    private bool $workspaceSchemaEnsured = false;

    public function __construct(private readonly PDO $db)
    {
        $this->issueModel = new SharafIssue($this->db);
        $this->roleModel = new SharafRole($this->db);
        $this->homeService = new SharafHomeService($this->db);
        $this->civicMediaService = new SharafCivicMediaService($this->db);
    }

    public function ensureSchemas(): void
    {
        $this->homeService->ensureEventsSchema();
        $this->civicMediaService->ensurePresskitSchema();
        if (!$this->workspaceSchemaEnsured) {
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
            $this->workspaceSchemaEnsured = true;
        }
    }

    /** @return array<string,mixed> */
    public function getOverview(): array
    {
        $this->ensureSchemas();

        $eventsTotal = (int) $this->db->query('SELECT COUNT(*) FROM sharaf_events')->fetchColumn();
        $eventsActive = (int) $this->db->query('SELECT COUNT(*) FROM sharaf_events WHERE is_active = 1')->fetchColumn();
        $presskitCustomCount = (int) $this->db->query('SELECT COUNT(*) FROM sharaf_presskit_briefs')->fetchColumn();
        $issuesTotal = (int) $this->db->query('SELECT COUNT(*) FROM sharaf_issues')->fetchColumn();
        $workspaceMessagesTotal = (int) $this->db->query('SELECT COUNT(*) FROM sharaf_workspace_messages')->fetchColumn();
        $workspaceIssuesCount = (int) $this->db->query('SELECT COUNT(DISTINCT issue_id) FROM sharaf_workspace_messages')->fetchColumn();

        return [
            'eventsTotal' => $eventsTotal,
            'eventsActive' => $eventsActive,
            'presskitCustomCount' => $presskitCustomCount,
            'issuesTotal' => $issuesTotal,
            'workspaceMessagesTotal' => $workspaceMessagesTotal,
            'workspaceIssuesCount' => $workspaceIssuesCount,
            'issues' => $this->issueModel->getAll(null, null, null, null, null, true),
            'roles' => $this->roleModel->getAll(),
        ];
    }

    // =========================================================================
    // 1. Events & Commission Hearings Calendar (sharaf_events)
    // =========================================================================

    /**
     * @param array<string,mixed> $query
     * @return array<string,mixed>
     */
    public function listEvents(array $query): array
    {
        $this->ensureSchemas();

        $search = trim((string) ($query['q'] ?? ''));
        $issueId = trim((string) ($query['issue_id'] ?? ''));
        $roleId = trim((string) ($query['target_role_id'] ?? ($query['role_id'] ?? '')));
        $isActive = $query['is_active'] ?? null;

        $where = ['1=1'];
        $params = [];

        if ($issueId !== '') {
            $where[] = 'e.issue_id = :issue_id';
            $params['issue_id'] = $issueId;
        }
        if ($roleId !== '') {
            if ($roleId === '__all__') {
                $where[] = 'e.target_role_id IS NULL';
            } else {
                $where[] = 'e.target_role_id = :target_role_id';
                $params['target_role_id'] = $roleId;
            }
        }
        if ($isActive !== null && $isActive !== '') {
            $where[] = 'e.is_active = :is_active';
            $params['is_active'] = ($isActive === true || $isActive === 1 || (string) $isActive === '1' || (string) $isActive === 'true') ? 1 : 0;
        }
        if ($search !== '') {
            $where[] = '(e.title_fa LIKE :q1 OR e.badge_label_fa LIKE :q2 OR COALESCE(e.summary_fa, "") LIKE :q3 OR COALESCE(e.location_fa, "") LIKE :q4)';
            $like = '%' . $search . '%';
            $params['q1'] = $like;
            $params['q2'] = $like;
            $params['q3'] = $like;
            $params['q4'] = $like;
        }

        $sqlWhere = implode(' AND ', $where);
        $sql = "SELECT e.*, i.title_fa AS issue_title, r.title_fa AS role_title
                FROM sharaf_events e
                LEFT JOIN sharaf_issues i ON i.id = e.issue_id
                LEFT JOIN sharaf_roles r ON r.id = e.target_role_id
                WHERE {$sqlWhere}
                ORDER BY e.sort_order ASC, e.id ASC";
        $stmt = $this->db->prepare($sql);
        $stmt->execute($params);
        $rows = $stmt->fetchAll(PDO::FETCH_ASSOC) ?: [];

        return [
            'events' => array_map([$this, 'formatEventRow'], $rows),
            'overview' => $this->getOverview(),
        ];
    }

    /** @return array<string,mixed> */
    public function getEvent(int $id): array
    {
        $this->ensureSchemas();
        $stmt = $this->db->prepare(
            'SELECT e.*, i.title_fa AS issue_title, r.title_fa AS role_title
             FROM sharaf_events e
             LEFT JOIN sharaf_issues i ON i.id = e.issue_id
             LEFT JOIN sharaf_roles r ON r.id = e.target_role_id
             WHERE e.id = :id LIMIT 1'
        );
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!$row) {
            throw new RuntimeException('EVENT_NOT_FOUND');
        }
        return $this->formatEventRow($row);
    }

    /**
     * @param array<string,mixed> $data
     * @return array<string,mixed>
     */
    public function createEvent(array $data): array
    {
        $this->ensureSchemas();
        $validated = $this->validateEventPayload($data);

        $stmt = $this->db->prepare(
            'INSERT INTO sharaf_events (
                issue_id, target_role_id, badge_label_fa, title_fa, summary_fa, schedule_label_fa, location_fa, sort_order, is_active
            ) VALUES (
                :issue_id, :target_role_id, :badge_label_fa, :title_fa, :summary_fa, :schedule_label_fa, :location_fa, :sort_order, :is_active
            )'
        );
        $stmt->execute($validated);
        return $this->getEvent((int) $this->db->lastInsertId());
    }

    /**
     * @param array<string,mixed> $data
     * @return array<string,mixed>
     */
    public function updateEvent(int $id, array $data): array
    {
        $existing = $this->getEvent($id);
        $merged = array_merge($existing, $data);
        $validated = $this->validateEventPayload($merged);
        $validated['id'] = $id;

        $stmt = $this->db->prepare(
            'UPDATE sharaf_events SET
                issue_id = :issue_id,
                target_role_id = :target_role_id,
                badge_label_fa = :badge_label_fa,
                title_fa = :title_fa,
                summary_fa = :summary_fa,
                schedule_label_fa = :schedule_label_fa,
                location_fa = :location_fa,
                sort_order = :sort_order,
                is_active = :is_active
             WHERE id = :id'
        );
        $stmt->execute($validated);
        return $this->getEvent($id);
    }

    /**
     * @param array<string,mixed> $data
     * @return array<string,mixed>
     */
    public function toggleEvent(int $id, array $data): array
    {
        $existing = $this->getEvent($id);
        if (array_key_exists('is_active', $data)) {
            $nextActive = ($data['is_active'] === true || $data['is_active'] === 1 || (string) $data['is_active'] === '1' || (string) $data['is_active'] === 'true') ? 1 : 0;
        } else {
            $nextActive = $existing['is_active'] ? 0 : 1;
        }

        $this->db->prepare('UPDATE sharaf_events SET is_active = :active WHERE id = :id')
            ->execute(['active' => $nextActive, 'id' => $id]);

        return $this->getEvent($id);
    }

    public function deleteEvent(int $id): void
    {
        $this->getEvent($id);
        $this->db->prepare('DELETE FROM sharaf_events WHERE id = :id')->execute(['id' => $id]);
    }

    // =========================================================================
    // 2. Presskit Briefs & Commission Hearings (sharaf_presskit_briefs)
    // =========================================================================

    /** @return array<string,mixed> */
    public function listPresskits(?string $search = null): array
    {
        $this->ensureSchemas();

        $issues = $this->issueModel->getAll(null, null, null, null, null, true);
        $q = trim((string) ($search ?? ''));
        if ($q !== '') {
            $qLower = mb_strtolower($q);
            $issues = array_values(array_filter($issues, static function (array $iss) use ($qLower): bool {
                $haystack = mb_strtolower(
                    (string) ($iss['id'] ?? '') . ' '
                    . (string) ($iss['title_fa'] ?? '') . ' '
                    . (string) ($iss['subtitle_fa'] ?? '') . ' '
                    . (string) ($iss['commission_name'] ?? '')
                );
                return str_contains($haystack, $qLower);
            }));
        }

        $briefStmt = $this->db->query('SELECT * FROM sharaf_presskit_briefs');
        $briefsByIssue = [];
        foreach ($briefStmt->fetchAll(PDO::FETCH_ASSOC) ?: [] as $row) {
            $briefsByIssue[(string) $row['issue_id']] = $row;
        }

        $items = [];
        foreach ($issues as $iss) {
            $iid = (string) $iss['id'];
            $brief = $briefsByIssue[$iid] ?? null;
            $stats = $brief ? $this->decodeListJson((string) ($brief['verified_statistics_json'] ?? '[]')) : [];
            $hearing = $brief ? $this->decodeAssocJson((string) ($brief['parliament_hearing_json'] ?? 'null')) : null;
            $controversies = $brief ? $this->decodeListJson((string) ($brief['controversy_points_json'] ?? '[]')) : [];

            $items[] = [
                'issue_id' => $iid,
                'issue_title' => (string) ($iss['title_fa'] ?? $iid),
                'commission_name' => (string) ($iss['commission_name'] ?? ''),
                'is_active' => ((int) ($iss['is_active'] ?? 1)) === 1,
                'has_saved_brief' => $brief !== null,
                'background_summary' => (string) ($brief['background_summary'] ?? ''),
                'stats_count' => count($stats),
                'has_hearing' => !empty($hearing),
                'controversies_count' => count($controversies),
                'records_count' => (int) ($iss['records_count'] ?? 0),
                'updated_at' => (string) ($brief['updated_at'] ?? ''),
            ];
        }

        return [
            'items' => $items,
            'overview' => $this->getOverview(),
        ];
    }

    /** @return array<string,mixed> */
    public function getPresskitDetail(string $issueId): array
    {
        $this->ensureSchemas();

        $issue = $this->issueModel->findById($issueId, null, null, true);
        if (!$issue) {
            throw new RuntimeException('ISSUE_NOT_FOUND');
        }

        $stmt = $this->db->prepare('SELECT * FROM sharaf_presskit_briefs WHERE issue_id = :id LIMIT 1');
        $stmt->execute(['id' => $issueId]);
        $brief = $stmt->fetch(PDO::FETCH_ASSOC);

        $stats = $brief ? $this->decodeListJson((string) ($brief['verified_statistics_json'] ?? '[]')) : [];
        $hearing = $brief ? $this->decodeAssocJson((string) ($brief['parliament_hearing_json'] ?? 'null')) : null;
        $controversies = $brief ? $this->decodeListJson((string) ($brief['controversy_points_json'] ?? '[]')) : [];

        return [
            'issue' => [
                'id' => (string) $issue['id'],
                'title_fa' => (string) ($issue['title_fa'] ?? ''),
                'subtitle_fa' => (string) ($issue['subtitle_fa'] ?? ''),
                'commission_name' => (string) ($issue['commission_name'] ?? ''),
                'is_active' => ((int) ($issue['is_active'] ?? 1)) === 1,
            ],
            'brief' => [
                'issue_id' => $issueId,
                'has_saved_brief' => (bool) $brief,
                'background_summary' => (string) ($brief['background_summary'] ?? ''),
                'verified_statistics' => $stats,
                'parliament_hearing' => $hearing,
                'controversy_points' => $controversies,
                'updated_at' => (string) ($brief['updated_at'] ?? ''),
            ],
        ];
    }

    /**
     * @param array<string,mixed> $data
     * @return array<string,mixed>
     */
    public function savePresskitBrief(string $issueId, array $data): array
    {
        $this->ensureSchemas();

        if (!$this->issueModel->findById($issueId, null, null, true)) {
            throw new RuntimeException('ISSUE_NOT_FOUND');
        }

        $summary = trim((string) ($data['background_summary'] ?? ''));

        $rawStats = $data['verified_statistics'] ?? [];
        if (is_string($rawStats)) {
            $rawStats = json_decode($rawStats, true) ?: [];
        }
        $stats = [];
        if (is_array($rawStats)) {
            foreach ($rawStats as $row) {
                if (!is_array($row)) {
                    continue;
                }
                $label = trim((string) ($row['label'] ?? ''));
                $value = trim((string) ($row['value'] ?? ''));
                if ($label !== '' && $value !== '') {
                    $stats[] = ['label' => $label, 'value' => $value];
                }
            }
        }

        $rawHearing = $data['parliament_hearing'] ?? null;
        if (is_string($rawHearing)) {
            $rawHearing = json_decode($rawHearing, true);
        }
        $hearing = null;
        if (is_array($rawHearing)) {
            $hDate = trim((string) ($rawHearing['session_date'] ?? ''));
            $hTopic = trim((string) ($rawHearing['topic'] ?? ''));
            $hInvited = trim((string) ($rawHearing['invited'] ?? ''));
            if ($hDate !== '' || $hTopic !== '' || $hInvited !== '') {
                $hearing = [
                    'session_date' => $hDate,
                    'topic' => $hTopic,
                    'invited' => $hInvited,
                ];
            }
        }

        $rawControversies = $data['controversy_points'] ?? [];
        if (is_string($rawControversies)) {
            $rawControversies = json_decode($rawControversies, true) ?: [];
        }
        $controversies = [];
        if (is_array($rawControversies)) {
            foreach ($rawControversies as $pt) {
                $line = trim((string) $pt);
                if ($line !== '') {
                    $controversies[] = $line;
                }
            }
        }

        $stmt = $this->db->prepare(
            'INSERT INTO sharaf_presskit_briefs (
                issue_id, background_summary, verified_statistics_json, parliament_hearing_json, controversy_points_json
            ) VALUES (
                :id, :summary, :stats, :hearing, :controversies
            ) ON DUPLICATE KEY UPDATE
                background_summary = VALUES(background_summary),
                verified_statistics_json = VALUES(verified_statistics_json),
                parliament_hearing_json = VALUES(parliament_hearing_json),
                controversy_points_json = VALUES(controversy_points_json),
                updated_at = CURRENT_TIMESTAMP'
        );
        $stmt->execute([
            'id' => $issueId,
            'summary' => $summary !== '' ? $summary : null,
            'stats' => json_encode($stats, JSON_UNESCAPED_UNICODE),
            'hearing' => $hearing ? json_encode($hearing, JSON_UNESCAPED_UNICODE) : null,
            'controversies' => json_encode($controversies, JSON_UNESCAPED_UNICODE),
        ]);

        return $this->getPresskitDetail($issueId);
    }

    public function deletePresskitBrief(string $issueId): void
    {
        $this->ensureSchemas();
        if (!$this->issueModel->findById($issueId, null, null, true)) {
            throw new RuntimeException('ISSUE_NOT_FOUND');
        }
        $this->db->prepare('DELETE FROM sharaf_presskit_briefs WHERE issue_id = :id')
            ->execute(['id' => $issueId]);
    }

    // =========================================================================
    // 3. Workspace Collaboration Messages Moderation (sharaf_workspace_messages)
    // =========================================================================

    /**
     * @param array<string,mixed> $query
     * @return array<string,mixed>
     */
    public function listWorkspaceMessages(array $query): array
    {
        $this->ensureSchemas();

        $search = trim((string) ($query['q'] ?? ''));
        $issueId = trim((string) ($query['issue_id'] ?? ''));
        $page = max(1, (int) ($query['page'] ?? 1));
        $perPage = min(100, max(1, (int) ($query['perPage'] ?? 25)));

        $where = ['1=1'];
        $params = [];

        if ($issueId !== '') {
            $where[] = 'm.issue_id = :issue_id';
            $params['issue_id'] = $issueId;
        }
        if ($search !== '') {
            $where[] = '(m.message_text LIKE :q1 OR m.author_name LIKE :q2 OR m.author_role LIKE :q3)';
            $like = '%' . $search . '%';
            $params['q1'] = $like;
            $params['q2'] = $like;
            $params['q3'] = $like;
        }

        $sqlWhere = implode(' AND ', $where);
        $stmt = $this->db->prepare(
            "SELECT m.*, i.title_fa AS issue_title, u.role_id AS real_role_id, u.full_name AS real_full_name
             FROM sharaf_workspace_messages m
             LEFT JOIN sharaf_issues i ON i.id = m.issue_id
             LEFT JOIN sharaf_users u ON u.id = m.user_id
             WHERE {$sqlWhere}
             ORDER BY m.created_at DESC, m.id DESC"
        );
        $stmt->execute($params);
        $all = $stmt->fetchAll(PDO::FETCH_ASSOC) ?: [];

        $total = count($all);
        $totalPages = max(1, (int) ceil($total / $perPage));
        $page = min($page, $totalPages);
        $slice = array_slice($all, ($page - 1) * $perPage, $perPage);

        $items = [];
        foreach ($slice as $row) {
            $items[] = [
                'id' => (int) $row['id'],
                'issue_id' => (string) $row['issue_id'],
                'issue_title' => (string) ($row['issue_title'] ?? $row['issue_id']),
                'user_id' => (int) $row['user_id'],
                'author_name' => (string) $row['author_name'],
                'author_role' => (string) $row['author_role'],
                'is_official' => ((int) $row['user_id']) === 0,
                'is_school_masked' => ((string) ($row['real_role_id'] ?? '')) === 'school',
                'message_text' => (string) $row['message_text'],
                'created_at' => (string) $row['created_at'],
            ];
        }

        return [
            'items' => $items,
            'page' => $page,
            'perPage' => $perPage,
            'total' => $total,
            'totalPages' => $totalPages,
            'overview' => $this->getOverview(),
        ];
    }

    /**
     * ارسال اطلاعیه یا پیام رسمی دبیرخانه به تالار گفت‌وگوی میز کار یک مسئله.
     *
     * @param array<string,mixed> $data
     * @return array<string,mixed>
     */
    public function postWorkspaceMessage(array $data): array
    {
        $this->ensureSchemas();

        $issueId = trim((string) ($data['issue_id'] ?? ''));
        $text = trim((string) ($data['message_text'] ?? ($data['text'] ?? '')));
        $authorName = trim((string) ($data['author_name'] ?? 'دبیرخانه پارلینک شرف'));
        $authorRole = trim((string) ($data['author_role'] ?? 'دبیرخانه و راهبری شبکه'));

        if ($issueId === '' || $text === '') {
            throw new InvalidArgumentException('WORKSPACE_MSG_VALIDATION');
        }
        if (!$this->issueModel->findById($issueId, null, null, true)) {
            throw new InvalidArgumentException('ISSUE_NOT_FOUND');
        }
        if ($authorName === '') {
            $authorName = 'دبیرخانه پارلینک شرف';
        }
        if ($authorRole === '') {
            $authorRole = 'دبیرخانه و راهبری شبکه';
        }

        $stmt = $this->db->prepare(
            'INSERT INTO sharaf_workspace_messages (issue_id, user_id, author_name, author_role, message_text, created_at)
             VALUES (:issue_id, 0, :author_name, :author_role, :message_text, CURRENT_TIMESTAMP)'
        );
        $stmt->execute([
            'issue_id' => $issueId,
            'author_name' => $authorName,
            'author_role' => $authorRole,
            'message_text' => $text,
        ]);
        $id = (int) $this->db->lastInsertId();

        $fetch = $this->db->prepare(
            'SELECT m.*, i.title_fa AS issue_title
             FROM sharaf_workspace_messages m
             LEFT JOIN sharaf_issues i ON i.id = m.issue_id
             WHERE m.id = :id LIMIT 1'
        );
        $fetch->execute(['id' => $id]);
        $row = $fetch->fetch(PDO::FETCH_ASSOC) ?: [];

        return [
            'id' => (int) ($row['id'] ?? $id),
            'issue_id' => (string) ($row['issue_id'] ?? $issueId),
            'issue_title' => (string) ($row['issue_title'] ?? $issueId),
            'user_id' => 0,
            'author_name' => (string) ($row['author_name'] ?? $authorName),
            'author_role' => (string) ($row['author_role'] ?? $authorRole),
            'is_official' => true,
            'is_school_masked' => false,
            'message_text' => (string) ($row['message_text'] ?? $text),
            'created_at' => (string) ($row['created_at'] ?? ''),
        ];
    }

    public function deleteWorkspaceMessage(int $id): void
    {
        $this->ensureSchemas();
        $check = $this->db->prepare('SELECT id FROM sharaf_workspace_messages WHERE id = :id LIMIT 1');
        $check->execute(['id' => $id]);
        if (!$check->fetchColumn()) {
            throw new RuntimeException('WORKSPACE_MESSAGE_NOT_FOUND');
        }
        $this->db->prepare('DELETE FROM sharaf_workspace_messages WHERE id = :id')->execute(['id' => $id]);
    }

    // =========================================================================
    // Helpers
    // =========================================================================

    /**
     * @param array<string,mixed> $data
     * @return array<string,mixed>
     */
    private function validateEventPayload(array $data): array
    {
        $issueId = trim((string) ($data['issue_id'] ?? ''));
        $roleId = trim((string) ($data['target_role_id'] ?? ''));
        $badge = trim((string) ($data['badge_label_fa'] ?? ''));
        $title = trim((string) ($data['title_fa'] ?? ''));
        $summary = trim((string) ($data['summary_fa'] ?? ''));
        $schedule = trim((string) ($data['schedule_label_fa'] ?? ''));
        $location = trim((string) ($data['location_fa'] ?? ''));
        $sortOrder = (int) ($data['sort_order'] ?? 0);
        $isActive = !isset($data['is_active'])
            ? 1
            : (($data['is_active'] === true || $data['is_active'] === 1 || (string) $data['is_active'] === '1' || (string) $data['is_active'] === 'true') ? 1 : 0);

        if ($badge === '' || $title === '' || $schedule === '') {
            throw new InvalidArgumentException('EVENT_VALIDATION');
        }
        if ($issueId !== '' && !$this->issueModel->findById($issueId, null, null, true)) {
            throw new InvalidArgumentException('ISSUE_NOT_FOUND');
        }
        if ($roleId !== '' && !$this->roleModel->exists($roleId)) {
            throw new InvalidArgumentException('ROLE_NOT_FOUND');
        }

        return [
            'issue_id' => $issueId !== '' ? $issueId : null,
            'target_role_id' => $roleId !== '' ? $roleId : null,
            'badge_label_fa' => $badge,
            'title_fa' => $title,
            'summary_fa' => $summary !== '' ? $summary : null,
            'schedule_label_fa' => $schedule,
            'location_fa' => $location !== '' ? $location : null,
            'sort_order' => $sortOrder,
            'is_active' => $isActive,
        ];
    }

    /**
     * @param array<string,mixed> $row
     * @return array<string,mixed>
     */
    private function formatEventRow(array $row): array
    {
        return [
            'id' => (int) $row['id'],
            'issue_id' => $row['issue_id'] !== null ? (string) $row['issue_id'] : null,
            'issue_title' => (string) ($row['issue_title'] ?? ($row['issue_id'] ?? 'عمومی / همه مسائل')),
            'target_role_id' => $row['target_role_id'] !== null ? (string) $row['target_role_id'] : null,
            'role_title' => (string) ($row['role_title'] ?? ($row['target_role_id'] ?? 'همه نقش‌ها')),
            'badge_label_fa' => (string) $row['badge_label_fa'],
            'title_fa' => (string) $row['title_fa'],
            'summary_fa' => (string) ($row['summary_fa'] ?? ''),
            'schedule_label_fa' => (string) $row['schedule_label_fa'],
            'location_fa' => (string) ($row['location_fa'] ?? ''),
            'sort_order' => (int) ($row['sort_order'] ?? 0),
            'is_active' => ((int) ($row['is_active'] ?? 1)) === 1,
            'created_at' => (string) ($row['created_at'] ?? ''),
        ];
    }

    /** @return list<mixed> */
    private function decodeListJson(string $json): array
    {
        $decoded = json_decode($json, true);
        return is_array($decoded) ? array_values($decoded) : [];
    }

    /** @return array<string,mixed>|null */
    private function decodeAssocJson(string $json): ?array
    {
        $decoded = json_decode($json, true);
        return (is_array($decoded) && !empty($decoded)) ? $decoded : null;
    }
}
