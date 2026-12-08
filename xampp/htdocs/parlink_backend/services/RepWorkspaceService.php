<?php

declare(strict_types=1);

namespace Parlink\Services;

use Parlink\Models\FieldNews;
use PDO;
use Parlink\Models\RepDomain;
use Parlink\Models\RepHotTopic;
use Parlink\Models\RepPost;
use Parlink\Models\ResearchReport;
use RuntimeException;

/**
 * فضای کار نماینده:
 *  - صفحه عمومی (شبکه‌ اجتماعی‌طور): پست عام + لایو ذخیره‌شده + دنبال‌کننده
 *  - فضای همکاران: تجربه‌های مشترک نمایندگان درباره یک موضوع (مثلاً انرژی)
 *  - موضوعات پرتکرار بین نمایندگان
 *  - حوزه تخصصی + گزارش مرکز پژوهش‌ها + اخبار حوزه
 */
final class RepWorkspaceService
{
    public function __construct(
        private readonly RepPost $posts,
        private readonly RepHotTopic $hotTopics,
        private readonly RepDomain $domains,
        private readonly ResearchReport $reports,
        private readonly FieldNews $news,
        private readonly PDO $db,
        private readonly array $config = [],
        private readonly ?NotificationService $notifications = null,
    ) {
    }

    /** فهرست صفحات عمومی نمایندگان — برای انتخاب در اپ شهروندان/رسانه‌ها. */
    public function listRepPages(int $limit = 60): array
    {
        $stmt = $this->db->prepare(
            'SELECT u.id AS rep_user_id, u.first_name, u.last_name,
                    d.label AS domain_label,
                    (SELECT COUNT(*) FROM rep_page_followers f WHERE f.rep_user_id = u.id) AS follower_count
             FROM users u
             LEFT JOIN representative_workspace w ON w.user_id = u.id
             LEFT JOIN rep_domains d ON d.id = w.domain_id
             WHERE u.role = :role AND u.is_active = 1
             ORDER BY follower_count DESC, u.id ASC
             LIMIT :limit'
        );
        $stmt->bindValue('role', 'representative');
        $stmt->bindValue('limit', $limit, PDO::PARAM_INT);
        $stmt->execute();
        return $stmt->fetchAll();
    }

    // ------------------------------------------------------------------
    // صفحه عمومی نماینده
    // ------------------------------------------------------------------

    public function publicPage(int $repUserId, ?int $viewerId): array
    {
        $feedRows = $this->posts->listPublicForRep($repUserId, 50, $viewerId, ['feed']);
        $activityRows = $this->posts->listPublicForRep($repUserId, 40, $viewerId, ['activity', 'report']);
        $workspace = $this->domains->ensureWorkspace($repUserId);

        $posts = [];
        $videos = [];
        foreach ($feedRows as $r) {
            $formatted = $this->formatPost($r, $viewerId);
            if (($r['kind'] ?? '') === 'video') {
                $videos[] = $formatted;
            } else {
                $posts[] = $formatted;
            }
        }

        $activities = [];
        $reports = [];
        foreach ($activityRows as $r) {
            $formatted = $this->formatPost($r, $viewerId);
            if (($r['channel'] ?? '') === 'report') {
                $reports[] = $formatted;
            } else {
                $activities[] = $formatted;
            }
        }

        $lives = array_map(
            fn (array $r) => $this->formatPost($r, $viewerId),
            $this->posts->listLivesForRep($repUserId, 40)
        );

        $bioStmt = $this->db->prepare('SELECT bio FROM users WHERE id = :id AND deleted_at IS NULL LIMIT 1');
        $bioStmt->execute(['id' => $repUserId]);
        $bioRow = $bioStmt->fetch();

        return [
            'repUserId' => $repUserId,
            'domain' => $workspace['domain_label'] ?? null,
            'publicIntro' => $workspace['public_intro'] ?? null,
            'bio' => $bioRow !== false ? ($bioRow['bio'] ?? null) : null,
            'officeHours' => $workspace['office_hours'] ?? null,
            'commissionLabel' => $workspace['commission_label'] ?? null,
            'interestTags' => $this->decodeTags($workspace['interest_tags'] ?? null),
            'coverUrl' => $workspace['cover_url'] ?? null,
            'followerCount' => $this->posts->followerCount($repUserId),
            'isFollowing' => $viewerId !== null ? $this->isFollowing($repUserId, $viewerId) : false,
            'posts' => $posts,
            'videos' => $videos,
            'activities' => $activities,
            'reports' => $reports,
            'lives' => $lives,
            'savedLives' => $lives,
        ];
    }

