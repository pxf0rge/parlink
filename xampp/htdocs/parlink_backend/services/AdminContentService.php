<?php

declare(strict_types=1);

namespace Parlink\Services;

use PDO;
use RuntimeException;

final class AdminContentService
{
    private const MEDIA_STATUSES = ['pending', 'approved', 'needs_changes', 'rejected', 'expired'];
    private const INTERVIEW_STATUSES = ['pending', 'approved', 'scheduled', 'rejected', 'published'];

    public function __construct(
        private readonly PDO $db,
        private readonly array $config,
        private readonly LawService $laws,
        private readonly ?NotificationService $notifications = null,
    ) {
    }

    // ----------------------------------------------------------------- media
    public function listMedia(array $q): array
    {
        $page = max(1, (int) ($q['page'] ?? 1));
        $perPage = min(100, max(1, (int) ($q['perPage'] ?? 20)));
        $offset = ($page - 1) * $perPage;
        $status = trim((string) ($q['status'] ?? ''));
        $search = trim((string) ($q['q'] ?? ''));

        $where = ['1=1'];
        $params = [];
        if ($status !== '' && in_array($status, self::MEDIA_STATUSES, true)) {
            $where[] = 'm.verification_status = :st';
            $params['st'] = $status;
        }
        if ($search !== '') {
            $where[] = '(m.name LIKE :s OR m.responsible_name LIKE :s2 OR m.city LIKE :s3)';
            $like = '%' . $search . '%';
            $params['s'] = $like;
            $params['s2'] = $like;
            $params['s3'] = $like;
        }
        $sqlWhere = implode(' AND ', $where);

        $count = $this->db->prepare("SELECT COUNT(*) FROM media_organizations m WHERE {$sqlWhere}");
        $count->execute($params);
        $total = (int) $count->fetchColumn();

        $stmt = $this->db->prepare(
            "SELECT m.*, u.first_name, u.last_name, u.phone_number,
                    (SELECT COUNT(*) FROM media_posts p WHERE p.media_id = m.id) AS posts_count
             FROM media_organizations m
             LEFT JOIN users u ON u.id = m.user_id
             WHERE {$sqlWhere}
             ORDER BY
               CASE m.verification_status WHEN 'pending' THEN 0 ELSE 1 END,
               m.id DESC
             LIMIT {$perPage} OFFSET {$offset}"
        );
        $stmt->execute($params);
        $items = [];
        foreach ($stmt->fetchAll() ?: [] as $row) {
            $items[] = $this->serializeMedia($row);
        }

        return [
            'items' => $items,
            'page' => $page,
            'perPage' => $perPage,
            'total' => $total,
            'totalPages' => (int) max(1, ceil($total / max(1, $perPage))),
            'statuses' => self::MEDIA_STATUSES,
        ];
    }

    public function getMedia(int $id): array
    {
        $stmt = $this->db->prepare(
            'SELECT m.*, u.first_name, u.last_name, u.phone_number,
                    (SELECT COUNT(*) FROM media_posts p WHERE p.media_id = m.id) AS posts_count
             FROM media_organizations m
             LEFT JOIN users u ON u.id = m.user_id
             WHERE m.id = :id LIMIT 1'
        );
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch();
        if (!$row) {
            throw new RuntimeException('MEDIA_NOT_FOUND');
        }
        $media = $this->serializeMedia($row);
        $posts = $this->db->prepare(
            'SELECT id, body, image_path, like_count, created_at
             FROM media_posts WHERE media_id = :id ORDER BY id DESC LIMIT 50'
        );
        $posts->execute(['id' => $id]);
        $media['posts'] = array_map(static function (array $p): array {
            return [
                'id' => (int) $p['id'],
                'body' => (string) $p['body'],
                'imagePath' => $p['image_path'] ?? null,
                'likeCount' => (int) ($p['like_count'] ?? 0),
                'createdAt' => (string) ($p['created_at'] ?? ''),
            ];
        }, $posts->fetchAll() ?: []);
        return $media;
    }

