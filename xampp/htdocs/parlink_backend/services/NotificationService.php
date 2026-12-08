<?php

declare(strict_types=1);

namespace Parlink\Services;

use Parlink\Models\RepAppSettings;
use Parlink\Models\UserNotification;
use PDO;
use RuntimeException;

final class NotificationService
{
    public function __construct(
        private readonly UserNotification $notifications,
        private readonly RepAppSettings $settings,
        private readonly PDO $db,
        private readonly ?PushNotificationService $pushService = null,
    ) {
    }

    /** @return array{notifications: list<array<string, mixed>>, unreadCount: int} */
    public function inbox(array $user): array
    {
        $userId = (int) ($user['id'] ?? 0);
        $this->syncOfficeEvents($user);
        $rows = $this->notifications->listForUser($userId);
        return [
            'notifications' => array_map([$this, 'present'], $rows),
            'unreadCount' => $this->notifications->unreadCount($userId),
        ];
    }

    public function markRead(array $user, int $id): array
    {
        $userId = (int) ($user['id'] ?? 0);
        $row = $this->notifications->findByIdForUser($userId, $id);
        if ($row === null) {
            throw new RuntimeException('NOTIF_NOT_FOUND');
        }
        $this->notifications->markRead($userId, $id);
        $fresh = $this->notifications->findByIdForUser($userId, $id) ?? $row;
        return [
            'notification' => $this->present($fresh),
            'unreadCount' => $this->notifications->unreadCount($userId),
        ];
    }

    public function markAllRead(array $user): array
    {
        $userId = (int) ($user['id'] ?? 0);
        $this->notifications->markAllRead($userId);
        return [
            'unreadCount' => 0,
            'notifications' => array_map(
                [$this, 'present'],
                $this->notifications->listForUser($userId)
            ),
        ];
    }

    /** @return array<string, mixed> */
    public function getSettings(array $user): array
    {
        $row = $this->settings->getOrCreate((int) $user['id']);
        return ['settings' => $this->presentSettings($row)];
    }

    /** @return array<string, mixed> */
    public function updateSettings(array $user, array $body): array
    {
        $map = [
            'notifyOnRequests' => 'notify_on_requests',
            'notifyOnMessages' => 'notify_on_messages',
            'notifyOnSessions' => 'notify_on_sessions',
            'notifyOnDigest' => 'notify_on_digest',
            'privateMode' => 'private_mode',
        ];
        $fields = [];
        foreach ($map as $camel => $col) {
            if (array_key_exists($camel, $body)) {
                $fields[$col] = filter_var($body[$camel], FILTER_VALIDATE_BOOLEAN);
            }
        }
        if ($fields === []) {
            throw new RuntimeException('VALIDATION_EMPTY');
        }
        $row = $this->settings->update((int) $user['id'], $fields);
        return ['settings' => $this->presentSettings($row)];
    }

    /** آیا حالت خصوصی برای این کاربر فعال است (برای صفحه عمومی). */
    public function isPrivateMode(int $userId): bool
    {
        $row = $this->settings->findByUserId($userId);
        return $row !== null && !empty($row['private_mode']);
    }

    /**
     * ثبت اعلان برای یک کاربر (با احترام به ترجیح اختیاری).
     *
     * @param 'notifyOnRequests'|'notifyOnMessages'|'notifyOnSessions'|'notifyOnDigest'|null $prefKey
     */
    public function notifyUser(
        int $userId,
        string $category,
        string $title,
        string $body,
        string $refKind,
        string $refId,
        string $dedupeKey,
        ?string $prefKey = null,
    ): void {
        if ($userId <= 0 || $dedupeKey === '') {
            return;
        }
        if ($prefKey !== null && !$this->prefEnabled($userId, $prefKey)) {
            return;
        }
        try {
            $this->notifications->upsertDedupe([
                'userId' => $userId,
                'category' => $category,
                'title' => $title,
                'body' => mb_substr($body, 0, 400),
                'refKind' => $refKind,
                'refId' => $refId,
                'dedupeKey' => $dedupeKey,
            ]);

            if ($this->pushService !== null) {
                $this->pushService->sendToUser($userId, $title, $body, [
                    'category' => $category,
                    'refKind' => $refKind,
                    'refId' => $refId,
                ]);
            }
        } catch (\Throwable) {
            // اعلان نباید جریان اصلی را قطع کند
        }
    }