    /**
     * @param array{id?:int|string, role?:string, supervisor_user_id?:int|string|null} $user
     */
    public function resolvePageOwnerId(array $user): int
    {
        $role = (string) ($user['role'] ?? '');
        $selfId = (int) ($user['id'] ?? 0);
        if ($role === 'office_chief') {
            $supervisorId = isset($user['supervisor_user_id']) && $user['supervisor_user_id'] !== null
                ? (int) $user['supervisor_user_id']
                : 0;
            if ($supervisorId <= 0) {
                // fallback: load from DB
                $stmt = $this->db->prepare(
                    'SELECT supervisor_user_id FROM users WHERE id = :id LIMIT 1'
                );
                $stmt->execute(['id' => $selfId]);
                $row = $stmt->fetch();
                $supervisorId = (int) ($row['supervisor_user_id'] ?? 0);
            }
            if ($supervisorId <= 0) {
                throw new RuntimeException('NO_SUPERVISOR');
            }
            return $supervisorId;
        }
        return $selfId;
    }

    public function createPost(
        int $actorUserId,
        array $body,
        ?int $pageOwnerId = null,
        ?int $authorUserId = null,
        ?array $videoFile = null,
    ): array {
        $repUserId = $pageOwnerId ?? $actorUserId;
        $authorId = $authorUserId ?? $actorUserId;
        $text = trim((string) ($body['body'] ?? ''));
        $scope = ($body['scope'] ?? 'public') === 'colleagues' ? 'colleagues' : 'public';
        $kind = in_array($body['kind'] ?? 'text', ['text', 'image', 'video', 'live'], true)
            ? (string) $body['kind'] : 'text';

        $mediaUrl = null;
        $mediaLabel = isset($body['mediaLabel']) ? trim((string) $body['mediaLabel']) : null;
        $channel = in_array($body['channel'] ?? 'feed', ['feed', 'activity', 'report'], true)
            ? (string) $body['channel'] : 'feed';

        if ($kind === 'video' || ($videoFile !== null && ($videoFile['error'] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_NO_FILE)) {
            $kind = 'video';
            $channel = 'feed';
            $stored = $this->storeVideoUpload($videoFile ?? [], $actorUserId);
            $mediaUrl = $stored['url'];
            if ($mediaLabel === null || $mediaLabel === '') {
                $mediaLabel = $stored['label'];
            }
        }

        $liveStatus = null;
        $scheduledAt = null;
        if ($kind === 'live') {
            $channel = 'feed';
            $statusRaw = strtolower(trim((string) ($body['liveStatus'] ?? $body['live_status'] ?? 'ended')));
            $liveStatus = in_array($statusRaw, ['live', 'ended', 'scheduled'], true) ? $statusRaw : 'ended';
            if (isset($body['scheduledAt']) || isset($body['scheduled_at'])) {
                $rawSched = trim((string) ($body['scheduledAt'] ?? $body['scheduled_at']));
                $ts = $rawSched !== '' ? strtotime($rawSched) : false;
                $scheduledAt = $ts !== false ? date('Y-m-d H:i:s', $ts) : null;
                if ($scheduledAt !== null && $liveStatus === 'ended') {
                    $liveStatus = 'scheduled';
                }
            }
        }

        $activityCategory = null;
        $activityStatus = null;
        $timelineJson = null;
        $attachmentUrl = null;
        $attachmentLabel = null;
        $chaptersJson = null;
        if (in_array($channel, ['activity', 'report'], true)) {
            $catRaw = strtolower(trim((string) ($body['activityCategory'] ?? $body['category'] ?? '')));
            if (in_array($catRaw, ['meeting', 'followup', 'visit', 'session', 'other'], true)) {
                $activityCategory = $catRaw === 'session' ? 'meeting' : $catRaw;
            }
            $stRaw = strtolower(trim((string) ($body['activityStatus'] ?? $body['status'] ?? '')));
            if (in_array($stRaw, ['in_progress', 'held', 'published', 'done'], true)) {
                $activityStatus = $stRaw;
            }
            if (isset($body['timeline']) && is_array($body['timeline'])) {
                $timelineJson = json_encode(array_values($body['timeline']), JSON_UNESCAPED_UNICODE);
            } elseif (isset($body['timelineJson']) && is_string($body['timelineJson'])) {
                $timelineJson = $body['timelineJson'];
            }
            $attachmentUrl = isset($body['attachmentUrl']) ? trim((string) $body['attachmentUrl']) : null;
            if ($attachmentUrl === '') {
                $attachmentUrl = null;
            }
            $attachmentLabel = isset($body['attachmentLabel']) ? trim((string) $body['attachmentLabel']) : null;
            if ($attachmentLabel === '') {
                $attachmentLabel = null;
            }
        }
        if (isset($body['chapters']) && is_array($body['chapters'])) {
            $chaptersJson = json_encode(array_values($body['chapters']), JSON_UNESCAPED_UNICODE);
        }

        if ($kind === 'video') {
            if ($mediaUrl === null || $mediaUrl === '') {
                throw new RuntimeException('VIDEO_REQUIRED');
            }
            // کپشن اختیاری است؛ اگر خالی بود عنوان/برچسب فایل
            if ($text === '' && trim((string) ($body['title'] ?? '')) === '') {
                $text = $mediaLabel ?? 'ویدیو';
            }
        } elseif ($text === '' && trim((string) ($body['title'] ?? '')) === '') {
            throw new RuntimeException('VALIDATION_EMPTY');
        }

        $id = $this->posts->create([
            'repUserId' => $repUserId,
            'authorUserId' => $authorId,
            'scope' => $scope,
            'channel' => $channel,
            'kind' => $kind,
            'topic' => isset($body['topic']) ? trim((string) $body['topic']) : null,
            'title' => isset($body['title']) ? trim((string) $body['title']) : null,
            'body' => $text,
            'mediaLabel' => $mediaLabel,
            'mediaUrl' => $mediaUrl,
            'liveDurationMin' => isset($body['liveDurationMin']) ? (int) $body['liveDurationMin'] : null,
            'liveStatus' => $liveStatus,
            'activityCategory' => $activityCategory,
            'activityStatus' => $activityStatus,
            'timelineJson' => $timelineJson,
            'attachmentUrl' => $attachmentUrl,
            'attachmentLabel' => $attachmentLabel,
            'scheduledAt' => $scheduledAt,
            'chaptersJson' => $chaptersJson,
        ]);

        $row = $this->posts->findEnriched($id, $actorUserId);
        $formatted = $row !== null ? $this->formatPost($row) : [];
        if ($scope === 'public' && $channel === 'feed' && $id > 0) {
            $repName = trim(
                ((string) ($row['first_name'] ?? '')) . ' ' . ((string) ($row['last_name'] ?? ''))
            );
            if ($repName === '') {
                $repName = 'نماینده';
            }
            $kindLabel = match ($kind) {
                'live' => 'پخش زنده جدید',
                'video' => 'ویدیوی جدید',
                default => 'پست جدید',
            };
            $refKind = match ($kind) {
                'live' => 'live',
                'video' => 'video',
                default => 'post',
            };
            $this->notifications?->notifyFollowersOfRep(
                $repUserId,
                $kindLabel . ' از ' . $repName,
                mb_substr($text !== '' ? $text : (string) ($body['title'] ?? $kindLabel), 0, 160),
                $refKind,
                (string) $id,
                'rep-post:' . $id,
            );
        }
        return $formatted;
    }

    public function myPosts(int $repUserId, ?array $channels = ['feed']): array
    {
        return array_map(
            fn (array $r) => $this->formatPost($r),
            $this->posts->listMine($repUserId, 60, $channels)
        );
    }

    /** آپلود تصویر برای قرار دادن داخل متن گزارش/فعالیت. */
    public function uploadInlineImage(int $userId, array $file): array
    {
        if (($file['error'] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_OK) {
            throw new RuntimeException('IMAGE_UPLOAD_FAILED');
        }
        $tmpPath = (string) ($file['tmp_name'] ?? '');
        if ($tmpPath === '' || !is_uploaded_file($tmpPath)) {
            throw new RuntimeException('IMAGE_UPLOAD_FAILED');
        }
        if ((int) ($file['size'] ?? 0) > 8 * 1024 * 1024) {
            throw new RuntimeException('IMAGE_TOO_LARGE');
        }

        $finfo = new \finfo(FILEINFO_MIME_TYPE);
        $mime = $finfo->file($tmpPath) ?: '';
        $ext = match ($mime) {
            'image/jpeg' => 'jpg',
            'image/png' => 'png',
            'image/webp' => 'webp',
            default => throw new RuntimeException('IMAGE_INVALID_TYPE'),
        };

        $uploadDir = dirname(__DIR__) . '/uploads/rep-posts';
        if (!is_dir($uploadDir) && !mkdir($uploadDir, 0775, true) && !is_dir($uploadDir)) {
            throw new RuntimeException('IMAGE_UPLOAD_FAILED');
        }

        $filename = 'img_' . $userId . '_' . time() . '_' . bin2hex(random_bytes(4)) . '.' . $ext;
        $target = $uploadDir . DIRECTORY_SEPARATOR . $filename;
        if (!move_uploaded_file($tmpPath, $target)) {
            throw new RuntimeException('IMAGE_UPLOAD_FAILED');
        }

        $baseUrl = rtrim((string) ($this->config['public']['base_url'] ?? ''), '/');
        if ($baseUrl === '') {
            $baseUrl = 'https://parlinkapp.ir/parlink_backend';
        }

        return [
            'url' => $baseUrl . '/uploads/rep-posts/' . $filename,
            'mediaLabel' => (string) ($file['name'] ?? $filename),
        ];
    }

    public function listActivityReports(int $repUserId, ?int $viewerId = null): array
    {
        $rows = $this->posts->listPublicForRep($repUserId, 60, $viewerId, ['activity', 'report']);
        $activities = [];
        $reports = [];
        foreach ($rows as $r) {
            $formatted = $this->formatPost($r, $viewerId);
            if (($r['channel'] ?? '') === 'report') {
                $reports[] = $formatted;
            } else {
                $activities[] = $formatted;
            }
        }
        return ['activities' => $activities, 'reports' => $reports];
    }

    public function deletePost(int $repUserId, int $postId): void
    {
        $post = $this->posts->findById($postId);
        if ($post === null || (int) ($post['rep_user_id'] ?? 0) !== $repUserId) {
            throw new RuntimeException('POST_NOT_FOUND');
        }
        if (!$this->posts->delete($postId, $repUserId)) {
            throw new RuntimeException('POST_NOT_FOUND');
        }
        $this->deleteStoredMedia($post['media_url'] ?? null);
    }

    public function updatePost(int $repUserId, int $postId, array $body): array
    {
        $post = $this->posts->findById($postId);
        if ($post === null || (int) ($post['rep_user_id'] ?? 0) !== $repUserId) {
            throw new RuntimeException('POST_NOT_FOUND');
        }
        $oldStatus = (string) ($post['activity_status'] ?? '');
        $oldTimeline = (string) ($post['timeline_json'] ?? '');
        $this->posts->update($postId, $repUserId, $body);
        $updated = $this->posts->findEnriched($postId, $repUserId);
        $newStatus = (string) ($updated['activity_status'] ?? '');
        $newTimeline = (string) ($updated['timeline_json'] ?? '');

        if (($newStatus !== $oldStatus || $newTimeline !== $oldTimeline)
            && $this->notifications !== null
            && $this->tableExists('rep_followup_subscriptions')
        ) {
            try {
                $subStmt = $this->db->prepare(
                    'SELECT user_id FROM rep_followup_subscriptions WHERE post_id = :p'
                );
                $subStmt->execute(['p' => $postId]);
                $title = trim((string) ($updated['title'] ?? $post['title'] ?? 'گزارش/فعالیت نماینده'));
                $msg = $newStatus !== '' && $newStatus !== $oldStatus
                    ? "وضعیت «{$title}» به «{$newStatus}» تغییر یافت."
                    : "روند پیگیری «{$title}» به‌روزرسانی شد.";
                foreach ($subStmt->fetchAll(PDO::FETCH_COLUMN) as $subUserId) {
                    $this->notifications->sendNotification(
                        (int) $subUserId,
                        'به‌روزرسانی پیگیری نماینده',
                        $msg,
                        'rep_post',
                        (string) $postId
                    );
                }
            } catch (\Throwable) {
                // اعلان غیربحرانی است
            }
        }

        return $this->formatPost($updated ?: $post, $repUserId);
    }

    public function deleteComment(int $repUserId, int $commentId): bool
    {
        return $this->posts->deleteCommentByOwner($commentId, $repUserId);
    }

    public function pinPost(int $repUserId, int $postId, bool $pinned = true): array
    {
        $post = $this->posts->findById($postId);
        if ($post === null || (int) ($post['rep_user_id'] ?? 0) !== $repUserId) {
            throw new RuntimeException('POST_NOT_FOUND');
        }
        if (!$this->posts->setPinned($postId, $repUserId, $pinned)) {
            throw new RuntimeException('POST_NOT_FOUND');
        }
        $row = $this->posts->findEnriched($postId, null);
        return $row !== null ? $this->formatPost($row) : [];
    }

    public function getPost(int $postId, ?int $viewerId): array
    {
        $row = $this->posts->findEnriched($postId, $viewerId);
        if ($row === null || ($row['kind'] ?? '') === 'live') {
            throw new RuntimeException('POST_NOT_FOUND');
        }
        $comments = array_map(
            fn (array $c) => $this->formatComment($c),
            $this->posts->listComments($postId, $viewerId)
        );
        return [
            'post' => $this->formatPost($row, $viewerId),
            'comments' => $comments,
        ];
    }

    public function colleaguesFeed(?string $topic = null): array
    {
        return array_map(
            fn (array $r) => $this->formatPost($r),
            $this->posts->listColleagues(50, $topic)
        );
    }

    public function toggleLike(int $postId, int $userId): bool
    {
        if ($this->posts->findById($postId) === null) {
            throw new RuntimeException('POST_NOT_FOUND');
        }
        return $this->posts->toggleLike($postId, $userId);
    }

    public function toggleSave(int $postId, int $userId): bool
    {
        if ($this->posts->findById($postId) === null) {
            throw new RuntimeException('POST_NOT_FOUND');
        }
        return $this->posts->toggleSave($postId, $userId);
    }

    public function favorites(int $userId, string $type = 'all'): array
    {
        $raw = $this->posts->listFavorites($userId, $type);
        return [
            'saved' => array_map(fn (array $r) => $this->formatPost($r), $raw['saved'] ?? []),
            'liked' => array_map(fn (array $r) => $this->formatPost($r), $raw['liked'] ?? []),
        ];
    }

    public function addComment(int $postId, int $userId, array $body): array
    {
        if ($this->posts->findById($postId) === null) {
            throw new RuntimeException('POST_NOT_FOUND');
        }
        $text = trim((string) ($body['body'] ?? ''));
        if ($text === '') {
            throw new RuntimeException('VALIDATION_EMPTY');
        }
        $id = $this->posts->addComment($postId, $userId, $text);
        $comments = $this->posts->listComments($postId, $userId);
        foreach ($comments as $c) {
            if ((int) ($c['id'] ?? 0) === $id) {
                return $this->formatComment($c);
            }
        }
        return ['id' => $id, 'body' => $text];
    }

    public function toggleCommentLike(int $commentId, int $userId): bool
    {
        if ($this->posts->findComment($commentId) === null) {
            throw new RuntimeException('COMMENT_NOT_FOUND');
        }
        return $this->posts->toggleCommentLike($commentId, $userId);
    }

    public function reportComment(int $commentId, int $userId, array $body): bool
    {
        if ($this->posts->findComment($commentId) === null) {
            throw new RuntimeException('COMMENT_NOT_FOUND');
        }
        $reason = isset($body['reason']) ? trim((string) $body['reason']) : null;
        return $this->posts->reportComment($commentId, $userId, $reason !== '' ? $reason : null);
    }

    public function toggleFollow(int $repUserId, int $userId): bool
    {
        if ($repUserId <= 0 || $userId <= 0) {
            throw new RuntimeException('VALIDATION_EMPTY');
        }
        if ($repUserId === $userId) {
            throw new RuntimeException('FOLLOW_SELF');
        }

        return $this->posts->toggleFollow($repUserId, $userId);
    }

    private function resolveLiveStatus(array $row): ?string
    {
        if (($row['kind'] ?? '') !== 'live') {
            return null;
        }
        $status = strtolower(trim((string) ($row['live_status'] ?? '')));
        if (in_array($status, ['live', 'scheduled'], true)) {
            return $status;
        }
        return 'ended';
    }

    private function isFollowing(int $repUserId, int $userId): bool
    {
        return $this->posts->isFollowing($repUserId, $userId);
    }

    /** @return list<string> */
    private function decodeTags(mixed $raw): array
    {
        if ($raw === null || $raw === '') {
            return [];
        }
        if (is_array($raw)) {
            return array_values(array_filter(array_map(
                static fn ($v) => trim((string) $v),
                $raw
            ), static fn ($v) => $v !== ''));
        }
        $decoded = json_decode((string) $raw, true);
        if (!is_array($decoded)) {
            return [];
        }
        return array_values(array_filter(array_map(
            static fn ($v) => trim((string) $v),
            $decoded
        ), static fn ($v) => $v !== ''));
    }

    /** @return list<array<string, mixed>> */
    private function decodeJsonList(mixed $raw): array
    {
        if ($raw === null || $raw === '') {
            return [];
        }
        if (is_array($raw)) {
            return array_values($raw);
        }
        $decoded = json_decode((string) $raw, true);
        return is_array($decoded) ? array_values($decoded) : [];
    }

    private function formatPost(array $row, ?int $viewerId = null): array
    {
        $postId = (int) ($row['id'] ?? 0);
        return [
            'id' => $postId,
            'repUserId' => (int) ($row['rep_user_id'] ?? 0),
            'authorUserId' => isset($row['author_user_id']) && $row['author_user_id'] !== null
                ? (int) $row['author_user_id'] : null,
            'scope' => (string) ($row['scope'] ?? 'public'),
            'channel' => (string) ($row['channel'] ?? 'feed'),
            'kind' => (string) ($row['kind'] ?? 'text'),
            'topic' => $row['topic'] ?? null,
            'title' => $row['title'] ?? null,
            'body' => (string) ($row['body'] ?? ''),
            'mediaLabel' => $row['media_label'] ?? null,
            'mediaUrl' => $row['media_url'] ?? null,
            'liveDurationMin' => isset($row['live_duration_min']) && $row['live_duration_min'] !== null
                ? (int) $row['live_duration_min'] : null,
            'liveStatus' => $this->resolveLiveStatus($row),
            'scheduledAt' => $row['scheduled_at'] ?? null,
            'activityCategory' => $row['activity_category'] ?? null,
            'activityStatus' => $row['activity_status'] ?? null,
            'timeline' => $this->decodeJsonList($row['timeline_json'] ?? null),
            'attachmentUrl' => $row['attachment_url'] ?? null,
            'attachmentLabel' => $row['attachment_label'] ?? null,
            'chapters' => $this->decodeJsonList($row['chapters_json'] ?? null),
            'likeCount' => (int) ($row['like_count'] ?? 0),
            'commentCount' => (int) ($row['comment_count'] ?? 0),
            'viewCount' => (int) ($row['view_count'] ?? 0),
            'isPinned' => (int) ($row['is_pinned'] ?? 0) === 1,
            'pinnedAt' => $row['pinned_at'] ?? null,
            'likedByMe' => (int) ($row['liked_by_me'] ?? 0) === 1,
            'savedByMe' => (int) ($row['saved_by_me'] ?? 0) === 1,
            'remindedByMe' => $viewerId !== null && $postId > 0
                ? $this->hasLiveReminder($postId, $viewerId)
                : false,
            'followupSubscribed' => $viewerId !== null && $postId > 0
                ? $this->hasFollowupSubscription($postId, $viewerId)
                : false,
            'repFirstName' => $row['first_name'] ?? null,
            'repLastName' => $row['last_name'] ?? null,
            'createdAt' => $row['created_at'] ?? null,
        ];
    }

    private function formatComment(array $row): array
    {
        return [
            'id' => (int) ($row['id'] ?? 0),
            'postId' => (int) ($row['post_id'] ?? 0),
            'userId' => (int) ($row['user_id'] ?? 0),
            'body' => (string) ($row['body'] ?? ''),
            'likeCount' => (int) ($row['like_count'] ?? 0),
            'likedByMe' => (int) ($row['liked_by_me'] ?? 0) === 1,
            'firstName' => $row['first_name'] ?? null,
            'lastName' => $row['last_name'] ?? null,
            'avatarUrl' => $row['avatar_url'] ?? null,
            'createdAt' => $row['created_at'] ?? null,
        ];
    }

    /**
     * @param array<string, mixed> $file
     * @return array{url: string, label: string}
     */
    private function storeVideoUpload(array $file, int $userId): array
    {
        if (($file['error'] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_OK) {
            throw new RuntimeException('VIDEO_UPLOAD_FAILED');
        }
        $tmpPath = (string) ($file['tmp_name'] ?? '');
        if ($tmpPath === '' || !is_uploaded_file($tmpPath)) {
            throw new RuntimeException('VIDEO_UPLOAD_FAILED');
        }
        $maxBytes = 80 * 1024 * 1024; // 80MB
        if ((int) ($file['size'] ?? 0) > $maxBytes) {
            throw new RuntimeException('VIDEO_TOO_LARGE');
        }

        $finfo = new \finfo(FILEINFO_MIME_TYPE);
        $mime = $finfo->file($tmpPath) ?: '';
        $ext = match ($mime) {
            'video/mp4' => 'mp4',
            'video/webm' => 'webm',
            'video/quicktime' => 'mov',
            'video/3gpp' => '3gp',
            'video/x-m4v' => 'm4v',
            default => null,
        };
        // برخی گوشی‌ها MIME نادرست می‌فرستند — پسوند نام فایل را هم بپذیر
        if ($ext === null) {
            $orig = strtolower((string) ($file['name'] ?? ''));
            $ext = match (true) {
                str_ends_with($orig, '.mp4') => 'mp4',
                str_ends_with($orig, '.webm') => 'webm',
                str_ends_with($orig, '.mov') => 'mov',
                str_ends_with($orig, '.3gp') => '3gp',
                str_ends_with($orig, '.m4v') => 'm4v',
                default => throw new RuntimeException('VIDEO_INVALID_TYPE'),
            };
        }

        $uploadDir = dirname(__DIR__) . '/uploads/rep-posts';
        if (!is_dir($uploadDir) && !mkdir($uploadDir, 0775, true) && !is_dir($uploadDir)) {
            throw new RuntimeException('VIDEO_UPLOAD_FAILED');
        }

        $filename = 'rep_' . $userId . '_' . time() . '_' . bin2hex(random_bytes(4)) . '.' . $ext;
        $target = $uploadDir . DIRECTORY_SEPARATOR . $filename;
        if (!move_uploaded_file($tmpPath, $target)) {
            throw new RuntimeException('VIDEO_UPLOAD_FAILED');
        }

        $baseUrl = rtrim((string) ($this->config['public']['base_url'] ?? ''), '/');
        if ($baseUrl === '') {
            $baseUrl = 'https://parlinkapp.ir/parlink_backend';
        }

        $origName = trim((string) ($file['name'] ?? ''));
        return [
            'url' => $baseUrl . '/uploads/rep-posts/' . $filename,
            'label' => $origName !== '' ? $origName : $filename,
        ];
    }

    private function deleteStoredMedia(mixed $mediaUrl): void
    {
        if (!is_string($mediaUrl) || $mediaUrl === '') {
            return;
        }
        if (preg_match('#/uploads/rep-posts/([^/?#]+)$#', $mediaUrl, $m) !== 1) {
            return;
        }
        $path = dirname(__DIR__) . '/uploads/rep-posts/' . $m[1];
        if (is_file($path)) {
            @unlink($path);
        }
    }

    // ------------------------------------------------------------------
    // موضوعات پرتکرار بین نمایندگان
    // ------------------------------------------------------------------

    public function hotTopics(): array
    {
        return array_map([$this, 'formatHotTopic'], $this->hotTopics->listAll());
    }

    public function createHotTopic(int $repUserId, array $body): array
    {
        $title = trim((string) ($body['title'] ?? ''));
        if ($title === '') {
            throw new RuntimeException('VALIDATION_EMPTY');
        }
        $id = $this->hotTopics->create([
            'raisedByRepId' => $repUserId,
            'title' => $title,
            'description' => trim((string) ($body['description'] ?? '')),
            'domain' => isset($body['domain']) ? trim((string) $body['domain']) : null,
            'citizenInquiries' => (int) ($body['citizenInquiries'] ?? 0),
        ]);
        $row = $this->hotTopics->findById($id);
        return $row !== null ? $this->formatHotTopic($row) : [];
    }

    public function confirmHotTopic(int $repUserId, int $topicId): array
    {
        $topic = $this->hotTopics->findById($topicId);
        if ($topic === null) {
            throw new RuntimeException('TOPIC_NOT_FOUND');
        }
        $this->hotTopics->confirm($topicId, $repUserId);
        $row = $this->hotTopics->findById($topicId);
        return $row !== null ? $this->formatHotTopic($row, $repUserId) : [];
    }

    public function setHotTopicStatus(int $topicId, string $status): array
    {
        if (!in_array($status, ['open', 'in_review', 'escalated'], true)) {
            throw new RuntimeException('TOPIC_INVALID_STATUS');
        }
        $topic = $this->hotTopics->findById($topicId);
        if ($topic === null) {
            throw new RuntimeException('TOPIC_NOT_FOUND');
        }
        $this->hotTopics->updateStatus($topicId, $status);
        $row = $this->hotTopics->findById($topicId);
        return $row !== null ? $this->formatHotTopic($row) : [];
    }

    /** @param array<string, mixed> $row */
    private function formatHotTopic(array $row, ?int $viewerId = null): array
    {
        $first = trim((string) ($row['rep_first_name'] ?? ''));
        $last = trim((string) ($row['rep_last_name'] ?? ''));
        $name = trim($first . ' ' . $last);
        if ($name === '' && isset($row['raised_by_rep_id'])) {
            $name = 'نماینده';
        }
        $status = (string) ($row['status'] ?? 'open');
        $confirmedByMe = false;
        if ($viewerId !== null && $viewerId > 0) {
            // اختیاری؛ اگر join نشده باشد false می‌ماند
            $confirmedByMe = !empty($row['confirmed_by_me']);
        }

        return [
            'id' => (int) ($row['id'] ?? 0),
            'title' => (string) ($row['title'] ?? ''),
            'description' => (string) ($row['description'] ?? ''),
            'domain' => (string) ($row['domain'] ?? 'عمومی'),
            'citizenInquiries' => (int) ($row['citizen_inquiries'] ?? 0),
            'confirmCount' => (int) ($row['confirm_count'] ?? 0),
            'status' => $status,
            'raisedByName' => $name !== '' ? $name : 'نماینده',
            'raisedByRepId' => isset($row['raised_by_rep_id']) ? (int) $row['raised_by_rep_id'] : null,
            'createdAt' => $row['created_at'] ?? null,
            'confirmedByMe' => $confirmedByMe,
        ];
    }

    // ------------------------------------------------------------------
    // حوزه تخصصی + گزارش مرکز پژوهش‌ها + اخبار حوزه
    // ------------------------------------------------------------------

    public function domains(): array
    {
        return array_map(static function (array $row): array {
            return [
                'id' => (int) ($row['id'] ?? 0),
                'key' => (string) ($row['domain_key'] ?? ''),
                'label' => (string) ($row['label'] ?? ''),
                'description' => (string) ($row['description'] ?? ''),
            ];
        }, $this->domains->listAll());
    }

    public function myField(int $repUserId): array
    {
        $workspace = $this->domains->ensureWorkspace($repUserId);
        $domainId = $workspace['domain_id'] !== null ? (int) $workspace['domain_id'] : null;

        $reports = [];
        $news = [];
        if ($domainId !== null) {
            foreach ($this->reports->listByDomain($domainId) as $r) {
                $reports[] = [
                    'id' => (int) ($r['id'] ?? 0),
                    'title' => (string) ($r['title'] ?? ''),
                    'summary' => (string) ($r['summary'] ?? ''),
                    'documentLabel' => (string) ($r['document_label'] ?? $r['source_name'] ?? 'گزارش'),
                    'dateLabel' => (string) ($r['published_at'] ?? ''),
                ];
            }
            foreach ($this->news->listByDomain($domainId) as $n) {
                $news[] = [
                    'id' => (int) ($n['id'] ?? 0),
                    'title' => (string) ($n['title'] ?? ''),
                    'summary' => (string) ($n['summary'] ?? ''),
                    'sourceName' => (string) ($n['source_name'] ?? 'خبر'),
                    'timeLabel' => (string) ($n['published_at'] ?? ''),
                ];
            }
        }

        return [
            'domainId' => $domainId,
            'domainKey' => $workspace['domain_key'] ?? null,
            'domainLabel' => $workspace['domain_label'] ?? null,
            'publicIntro' => $workspace['public_intro'] ?? null,
            'officeHours' => $workspace['office_hours'] ?? null,
            'commissionLabel' => $workspace['commission_label'] ?? null,
            'interestTags' => $this->decodeTags($workspace['interest_tags'] ?? null),
            'coverUrl' => $workspace['cover_url'] ?? null,
            'reports' => $reports,
            'news' => $news,
        ];
    }

    public function setField(int $repUserId, array $body): array
    {
        $domainId = null;
        if (isset($body['domainId'])) {
            $domainId = (int) $body['domainId'];
        } elseif (isset($body['domainKey'])) {
            $domain = $this->domains->findByKey(trim((string) $body['domainKey']));
            if ($domain === null) {
                throw new RuntimeException('DOMAIN_NOT_FOUND');
            }
            $domainId = (int) $domain['id'];
        }

        if ($domainId !== null && $this->domains->findById($domainId) === null) {
            throw new RuntimeException('DOMAIN_NOT_FOUND');
        }
        if ($domainId !== null || array_key_exists('domainId', $body) || array_key_exists('domainKey', $body)) {
            $this->domains->setDomain($repUserId, $domainId);
        }

        $profile = [];
        if (isset($body['publicIntro'])) {
            $profile['public_intro'] = trim((string) $body['publicIntro']);
        }
        if (array_key_exists('officeHours', $body)) {
            $oh = trim((string) ($body['officeHours'] ?? ''));
            $profile['office_hours'] = $oh !== '' ? mb_substr($oh, 0, 255) : null;
        }
        if (array_key_exists('commissionLabel', $body)) {
            $cl = trim((string) ($body['commissionLabel'] ?? ''));
            $profile['commission_label'] = $cl !== '' ? mb_substr($cl, 0, 120) : null;
        }
        if (array_key_exists('coverUrl', $body)) {
            $cu = trim((string) ($body['coverUrl'] ?? ''));
            $profile['cover_url'] = $cu !== '' ? mb_substr($cu, 0, 500) : null;
        }
        if (array_key_exists('interestTags', $body)) {
            $tags = $body['interestTags'];
            if (is_string($tags)) {
                $tags = array_map('trim', explode(',', $tags));
            }
            if (!is_array($tags)) {
                $tags = [];
            }
            $clean = [];
            foreach ($tags as $t) {
                $s = trim((string) $t);
                if ($s !== '') {
                    $clean[] = mb_substr($s, 0, 40);
                }
            }
            $profile['interest_tags'] = $clean === []
                ? null
                : json_encode(array_values(array_unique($clean)), JSON_UNESCAPED_UNICODE);
        }
        if ($profile !== []) {
            $this->domains->updateWorkspaceProfile($repUserId, $profile);
        } elseif (isset($body['publicIntro'])) {
            $this->domains->setPublicIntro($repUserId, trim((string) $body['publicIntro']));
        }
        return $this->myField($repUserId);
    }

    /** یادآوری لایو آینده — toggle. */
    public function toggleLiveReminder(int $postId, int $userId): bool
    {
        $row = $this->posts->findById($postId);
        if ($row === null || ($row['kind'] ?? '') !== 'live') {
            throw new RuntimeException('POST_NOT_FOUND');
        }
        if ($this->hasLiveReminder($postId, $userId)) {
            $this->db->prepare(
                'DELETE FROM rep_live_reminders WHERE post_id = :p AND user_id = :u'
            )->execute(['p' => $postId, 'u' => $userId]);
            return false;
        }
        $this->db->prepare(
            'INSERT IGNORE INTO rep_live_reminders (post_id, user_id) VALUES (:p, :u)'
        )->execute(['p' => $postId, 'u' => $userId]);
        return true;
    }

    /** خبررسانی ادامه پیگیری — toggle. */
    public function toggleFollowupSubscription(int $postId, int $userId): bool
    {
        $row = $this->posts->findById($postId);
        if ($row === null) {
            throw new RuntimeException('POST_NOT_FOUND');
        }
        $channel = (string) ($row['channel'] ?? 'feed');
        if (!in_array($channel, ['activity', 'report'], true)) {
            throw new RuntimeException('POST_NOT_FOUND');
        }
        if ($this->hasFollowupSubscription($postId, $userId)) {
            $this->db->prepare(
                'DELETE FROM rep_followup_subscriptions WHERE post_id = :p AND user_id = :u'
            )->execute(['p' => $postId, 'u' => $userId]);
            return false;
        }
        $this->db->prepare(
            'INSERT IGNORE INTO rep_followup_subscriptions (post_id, user_id) VALUES (:p, :u)'
        )->execute(['p' => $postId, 'u' => $userId]);
        return true;
    }

    private function hasLiveReminder(int $postId, int $userId): bool
    {
        if (!$this->tableExists('rep_live_reminders')) {
            return false;
        }
        $stmt = $this->db->prepare(
            'SELECT 1 FROM rep_live_reminders WHERE post_id = :p AND user_id = :u LIMIT 1'
        );
        $stmt->execute(['p' => $postId, 'u' => $userId]);
        return (bool) $stmt->fetchColumn();
    }

    private function hasFollowupSubscription(int $postId, int $userId): bool
    {
        if (!$this->tableExists('rep_followup_subscriptions')) {
            return false;
        }
        $stmt = $this->db->prepare(
            'SELECT 1 FROM rep_followup_subscriptions WHERE post_id = :p AND user_id = :u LIMIT 1'
        );
        $stmt->execute(['p' => $postId, 'u' => $userId]);
        return (bool) $stmt->fetchColumn();
    }

    private function tableExists(string $table): bool
    {
        static $cache = [];
        if (array_key_exists($table, $cache)) {
            return $cache[$table];
        }
        $stmt = $this->db->prepare(
            'SELECT COUNT(*) FROM information_schema.TABLES
             WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = :t'
        );
        $stmt->execute(['t' => $table]);
        $cache[$table] = (int) $stmt->fetchColumn() > 0;
        return $cache[$table];
    }
}