    public function reviewMedia(int $id, array $input): array
    {
        $this->getMedia($id);
        $status = (string) ($input['status'] ?? '');
        if (!in_array($status, self::MEDIA_STATUSES, true) || $status === 'pending') {
            throw new RuntimeException('MEDIA_INVALID_STATUS');
        }
        $note = trim((string) ($input['note'] ?? $input['statusNote'] ?? ''));
        if ($status === 'approved' && $note === '') {
            $note = 'حساب رسانه توسط مدیر پارلینک تأیید شد.';
        }
        if (in_array($status, ['rejected', 'needs_changes'], true) && $note === '') {
            throw new RuntimeException('NOTE_REQUIRED');
        }
        $this->db->prepare(
            'UPDATE media_organizations SET verification_status = :st, status_note = :note WHERE id = :id'
        )->execute(['st' => $status, 'note' => $note, 'id' => $id]);
        $media = $this->getMedia($id);
        $ownerId = (int) ($media['userId'] ?? $media['user_id'] ?? 0);
        if ($ownerId <= 0) {
            $stmt = $this->db->prepare('SELECT user_id FROM media_organizations WHERE id = :id LIMIT 1');
            $stmt->execute(['id' => $id]);
            $ownerId = (int) ($stmt->fetchColumn() ?: 0);
        }
        if ($ownerId > 0) {
            $statusFa = match ($status) {
                'approved' => 'تأیید شد',
                'rejected' => 'رد شد',
                'needs_changes' => 'نیاز به اصلاح',
                default => $status,
            };
            $this->notifications?->notifyUser(
                $ownerId,
                'system',
                'وضعیت حساب رسانه',
                $statusFa . ($note !== '' ? ' — ' . mb_substr($note, 0, 120) : ''),
                'media_org',
                (string) $id,
                'media-org:' . $id . ':' . $status,
                null,
            );
        }
        return $media;
    }

    public function listMediaPosts(array $q): array
    {
        $page = max(1, (int) ($q['page'] ?? 1));
        $perPage = min(100, max(1, (int) ($q['perPage'] ?? 20)));
        $offset = ($page - 1) * $perPage;
        $mediaId = (int) ($q['mediaId'] ?? 0);

        $where = ['1=1'];
        $params = [];
        if ($mediaId > 0) {
            $where[] = 'p.media_id = :mid';
            $params['mid'] = $mediaId;
        }
        $sqlWhere = implode(' AND ', $where);

        $count = $this->db->prepare("SELECT COUNT(*) FROM media_posts p WHERE {$sqlWhere}");
        $count->execute($params);
        $total = (int) $count->fetchColumn();

        $stmt = $this->db->prepare(
            "SELECT p.*, m.name AS media_name
             FROM media_posts p
             LEFT JOIN media_organizations m ON m.id = p.media_id
             WHERE {$sqlWhere}
             ORDER BY p.id DESC LIMIT {$perPage} OFFSET {$offset}"
        );
        $stmt->execute($params);
        $items = [];
        foreach ($stmt->fetchAll() ?: [] as $row) {
            $items[] = [
                'id' => (int) $row['id'],
                'mediaId' => (int) $row['media_id'],
                'mediaName' => (string) ($row['media_name'] ?? ''),
                'body' => mb_substr((string) $row['body'], 0, 240),
                'likeCount' => (int) ($row['like_count'] ?? 0),
                'createdAt' => (string) ($row['created_at'] ?? ''),
            ];
        }

        return [
            'items' => $items,
            'page' => $page,
            'perPage' => $perPage,
            'total' => $total,
            'totalPages' => (int) max(1, ceil($total / max(1, $perPage))),
        ];
    }

    public function deleteMediaPost(int $id): void
    {
        $stmt = $this->db->prepare('DELETE FROM media_posts WHERE id = :id');
        $stmt->execute(['id' => $id]);
        if ($stmt->rowCount() === 0) {
            throw new RuntimeException('POST_NOT_FOUND');
        }
    }