    /**
     * اعلان به نماینده و مسئولان دفتر همان حوزه.
     *
     * @param 'notifyOnRequests'|'notifyOnMessages'|null $prefKey
     */
    public function notifyOfficeStaff(
        int $repUserId,
        string $category,
        string $title,
        string $body,
        string $refKind,
        string $refId,
        string $dedupeKey,
        ?string $prefKey = 'notifyOnRequests',
    ): void {
        if ($repUserId <= 0) {
            return;
        }
        foreach ($this->officeRecipientIds($repUserId) as $uid) {
            $this->notifyUser(
                $uid,
                $category,
                $title,
                $body,
                $refKind,
                $refId,
                $dedupeKey . ':u' . $uid,
                $prefKey,
            );
        }
    }

    /** اعلان پست جدید صفحه عمومی به دنبال‌کنندگان. */
    public function notifyFollowersOfRep(
        int $repUserId,
        string $title,
        string $body,
        string $refKind,
        string $refId,
        string $dedupeKey,
    ): void {
        if ($repUserId <= 0 || !$this->tableExists('rep_page_followers')) {
            return;
        }
        try {
            $stmt = $this->db->prepare(
                'SELECT user_id FROM rep_page_followers WHERE rep_user_id = :rid LIMIT 500'
            );
            $stmt->execute(['rid' => $repUserId]);
            foreach ($stmt->fetchAll() ?: [] as $row) {
                $uid = (int) ($row['user_id'] ?? 0);
                if ($uid <= 0 || $uid === $repUserId) {
                    continue;
                }
                $this->notifyUser(
                    $uid,
                    'activities',
                    $title,
                    $body,
                    $refKind,
                    $refId,
                    $dedupeKey . ':u' . $uid,
                    null,
                );
            }
        } catch (\Throwable) {
        }
    }

    /** @return list<int> */
    private function officeRecipientIds(int $repUserId): array
    {
        $ids = [$repUserId];
        try {
            $stmt = $this->db->prepare(
                "SELECT id FROM users
                 WHERE role = 'office_chief'
                   AND supervisor_user_id = :rid
                   AND is_active = 1
                   AND deleted_at IS NULL"
            );
            $stmt->execute(['rid' => $repUserId]);
            foreach ($stmt->fetchAll() ?: [] as $row) {
                $id = (int) ($row['id'] ?? 0);
                if ($id > 0) {
                    $ids[] = $id;
                }
            }
        } catch (\Throwable) {
        }
        return array_values(array_unique($ids));
    }

    private function prefEnabled(int $userId, string $prefKey): bool
    {
        $settings = $this->presentSettings($this->settings->getOrCreate($userId));
        return !empty($settings[$prefKey]);
    }

    private function syncOfficeEvents(array $user): void
    {
        $role = (string) ($user['role'] ?? '');
        if (!in_array($role, ['representative', 'office_chief', 'admin'], true)) {
            return;
        }
        $settings = $this->presentSettings($this->settings->getOrCreate((int) $user['id']));
        try {
            $repId = $this->resolveOfficeRepId($user);
        } catch (RuntimeException) {
            return;
        }
        $userId = (int) $user['id'];

        if ($settings['notifyOnRequests']) {
            $this->syncPendingContacts($userId, $repId);
            $this->syncPendingCases($userId, $repId);
            $this->syncPendingMedia($userId, $repId);
            $this->syncPendingSuggestions($userId, $repId);
            $this->syncPendingSupport($userId, $repId);
        }
        if ($settings['notifyOnMessages']) {
            $this->syncUnreadChats($userId, $repId);
        }
    }