    // ----------------------------------------------------------- interviews
    public function listInterviews(array $q): array
    {
        if (!$this->tableExists('media_interview_requests')) {
            return ['items' => [], 'page' => 1, 'perPage' => 20, 'total' => 0, 'totalPages' => 1];
        }
        $page = max(1, (int) ($q['page'] ?? 1));
        $perPage = min(100, max(1, (int) ($q['perPage'] ?? 20)));
        $offset = ($page - 1) * $perPage;
        $status = trim((string) ($q['status'] ?? ''));

        $where = ['1=1'];
        $params = [];
        if ($status !== '' && in_array($status, self::INTERVIEW_STATUSES, true)) {
            $where[] = 'i.status = :st';
            $params['st'] = $status;
        }
        $sqlWhere = implode(' AND ', $where);

        $count = $this->db->prepare("SELECT COUNT(*) FROM media_interview_requests i WHERE {$sqlWhere}");
        $count->execute($params);
        $total = (int) $count->fetchColumn();

        $stmt = $this->db->prepare(
            "SELECT i.*, m.name AS media_name,
                    u.first_name AS rep_first, u.last_name AS rep_last
             FROM media_interview_requests i
             LEFT JOIN media_organizations m ON m.id = i.media_id
             LEFT JOIN users u ON u.id = i.rep_user_id
             WHERE {$sqlWhere}
             ORDER BY
               CASE i.status WHEN 'pending' THEN 0 ELSE 1 END,
               i.id DESC
             LIMIT {$perPage} OFFSET {$offset}"
        );
        $stmt->execute($params);
        $items = [];
        foreach ($stmt->fetchAll() ?: [] as $row) {
            $items[] = [
                'id' => (int) $row['id'],
                'mediaId' => (int) $row['media_id'],
                'mediaName' => (string) ($row['media_name'] ?? ''),
                'repUserId' => (int) $row['rep_user_id'],
                'repName' => trim(($row['rep_first'] ?? '') . ' ' . ($row['rep_last'] ?? '')),
                'type' => (string) $row['interview_type'],
                'subject' => (string) $row['subject'],
                'status' => (string) $row['status'],
                'appointmentLabel' => $row['appointment_label'] ?? null,
                'repNote' => $row['rep_note'] ?? null,
                'createdAt' => (string) ($row['created_at'] ?? ''),
            ];
        }

        return [
            'items' => $items,
            'page' => $page,
            'perPage' => $perPage,
            'total' => $total,
            'totalPages' => (int) max(1, ceil($total / max(1, $perPage))),
            'statuses' => self::INTERVIEW_STATUSES,
        ];
    }

    public function getInterview(int $id): array
    {
        $stmt = $this->db->prepare(
            'SELECT i.*, m.name AS media_name,
                    u.first_name AS rep_first_name, u.last_name AS rep_last_name
             FROM media_interview_requests i
             LEFT JOIN media_organizations m ON m.id = i.media_id
             LEFT JOIN users u ON u.id = i.rep_user_id
             WHERE i.id = :id LIMIT 1'
        );
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch();
        if (!$row) {
            throw new \RuntimeException('INTERVIEW_NOT_FOUND');
        }
        return [
            'id' => (int) $row['id'],
            'mediaId' => (int) $row['media_id'],
            'mediaName' => (string) ($row['media_name'] ?? 'رسانه'),
            'repUserId' => (int) $row['rep_user_id'],
            'repName' => trim(($row['rep_first_name'] ?? '') . ' ' . ($row['rep_last_name'] ?? '')),
            'subject' => (string) $row['subject'],
            'type' => (string) ($row['interview_type'] ?? 'حضوری'),
            'status' => (string) $row['status'],
            'repNote' => $row['rep_note'] ?? null,
            'appointmentLabel' => $row['appointment_label'] ?? null,
            'createdAt' => (string) $row['created_at'],
        ];
    }

    public function patchInterview(int $id, array $input): array
    {
        $stmt = $this->db->prepare('SELECT id FROM media_interview_requests WHERE id = :id');
        $stmt->execute(['id' => $id]);
        if (!$stmt->fetch()) {
            throw new RuntimeException('INTERVIEW_NOT_FOUND');
        }
        $status = (string) ($input['status'] ?? '');
        if (!in_array($status, self::INTERVIEW_STATUSES, true)) {
            throw new RuntimeException('INVALID_STATUS');
        }
        $note = $input['repNote'] ?? $input['note'] ?? null;
        $appointment = $input['appointmentLabel'] ?? null;
        $this->db->prepare(
            'UPDATE media_interview_requests
             SET status = :st, rep_note = COALESCE(:note, rep_note),
                 appointment_label = COALESCE(:appt, appointment_label)
             WHERE id = :id'
        )->execute(['st' => $status, 'note' => $note, 'appt' => $appointment, 'id' => $id]);

        $list = $this->listInterviews(['page' => 1, 'perPage' => 100]);
        foreach ($list['items'] as $item) {
            if ($item['id'] === $id) {
                return $item;
            }
        }
        return ['id' => $id, 'status' => $status];
    }