    private function syncPendingSuggestions(int $userId, int $repId): void
    {
        if (!$this->tableExists('suggestions')) {
            return;
        }
        // پیشنهادهای منتشرشدهٔ تازه که هنوز رسیدگی نشده‌اند
        $hasRepStatus = $this->columnExists('suggestions', 'rep_status');
        $statusClause = $hasRepStatus
            ? "AND (s.rep_status IS NULL OR s.rep_status IN ('fresh', 'reviewing'))"
            : '';
        try {
            $stmt = $this->db->prepare(
                "SELECT s.id, s.title
                 FROM suggestions s
                 WHERE s.status = 'published'
                   {$statusClause}
                 ORDER BY s.id DESC LIMIT 20"
            );
            $stmt->execute();
            foreach ($stmt->fetchAll() ?: [] as $row) {
                $this->notifications->upsertDedupe([
                    'userId' => $userId,
                    'category' => 'citizens',
                    'title' => 'پیشنهاد مردمی برای بررسی',
                    'body' => (string) ($row['title'] ?? ''),
                    'refKind' => 'suggestion',
                    'refId' => (string) $row['id'],
                    'dedupeKey' => 'suggestion:' . $row['id'],
                ]);
            }
        } catch (\Throwable) {
        }
    }

    private function syncPendingSupport(int $userId, int $repId): void
    {
        if (!$this->tableExists('support_requests')) {
            return;
        }
        try {
            $stmt = $this->db->prepare(
                "SELECT id, tracking_code, category
                 FROM support_requests
                 WHERE representative_id = :rid
                   AND status IN ('under_review', 'submitted')
                 ORDER BY id DESC LIMIT 20"
            );
            $stmt->execute(['rid' => $repId]);
            foreach ($stmt->fetchAll() ?: [] as $row) {
                $this->notifications->upsertDedupe([
                    'userId' => $userId,
                    'category' => 'citizens',
                    'title' => 'درخواست حمایتی جدید',
                    'body' => (string) ($row['tracking_code'] ?? $row['id']),
                    'refKind' => 'support',
                    'refId' => (string) $row['id'],
                    'dedupeKey' => 'support:' . $row['id'],
                ]);
            }
        } catch (\Throwable) {
        }
    }

    private function columnExists(string $table, string $column): bool
    {
        static $cache = [];
        $key = $table . '.' . $column;
        if (isset($cache[$key])) {
            return $cache[$key];
        }
        $stmt = $this->db->prepare(
            'SELECT 1 FROM information_schema.columns
             WHERE table_schema = DATABASE() AND table_name = :t AND column_name = :c LIMIT 1'
        );
        $stmt->execute(['t' => $table, 'c' => $column]);
        $cache[$key] = (bool) $stmt->fetchColumn();
        return $cache[$key];
    }

    private function syncPendingContacts(int $userId, int $repId): void
    {
        if (!$this->tableExists('contact_requests')) {
            return;
        }
        $stmt = $this->db->prepare(
            "SELECT id, tracking_code, subject, created_at
             FROM contact_requests
             WHERE representative_id = :rid
               AND status IN ('pending_review', 'under_review')
             ORDER BY id DESC LIMIT 30"
        );
        $stmt->execute(['rid' => $repId]);
        foreach ($stmt->fetchAll() ?: [] as $row) {
            $this->notifications->upsertDedupe([
                'userId' => $userId,
                'category' => 'citizens',
                'title' => 'درخواست ارتباط جدید',
                'body' => 'پیگیری درخواست ' . (string) ($row['tracking_code'] ?? $row['id']),
                'refKind' => 'contact',
                'refId' => (string) $row['id'],
                'dedupeKey' => 'contact:' . $row['id'],
            ]);
        }
    }

    private function syncPendingCases(int $userId, int $repId): void
    {
        if (!$this->tableExists('office_citizen_cases')) {
            return;
        }
        $stmt = $this->db->prepare(
            "SELECT id, title, tracking_code
             FROM office_citizen_cases
             WHERE rep_user_id = :rid
               AND status IN ('pending', 'reviewing')
             ORDER BY id DESC LIMIT 30"
        );
        $stmt->execute(['rid' => $repId]);
        foreach ($stmt->fetchAll() ?: [] as $row) {
            $this->notifications->upsertDedupe([
                'userId' => $userId,
                'category' => 'citizens',
                'title' => 'درخواست مردمی جدید',
                'body' => (string) ($row['title'] ?: $row['tracking_code']),
                'refKind' => 'request',
                'refId' => (string) $row['id'],
                'dedupeKey' => 'case:' . $row['id'],
            ]);
        }
    }

    private function syncPendingMedia(int $userId, int $repId): void
    {
        if (!$this->tableExists('media_interview_requests')) {
            return;
        }
        $stmt = $this->db->prepare(
            "SELECT i.id, i.subject, m.name AS media_name
             FROM media_interview_requests i
             LEFT JOIN media_organizations m ON m.id = i.media_id
             WHERE i.rep_user_id = :rid AND i.status = 'pending'
             ORDER BY i.id DESC LIMIT 20"
        );
        $stmt->execute(['rid' => $repId]);
        foreach ($stmt->fetchAll() ?: [] as $row) {
            $media = (string) ($row['media_name'] ?? 'رسانه');
            $this->notifications->upsertDedupe([
                'userId' => $userId,
                'category' => 'citizens',
                'title' => 'درخواست مصاحبه رسانه',
                'body' => $media . ' — ' . (string) ($row['subject'] ?? ''),
                'refKind' => 'media',
                'refId' => (string) $row['id'],
                'dedupeKey' => 'media:' . $row['id'],
            ]);
        }
    }

    private function syncUnreadChats(int $userId, int $repId): void
    {
        if (!$this->tableExists('office_chat_messages')) {
            return;
        }
        // آخرین پیام از شهروند که هنوز پاسخ دفتر بعد از آن نیامده — تقریبی با آخرین پیام شهروند
        $stmt = $this->db->prepare(
            'SELECT m.citizen_user_id, m.id AS last_id, m.body AS last_body
             FROM office_chat_messages m
             INNER JOIN (
                 SELECT citizen_user_id, MAX(id) AS max_id
                 FROM office_chat_messages
                 WHERE representative_user_id = :rid
                   AND sender_user_id = citizen_user_id
                   AND seen_at IS NULL
                 GROUP BY citizen_user_id
             ) t ON t.max_id = m.id
             WHERE m.seen_at IS NULL
             ORDER BY m.id DESC
             LIMIT 20'
        );
        $stmt->execute(['rid' => $repId]);
        foreach ($stmt->fetchAll() ?: [] as $row) {
            $cid = (int) $row['citizen_user_id'];
            $lastId = (int) $row['last_id'];
            // اگر بعد از این پیام، دفتر جواب داده، اعلان نساز
            $check = $this->db->prepare(
                'SELECT COUNT(*) FROM office_chat_messages
                 WHERE representative_user_id = :rid AND citizen_user_id = :cid
                   AND sender_user_id = :rid AND id > :last_id'
            );
            $check->execute(['rid' => $repId, 'cid' => $cid, 'last_id' => $lastId]);
            if ((int) $check->fetchColumn() > 0) {
                continue;
            }
            $this->notifications->upsertDedupe([
                'userId' => $userId,
                'category' => 'messages',
                'title' => 'پیام جدید از شهروند',
                'body' => mb_substr((string) ($row['last_body'] ?? ''), 0, 160),
                'refKind' => 'conversation',
                'refId' => (string) $cid,
                'dedupeKey' => 'chat:' . $cid . ':' . $lastId,
            ]);
        }
    }