    // ------------------------------------------------------------------- laws
    public function listLaws(array $q): array
    {
        $page = max(1, (int) ($q['page'] ?? 1));
        $perPage = min(50, max(1, (int) ($q['perPage'] ?? 20)));
        $search = trim((string) ($q['q'] ?? ''));
        return $this->laws->list($page, $perPage, $search !== '' ? $search : null);
    }

    public function getLaw(int $id): array
    {
        return $this->laws->show($id);
    }

    public function patchLaw(int $id, array $input): array
    {
        $stmt = $this->db->prepare('SELECT id FROM laws WHERE id = :id');
        $stmt->execute(['id' => $id]);
        if (!$stmt->fetch()) {
            throw new RuntimeException('LAW_NOT_FOUND');
        }
        $fields = [];
        $params = ['id' => $id];
        if (array_key_exists('summary', $input)) {
            $fields[] = 'summary = :summary';
            $params['summary'] = (string) $input['summary'];
        }
        if (array_key_exists('status', $input)) {
            $fields[] = 'status = :status';
            $params['status'] = (string) $input['status'];
        }
        if (array_key_exists('title', $input) && trim((string) $input['title']) !== '') {
            $fields[] = 'title = :title';
            $params['title'] = trim((string) $input['title']);
        }
        if ($fields === []) {
            throw new RuntimeException('VALIDATION');
        }
        $this->db->prepare('UPDATE laws SET ' . implode(', ', $fields) . ' WHERE id = :id')
            ->execute($params);
        return $this->laws->show($id);
    }

    public function syncLaws(): array
    {
        return $this->laws->sync();
    }

    public function recentSyncRuns(): array
    {
        $summary = [
            'totalLaws' => (int) ($this->db->query('SELECT COUNT(*) FROM laws')->fetchColumn() ?: 0),
            'maxSourceId' => (int) ($this->db->query('SELECT COALESCE(MAX(CAST(source_id AS UNSIGNED)), 0) FROM laws')->fetchColumn() ?: 0),
            'pendingRewrite' => (int) ($this->db->query("SELECT COUNT(*) FROM laws WHERE text_rewritten_at IS NULL AND body_text IS NOT NULL AND TRIM(body_text) <> ''")->fetchColumn() ?: 0),
            'cronSchedule' => 'هر شب ساعت ۰۰:۰۰ (تهران)',
            'lastSuccessAt' => null,
        ];

        if (!$this->tableExists('law_sync_runs')) {
            return ['summary' => $summary, 'items' => []];
        }

        $lastSuccess = $this->db->query(
            "SELECT finished_at FROM law_sync_runs WHERE status = 'success' ORDER BY id DESC LIMIT 1"
        )->fetchColumn();
        $summary['lastSuccessAt'] = $lastSuccess ? (string) $lastSuccess : null;

        $rows = $this->db->query(
            'SELECT id, started_at, finished_at, status, trigger_type, pages_scanned,
                    start_source_id, end_source_id, laws_found, laws_saved,
                    ai_rewritten_count, error_message, details_json
             FROM law_sync_runs ORDER BY id DESC LIMIT 20'
        )->fetchAll() ?: [];

        return [
            'summary' => $summary,
            'items' => array_map(static function (array $r): array {
                $started = (string) ($r['started_at'] ?? '');
                $finished = $r['finished_at'] ?? null;
                $durationSec = null;
                if ($started !== '' && !empty($finished)) {
                    $t1 = strtotime($started);
                    $t2 = strtotime((string) $finished);
                    if ($t1 !== false && $t2 !== false && $t2 >= $t1) {
                        $durationSec = $t2 - $t1;
                    }
                }
                $details = null;
                if (!empty($r['details_json'])) {
                    $decoded = json_decode((string) $r['details_json'], true);
                    if (is_array($decoded)) {
                        $details = $decoded;
                    }
                }
                return [
                    'id' => (int) $r['id'],
                    'startedAt' => $started,
                    'finishedAt' => $finished,
                    'durationSeconds' => $durationSec,
                    'status' => (string) $r['status'],
                    'triggerType' => (string) ($r['trigger_type'] ?? 'manual'),
                    'pagesScanned' => (int) ($r['pages_scanned'] ?? 0),
                    'startSourceId' => $r['start_source_id'] !== null ? (int) $r['start_source_id'] : null,
                    'endSourceId' => $r['end_source_id'] !== null ? (int) $r['end_source_id'] : null,
                    'lawsFound' => (int) ($r['laws_found'] ?? 0),
                    'lawsSaved' => (int) ($r['laws_saved'] ?? 0),
                    'aiRewrittenCount' => (int) ($r['ai_rewritten_count'] ?? 0),
                    'errorMessage' => $r['error_message'] ?? null,
                    'details' => $details,
                ];
            }, $rows),
        ];
    }