    private function resolveOfficeRepId(array $user): int
    {
        $role = (string) ($user['role'] ?? '');
        $uid = (int) ($user['id'] ?? 0);
        if ($role === 'representative' || $role === 'admin') {
            return $uid;
        }
        if ($role === 'office_chief') {
            $supervisor = isset($user['supervisor_user_id']) && $user['supervisor_user_id'] !== null
                ? (int) $user['supervisor_user_id']
                : 0;
            if ($supervisor <= 0) {
                $stmt = $this->db->prepare(
                    'SELECT supervisor_user_id FROM users WHERE id = :id LIMIT 1'
                );
                $stmt->execute(['id' => $uid]);
                $supervisor = (int) ($stmt->fetchColumn() ?: 0);
            }
            if ($supervisor <= 0) {
                throw new RuntimeException('FORBIDDEN');
            }
            return $supervisor;
        }
        throw new RuntimeException('FORBIDDEN');
    }

    private function tableExists(string $table): bool
    {
        static $cache = [];
        if (isset($cache[$table])) {
            return $cache[$table];
        }
        $stmt = $this->db->prepare(
            'SELECT 1 FROM information_schema.tables
             WHERE table_schema = DATABASE() AND table_name = :t LIMIT 1'
        );
        $stmt->execute(['t' => $table]);
        $cache[$table] = (bool) $stmt->fetchColumn();
        return $cache[$table];
    }

    /** @param array<string, mixed> $row */
    private function present(array $row): array
    {
        $createdAt = (string) ($row['created_at'] ?? '');
        $ts = $createdAt !== '' ? strtotime($createdAt) : false;
        return [
            'id' => (int) $row['id'],
            'category' => (string) ($row['category'] ?? 'system'),
            'title' => (string) ($row['title'] ?? ''),
            'body' => (string) ($row['body'] ?? ''),
            'refKind' => (string) ($row['ref_kind'] ?? ''),
            'refId' => (string) ($row['ref_id'] ?? ''),
            'read' => !empty($row['is_read']),
            'createdAt' => $createdAt,
            'timeLabel' => $ts === false ? $createdAt : date('Y-m-d H:i', $ts),
        ];
    }

    /** @param array<string, mixed> $row */
    private function presentSettings(array $row): array
    {
        return [
            'notifyOnRequests' => !empty($row['notify_on_requests']),
            'notifyOnMessages' => !empty($row['notify_on_messages']),
            'notifyOnSessions' => !empty($row['notify_on_sessions']),
            'notifyOnDigest' => !empty($row['notify_on_digest']),
            'privateMode' => !empty($row['private_mode']),
        ];
    }

    public function broadcast(string $title, string $body, string $category = 'system', string $target = 'all'): int
    {
        $sql = 'SELECT id FROM users WHERE is_active = 1';
        if ($target === 'citizens') {
            $sql .= " AND role = 'citizen'";
        } elseif ($target === 'representatives') {
            $sql .= " AND role = 'representative'";
        }
        $stmt = $this->db->query($sql);
        $userIds = $stmt->fetchAll(PDO::FETCH_COLUMN) ?: [];
        $count = 0;
        foreach ($userIds as $uid) {
            $dedupe = 'broadcast:' . uniqid('', true) . ':' . $uid;
            $this->notifyUser((int) $uid, $category, $title, $body, 'broadcast', '0', $dedupe);
            $count++;
        }
        return $count;
    }

    /** @return array{notifications: list<array<string, mixed>>} */
    public function adminListRecent(int $limit = 50): array
    {
        $rows = $this->notifications->listRecent($limit);
        return [
            'notifications' => array_map(function (array $r): array {
                $item = $this->present($r);
                $item['fullName'] = (string) ($r['full_name'] ?? '');
                $item['phoneNumber'] = (string) ($r['phone_number'] ?? '');
                $item['role'] = (string) ($r['role'] ?? '');
                $item['userId'] = (int) ($r['user_id'] ?? 0);
                return $item;
            }, $rows),
        ];
    }
}