    public function reportSyncRuns(): array
    {
        $totalReports = $this->tableExists('research_reports')
            ? (int) ($this->db->query('SELECT COUNT(*) FROM research_reports')->fetchColumn() ?: 0)
            : 0;
        $latestSourceId = $this->tableExists('research_reports')
            ? (int) ($this->db->query('SELECT COALESCE(MAX(CAST(source_id AS UNSIGNED)), 0) FROM research_reports')->fetchColumn() ?: 0)
            : 0;

        $summary = [
            'totalReports' => $totalReports,
            'maxSourceId' => $latestSourceId,
            'cronSchedule' => 'هر شب ساعت ۰۱:۰۰ (تهران)',
            'lastSuccessAt' => null,
        ];

        if (!$this->tableExists('report_sync_runs')) {
            return ['summary' => $summary, 'items' => []];
        }

        $lastSuccess = $this->db->query(
            "SELECT finished_at FROM report_sync_runs WHERE status = 'success' ORDER BY id DESC LIMIT 1"
        )->fetchColumn();
        $summary['lastSuccessAt'] = $lastSuccess ? (string) $lastSuccess : null;

        $rows = $this->db->query(
            'SELECT id, started_at, finished_at, status, pages_scanned,
                    reports_found, reports_saved, error_message
             FROM report_sync_runs ORDER BY id DESC LIMIT 20'
        )->fetchAll() ?: [];

        return [
            'summary' => $summary,
            'items' => array_map(static function (array $r): array {
                $started = (string) ($r['started_at'] ?? '');
                $finished = $r['finished_at'] ?? null;
                $durationSec = null;
                if ($started !== '' && !empty($finished)) {
                    $t1 = strtotime($started);
                    $t2 = strtotime((string) $finished);
                    if ($t1 !== false && $t2 !== false && $t2 >= $t1) {
                        $durationSec = $t2 - $t1;
                    }
                }
                return [
                    'id' => (int) $r['id'],
                    'startedAt' => $started,
                    'finishedAt' => $finished,
                    'durationSeconds' => $durationSec,
                    'status' => (string) $r['status'],
                    'pagesScanned' => (int) ($r['pages_scanned'] ?? 0),
                    'reportsFound' => (int) ($r['reports_found'] ?? 0),
                    'reportsSaved' => (int) ($r['reports_saved'] ?? 0),
                    'errorMessage' => $r['error_message'] ?? null,
                ];
            }, $rows),
        ];
    }

    // ---------------------------------------------------------- law-game analytics
    public function lawGameAnalytics(): array
    {
        $out = [
            'attempts' => 0,
            'completed' => 0,
            'avgCombo' => 0.0,
            'avgXp' => 0.0,
            'byLevel' => [],
            'recentAttempts' => [],
        ];
        if (!$this->tableExists('law_game_attempts')) {
            return $out;
        }
        $out['attempts'] = (int) $this->db->query('SELECT COUNT(*) FROM law_game_attempts')->fetchColumn();
        $out['completed'] = (int) $this->db->query(
            "SELECT COUNT(*) FROM law_game_attempts WHERE status='completed'"
        )->fetchColumn();
        $out['avgCombo'] = round((float) $this->db->query(
            'SELECT COALESCE(AVG(combo_max),0) FROM law_game_attempts'
        )->fetchColumn(), 1);
        $out['avgXp'] = round((float) $this->db->query(
            'SELECT COALESCE(AVG(xp_earned),0) FROM law_game_attempts'
        )->fetchColumn(), 1);

        $byLevel = $this->db->query(
            'SELECT a.level_id, l.title,
                    COUNT(*) AS attempts,
                    SUM(CASE WHEN a.status=\'completed\' THEN 1 ELSE 0 END) AS completed,
                    ROUND(AVG(a.combo_max),1) AS avg_combo
             FROM law_game_attempts a
             LEFT JOIN law_game_levels l ON l.id = a.level_id
             GROUP BY a.level_id, l.title
             ORDER BY attempts DESC
             LIMIT 20'
        )->fetchAll() ?: [];
        foreach ($byLevel as $row) {
            $out['byLevel'][] = [
                'levelId' => (int) $row['level_id'],
                'title' => (string) ($row['title'] ?? ('مرحله ' . $row['level_id'])),
                'attempts' => (int) $row['attempts'],
                'completed' => (int) $row['completed'],
                'avgCombo' => (float) $row['avg_combo'],
            ];
        }

        $recent = $this->db->query(
            'SELECT a.id, a.user_id, a.level_id, a.status, a.xp_earned, a.combo_max, a.created_at,
                    u.first_name, u.last_name, l.title AS level_title
             FROM law_game_attempts a
             LEFT JOIN users u ON u.id = a.user_id
             LEFT JOIN law_game_levels l ON l.id = a.level_id
             ORDER BY a.id DESC LIMIT 15'
        )->fetchAll() ?: [];
        foreach ($recent as $row) {
            $out['recentAttempts'][] = [
                'id' => (int) $row['id'],
                'userName' => trim(($row['first_name'] ?? '') . ' ' . ($row['last_name'] ?? '')),
                'levelTitle' => (string) ($row['level_title'] ?? ''),
                'status' => (string) $row['status'],
                'xpEarned' => (int) ($row['xp_earned'] ?? 0),
                'comboMax' => (int) ($row['combo_max'] ?? 0),
                'createdAt' => (string) ($row['created_at'] ?? ''),
            ];
        }

        return $out;
    }

    /** @param array<string,mixed> $row */
    private function serializeMedia(array $row): array
    {
        return [
            'id' => (int) $row['id'],
            'userId' => (int) $row['user_id'],
            'name' => (string) $row['name'],
            'mediaType' => (string) $row['media_type'],
            'responsibleName' => (string) $row['responsible_name'],
            'province' => (string) $row['province'],
            'city' => (string) $row['city'],
            'licenseNumber' => (string) ($row['license_number'] ?? ''),
            'licenseIssuer' => (string) ($row['license_issuer'] ?? ''),
            'licenseExpiry' => (string) ($row['license_expiry'] ?? ''),
            'licensePath' => $row['license_path'] ?? null,
            'logoPath' => $row['logo_path'] ?? null,
            'description' => (string) ($row['description'] ?? ''),
            'verificationStatus' => (string) $row['verification_status'],
            'statusNote' => (string) ($row['status_note'] ?? ''),
            'ownerName' => trim(($row['first_name'] ?? '') . ' ' . ($row['last_name'] ?? '')),
            'ownerPhone' => $row['phone_number'] ?? null,
            'postsCount' => (int) ($row['posts_count'] ?? 0),
            'createdAt' => (string) ($row['created_at'] ?? ''),
        ];
    }

    private function tableExists(string $table): bool
    {
        $stmt = $this->db->prepare(
            'SELECT COUNT(*) FROM information_schema.TABLES
             WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = :t'
        );
        $stmt->execute(['t' => $table]);
        return (int) $stmt->fetchColumn() > 0;
    }
}
