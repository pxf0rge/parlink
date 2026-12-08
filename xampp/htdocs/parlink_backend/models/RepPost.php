<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

/**
 * پست‌های صفحه نماینده — هم صفحه عمومی و هم فضای مشترک نمایندگان.
 */
final class RepPost
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function create(array $data): int
    {
        $hasAuthor = $this->hasColumn('author_user_id');
        $hasMediaUrl = $this->hasColumn('media_url');

        $columns = ['rep_user_id'];
        $params = ['rep_user_id' => $data['repUserId']];

        if ($hasAuthor) {
            $columns[] = 'author_user_id';
            $params['author_user_id'] = $data['authorUserId'] ?? $data['repUserId'];
        }

        $columns = array_merge($columns, ['scope', 'kind', 'topic', 'title', 'body', 'media_label']);
        $params['scope'] = $data['scope'] ?? 'public';
        $params['kind'] = $data['kind'] ?? 'text';
        $params['topic'] = $data['topic'] ?? null;
        $params['title'] = $data['title'] ?? null;
        $params['body'] = $data['body'] ?? '';
        $params['media_label'] = $data['mediaLabel'] ?? null;

        if ($this->hasColumn('channel')) {
            $columns[] = 'channel';
            $params['channel'] = $data['channel'] ?? 'feed';
        }

        if ($hasMediaUrl) {
            $columns[] = 'media_url';
            $params['media_url'] = $data['mediaUrl'] ?? null;
        }

        $columns[] = 'live_duration_min';
        $params['live_duration_min'] = $data['liveDurationMin'] ?? null;

        if ($this->hasColumn('live_status')) {
            $columns[] = 'live_status';
            $params['live_status'] = $data['liveStatus'] ?? null;
        }

        foreach ([
            'activity_category' => 'activityCategory',
            'activity_status' => 'activityStatus',
            'timeline_json' => 'timelineJson',
            'attachment_url' => 'attachmentUrl',
            'attachment_label' => 'attachmentLabel',
            'scheduled_at' => 'scheduledAt',
            'chapters_json' => 'chaptersJson',
        ] as $col => $key) {
            if ($this->hasColumn($col) && array_key_exists($key, $data)) {
                $columns[] = $col;
                $params[$col] = $data[$key];
            }
        }

        $colSql = implode(', ', $columns);
        $phSql = implode(', ', array_map(static fn (string $c) => ':' . $c, $columns));
        $stmt = $this->db->prepare("INSERT INTO rep_posts ({$colSql}) VALUES ({$phSql})");
        $stmt->execute($params);
        return (int) $this->db->lastInsertId();
    }

    /** خوراک فضای همکاران — تجربه‌های همه نمایندگان. */
    public function listColleagues(int $limit = 50, ?string $topic = null): array
    {
        $sql = 'SELECT p.*, u.first_name, u.last_name,
                       (SELECT COUNT(*) FROM rep_post_likes l WHERE l.post_id = p.id) AS like_count
                FROM rep_posts p
                INNER JOIN users u ON u.id = p.rep_user_id
                WHERE p.scope = :scope';
        $params = ['scope' => 'colleagues'];
        if ($topic !== null && $topic !== '') {
            $sql .= ' AND (p.topic = :topic OR p.topic IS NULL)';
            $params['topic'] = $topic;
        }
        $sql .= ' ORDER BY p.id DESC LIMIT :limit';

        $stmt = $this->db->prepare($sql);
        foreach ($params as $key => $value) {
            $stmt->bindValue($key, $value);
        }
        $stmt->bindValue('limit', $limit, PDO::PARAM_INT);
        $stmt->execute();
        return $stmt->fetchAll();
    }

    /**
     * خوراک صفحه عمومی یک نماینده (بدون لایو).
     * @param list<string>|null $channels اگر null باشد همه؛ وگرنه فقط این کانال‌ها
     */
    public function listPublicForRep(
        int $repUserId,
        int $limit = 50,
        ?int $viewerId = null,
        ?array $channels = ['feed'],
    ): array {
        $hasPin = $this->hasColumn('is_pinned');
        $order = $hasPin
            ? 'ORDER BY p.is_pinned DESC, p.pinned_at DESC, p.id DESC'
            : 'ORDER BY p.id DESC';

        $likedExpr = '0';
        $savedExpr = '0';
        if ($viewerId !== null && $viewerId > 0) {
            $likedExpr = 'EXISTS (SELECT 1 FROM rep_post_likes l WHERE l.post_id = p.id AND l.user_id = :viewer_liked)';
            if ($this->tableExists('rep_post_saves')) {
                $savedExpr = 'EXISTS (SELECT 1 FROM rep_post_saves s WHERE s.post_id = p.id AND s.user_id = :viewer_saved)';
            }
        }

        $commentCount = $this->tableExists('rep_post_comments')
            ? '(SELECT COUNT(*) FROM rep_post_comments c WHERE c.post_id = p.id)'
            : '0';

        $channelSql = '';
        if ($channels !== null && $this->hasColumn('channel')) {
            if ($channels === []) {
                return [];
            }
            $placeholders = [];
            foreach (array_values($channels) as $i => $ch) {
                $placeholders[] = ':ch' . $i;
            }
            $channelSql = ' AND p.channel IN (' . implode(',', $placeholders) . ')';
        }

        $sql = "SELECT p.*, u.first_name, u.last_name,
                       (SELECT COUNT(*) FROM rep_post_likes l WHERE l.post_id = p.id) AS like_count,
                       {$commentCount} AS comment_count,
                       ({$likedExpr}) AS liked_by_me,
                       ({$savedExpr}) AS saved_by_me
                FROM rep_posts p
                INNER JOIN users u ON u.id = p.rep_user_id
                WHERE p.scope = :scope AND p.rep_user_id = :rep_user_id AND p.kind <> 'live'
                {$channelSql}
                {$order}
                LIMIT :limit";

        $stmt = $this->db->prepare($sql);
        $stmt->bindValue('scope', 'public');
        $stmt->bindValue('rep_user_id', $repUserId, PDO::PARAM_INT);
        $stmt->bindValue('limit', $limit, PDO::PARAM_INT);
        if ($channels !== null && $this->hasColumn('channel')) {
            foreach (array_values($channels) as $i => $ch) {
                $stmt->bindValue('ch' . $i, $ch);
            }
        }
        if ($viewerId !== null && $viewerId > 0) {
            $stmt->bindValue('viewer_liked', $viewerId, PDO::PARAM_INT);
            if ($this->tableExists('rep_post_saves')) {
                $stmt->bindValue('viewer_saved', $viewerId, PDO::PARAM_INT);
            }
        }
        $stmt->execute();
        return $stmt->fetchAll();
    }

    /**
     * لایوهای صفحه عمومی — در حال برگزاری و آرشیو.
     */
    public function listLivesForRep(int $repUserId, int $limit = 40): array
    {
        $hasStatus = $this->hasColumn('live_status');
        $order = $hasStatus
            ? "ORDER BY CASE
                    WHEN p.live_status = 'live' THEN 0
                    WHEN p.live_status = 'scheduled' THEN 1
                    ELSE 2
                 END, COALESCE(p.scheduled_at, p.created_at) DESC, p.id DESC"
            : 'ORDER BY p.id DESC';

        $stmt = $this->db->prepare(
            "SELECT p.*, u.first_name, u.last_name,
                    (SELECT COUNT(*) FROM rep_post_likes l WHERE l.post_id = p.id) AS like_count,
                    0 AS comment_count,
                    0 AS liked_by_me,
                    0 AS saved_by_me
             FROM rep_posts p
             INNER JOIN users u ON u.id = p.rep_user_id
             WHERE p.scope = 'public' AND p.rep_user_id = :rep_user_id AND p.kind = 'live'
             {$order}
             LIMIT :limit"
        );
        $stmt->bindValue('rep_user_id', $repUserId, PDO::PARAM_INT);
        $stmt->bindValue('limit', $limit, PDO::PARAM_INT);
        $stmt->execute();
        return $stmt->fetchAll();
    }

    public function listMine(int $userId, int $limit = 60, ?array $channels = ['feed']): array
    {
        $hasPin = $this->hasColumn('is_pinned');
        $order = $hasPin
            ? 'ORDER BY p.is_pinned DESC, p.pinned_at DESC, p.id DESC'
            : 'ORDER BY p.id DESC';
        $commentCount = $this->tableExists('rep_post_comments')
            ? '(SELECT COUNT(*) FROM rep_post_comments c WHERE c.post_id = p.id)'
            : '0';

        $channelSql = '';
        if ($channels !== null && $this->hasColumn('channel')) {
            if ($channels === []) {
                return [];
            }
            $placeholders = [];
            foreach (array_values($channels) as $i => $ch) {
                $placeholders[] = ':ch' . $i;
            }
            $channelSql = ' AND p.channel IN (' . implode(',', $placeholders) . ')';
        }

        $stmt = $this->db->prepare(
            "SELECT p.*,
                    (SELECT COUNT(*) FROM rep_post_likes l WHERE l.post_id = p.id) AS like_count,
                    {$commentCount} AS comment_count
             FROM rep_posts p
             WHERE p.rep_user_id = :user_id AND p.kind <> 'live'
             {$channelSql}
             {$order}
             LIMIT :limit"
        );
        $stmt->bindValue('user_id', $userId, PDO::PARAM_INT);
        $stmt->bindValue('limit', $limit, PDO::PARAM_INT);
        if ($channels !== null && $this->hasColumn('channel')) {
            foreach (array_values($channels) as $i => $ch) {
                $stmt->bindValue('ch' . $i, $ch);
            }
        }
        $stmt->execute();
        return $stmt->fetchAll();
    }

    public function findById(int $id): ?array
    {
        $stmt = $this->db->prepare('SELECT * FROM rep_posts WHERE id = :id LIMIT 1');
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch();
        return $row === false ? null : $row;
    }

    public function findEnriched(int $id, ?int $viewerId = null): ?array
    {
        $likedExpr = '0';
        $savedExpr = '0';
        if ($viewerId !== null && $viewerId > 0) {
            $likedExpr = 'EXISTS (SELECT 1 FROM rep_post_likes l WHERE l.post_id = p.id AND l.user_id = :viewer_liked)';
            if ($this->tableExists('rep_post_saves')) {
                $savedExpr = 'EXISTS (SELECT 1 FROM rep_post_saves s WHERE s.post_id = p.id AND s.user_id = :viewer_saved)';
            }
        }
        $commentCount = $this->tableExists('rep_post_comments')
            ? '(SELECT COUNT(*) FROM rep_post_comments c WHERE c.post_id = p.id)'
            : '0';

        $sql = "SELECT p.*, u.first_name, u.last_name,
                       (SELECT COUNT(*) FROM rep_post_likes l WHERE l.post_id = p.id) AS like_count,
                       {$commentCount} AS comment_count,
                       ({$likedExpr}) AS liked_by_me,
                       ({$savedExpr}) AS saved_by_me
                FROM rep_posts p
                INNER JOIN users u ON u.id = p.rep_user_id
                WHERE p.id = :id
                LIMIT 1";
        $stmt = $this->db->prepare($sql);
        $stmt->bindValue('id', $id, PDO::PARAM_INT);
        if ($viewerId !== null && $viewerId > 0) {
            $stmt->bindValue('viewer_liked', $viewerId, PDO::PARAM_INT);
            if ($this->tableExists('rep_post_saves')) {
                $stmt->bindValue('viewer_saved', $viewerId, PDO::PARAM_INT);
            }
        }
        $stmt->execute();
        $row = $stmt->fetch();
        return $row === false ? null : $row;
    }

    public function delete(int $id, int $repUserId): bool
    {
        $stmt = $this->db->prepare(
            'DELETE FROM rep_posts WHERE id = :id AND rep_user_id = :rep_user_id'
        );
        $stmt->execute(['id' => $id, 'rep_user_id' => $repUserId]);
        return $stmt->rowCount() > 0;
    }

    public function update(int $id, int $repUserId, array $data): bool
    {
        $fields = [];
        $params = ['id' => $id, 'rep_user_id' => $repUserId];

        if (array_key_exists('title', $data)) {
            $fields[] = 'title = :title';
            $params['title'] = $data['title'] !== null && trim((string) $data['title']) !== '' ? trim((string) $data['title']) : null;
        }
        if (array_key_exists('body', $data)) {
            $fields[] = 'body = :body';
            $params['body'] = (string) $data['body'];
        }
        if (array_key_exists('topic', $data)) {
            $fields[] = 'topic = :topic';
            $params['topic'] = $data['topic'] !== null && trim((string) $data['topic']) !== '' ? trim((string) $data['topic']) : null;
        }
        if (array_key_exists('activity_category', $data) || array_key_exists('activityCategory', $data)) {
            $val = $data['activity_category'] ?? $data['activityCategory'] ?? null;
            $fields[] = 'activity_category = :act_cat';
            $params['act_cat'] = $val !== null ? trim((string) $val) : null;
        }
        if (array_key_exists('activity_status', $data) || array_key_exists('activityStatus', $data)) {
            $val = $data['activity_status'] ?? $data['activityStatus'] ?? null;
            $fields[] = 'activity_status = :act_stat';
            $params['act_stat'] = $val !== null ? trim((string) $val) : null;
        }
        if (array_key_exists('timeline', $data)) {
            $val = $data['timeline'];
            $fields[] = 'timeline_json = :timeline';
            $params['timeline'] = is_array($val) ? json_encode(array_values($val), JSON_UNESCAPED_UNICODE) : (string) $val;
        }

        if (empty($fields)) {
            return false;
        }

        $sql = 'UPDATE rep_posts SET ' . implode(', ', $fields) . ' WHERE id = :id AND rep_user_id = :rep_user_id';
        $stmt = $this->db->prepare($sql);
        return $stmt->execute($params);
    }

    public function deleteCommentByOwner(int $commentId, int $repUserId): bool
    {
        if (!$this->tableExists('rep_post_comments')) {
            return false;
        }
        $stmt = $this->db->prepare(
            'DELETE c FROM rep_post_comments c
             INNER JOIN rep_posts p ON p.id = c.post_id
             WHERE c.id = :cid AND p.rep_user_id = :rid'
        );
        $stmt->execute(['cid' => $commentId, 'rid' => $repUserId]);
        return $stmt->rowCount() > 0;
    }

    public function setPinned(int $postId, int $repUserId, bool $pinned): bool
    {
        if (!$this->hasColumn('is_pinned')) {
            return false;
        }
        if ($pinned) {
            $this->db->prepare(
                'UPDATE rep_posts SET is_pinned = 0, pinned_at = NULL
                 WHERE rep_user_id = :rep_user_id AND is_pinned = 1'
            )->execute(['rep_user_id' => $repUserId]);
            $stmt = $this->db->prepare(
                'UPDATE rep_posts SET is_pinned = 1, pinned_at = NOW()
                 WHERE id = :id AND rep_user_id = :rep_user_id'
            );
            $stmt->execute(['id' => $postId, 'rep_user_id' => $repUserId]);
            return $stmt->rowCount() > 0;
        }

        $stmt = $this->db->prepare(
            'UPDATE rep_posts SET is_pinned = 0, pinned_at = NULL
             WHERE id = :id AND rep_user_id = :rep_user_id'
        );
        $stmt->execute(['id' => $postId, 'rep_user_id' => $repUserId]);
        return $stmt->rowCount() > 0;
    }

    public function toggleLike(int $postId, int $userId): bool
    {
        $stmt = $this->db->prepare(
            'SELECT id FROM rep_post_likes WHERE post_id = :post_id AND user_id = :user_id LIMIT 1'
        );
        $stmt->execute(['post_id' => $postId, 'user_id' => $userId]);
        $existing = $stmt->fetch();

        if ($existing === false) {
            $this->db->prepare(
                'INSERT INTO rep_post_likes (post_id, user_id) VALUES (:post_id, :user_id)'
            )->execute(['post_id' => $postId, 'user_id' => $userId]);
            return true;
        }

        $this->db->prepare(
            'DELETE FROM rep_post_likes WHERE post_id = :post_id AND user_id = :user_id'
        )->execute(['post_id' => $postId, 'user_id' => $userId]);
        return false;
    }

    public function toggleSave(int $postId, int $userId): bool
    {
        if (!$this->tableExists('rep_post_saves')) {
            return false;
        }
        $stmt = $this->db->prepare(
            'SELECT id FROM rep_post_saves WHERE post_id = :post_id AND user_id = :user_id LIMIT 1'
        );
        $stmt->execute(['post_id' => $postId, 'user_id' => $userId]);
        $existing = $stmt->fetch();

        if ($existing === false) {
            $this->db->prepare(
                'INSERT INTO rep_post_saves (post_id, user_id) VALUES (:post_id, :user_id)'
            )->execute(['post_id' => $postId, 'user_id' => $userId]);
            return true;
        }

        $this->db->prepare(
            'DELETE FROM rep_post_saves WHERE post_id = :post_id AND user_id = :user_id'
        )->execute(['post_id' => $postId, 'user_id' => $userId]);
        return false;
    }

    public function listFavorites(int $userId, string $type = 'all', int $limit = 50): array
    {
        $result = ['saved' => [], 'liked' => []];
        if ($type === 'all' || $type === 'saved') {
            if ($this->tableExists('rep_post_saves')) {
                $stmt = $this->db->prepare(
                    "SELECT p.*, u.first_name, u.last_name,
                            (SELECT COUNT(*) FROM rep_post_likes l WHERE l.post_id = p.id) AS like_count,
                            (SELECT COUNT(*) FROM rep_post_comments c WHERE c.post_id = p.id) AS comment_count,
                            1 AS saved_by_me,
                            EXISTS (SELECT 1 FROM rep_post_likes l2 WHERE l2.post_id = p.id AND l2.user_id = :uid_liked) AS liked_by_me
                     FROM rep_post_saves s
                     INNER JOIN rep_posts p ON p.id = s.post_id
                     INNER JOIN users u ON u.id = p.rep_user_id
                     WHERE s.user_id = :uid AND p.kind <> 'live'
                     ORDER BY s.id DESC
                     LIMIT :limit"
                );
                $stmt->bindValue('uid', $userId, PDO::PARAM_INT);
                $stmt->bindValue('uid_liked', $userId, PDO::PARAM_INT);
                $stmt->bindValue('limit', $limit, PDO::PARAM_INT);
                $stmt->execute();
                $result['saved'] = $stmt->fetchAll();
            }
        }
        if ($type === 'all' || $type === 'liked') {
            $commentCount = $this->tableExists('rep_post_comments')
                ? '(SELECT COUNT(*) FROM rep_post_comments c WHERE c.post_id = p.id)'
                : '0';
            $savedExpr = $this->tableExists('rep_post_saves')
                ? 'EXISTS (SELECT 1 FROM rep_post_saves s WHERE s.post_id = p.id AND s.user_id = :uid_saved)'
                : '0';
            $stmt = $this->db->prepare(
                "SELECT p.*, u.first_name, u.last_name,
                        (SELECT COUNT(*) FROM rep_post_likes l WHERE l.post_id = p.id) AS like_count,
                        {$commentCount} AS comment_count,
                        ({$savedExpr}) AS saved_by_me,
                        1 AS liked_by_me
                 FROM rep_post_likes lk
                 INNER JOIN rep_posts p ON p.id = lk.post_id
                 INNER JOIN users u ON u.id = p.rep_user_id
                 WHERE lk.user_id = :uid AND p.kind <> 'live'
                 ORDER BY lk.id DESC
                 LIMIT :limit"
            );
            $stmt->bindValue('uid', $userId, PDO::PARAM_INT);
            if ($this->tableExists('rep_post_saves')) {
                $stmt->bindValue('uid_saved', $userId, PDO::PARAM_INT);
            }
            $stmt->bindValue('limit', $limit, PDO::PARAM_INT);
            $stmt->execute();
            $result['liked'] = $stmt->fetchAll();
        }
        return $result;
    }

    public function listComments(int $postId, ?int $viewerId = null): array
    {
        if (!$this->tableExists('rep_post_comments')) {
            return [];
        }
        $likedExpr = '0';
        if ($viewerId !== null && $viewerId > 0 && $this->tableExists('rep_post_comment_likes')) {
            $likedExpr = 'EXISTS (SELECT 1 FROM rep_post_comment_likes cl WHERE cl.comment_id = c.id AND cl.user_id = :viewer)';
        }
        $sql = "SELECT c.*, u.first_name, u.last_name, u.avatar_url,
                       ({$likedExpr}) AS liked_by_me
                FROM rep_post_comments c
                INNER JOIN users u ON u.id = c.user_id
                WHERE c.post_id = :post_id
                ORDER BY c.id ASC";
        $stmt = $this->db->prepare($sql);
        $stmt->bindValue('post_id', $postId, PDO::PARAM_INT);
        if ($viewerId !== null && $viewerId > 0 && $this->tableExists('rep_post_comment_likes')) {
            $stmt->bindValue('viewer', $viewerId, PDO::PARAM_INT);
        }
        $stmt->execute();
        return $stmt->fetchAll();
    }

    public function addComment(int $postId, int $userId, string $body): int
    {
        $stmt = $this->db->prepare(
            'INSERT INTO rep_post_comments (post_id, user_id, body) VALUES (:post_id, :user_id, :body)'
        );
        $stmt->execute(['post_id' => $postId, 'user_id' => $userId, 'body' => $body]);
        return (int) $this->db->lastInsertId();
    }

    public function findComment(int $commentId): ?array
    {
        if (!$this->tableExists('rep_post_comments')) {
            return null;
        }
        $stmt = $this->db->prepare('SELECT * FROM rep_post_comments WHERE id = :id LIMIT 1');
        $stmt->execute(['id' => $commentId]);
        $row = $stmt->fetch();
        return $row === false ? null : $row;
    }

    public function toggleCommentLike(int $commentId, int $userId): bool
    {
        $stmt = $this->db->prepare(
            'SELECT id FROM rep_post_comment_likes WHERE comment_id = :cid AND user_id = :uid LIMIT 1'
        );
        $stmt->execute(['cid' => $commentId, 'uid' => $userId]);
        $existing = $stmt->fetch();

        if ($existing === false) {
            $this->db->prepare(
                'INSERT INTO rep_post_comment_likes (comment_id, user_id) VALUES (:cid, :uid)'
            )->execute(['cid' => $commentId, 'uid' => $userId]);
            $this->db->prepare(
                'UPDATE rep_post_comments SET like_count = like_count + 1 WHERE id = :id'
            )->execute(['id' => $commentId]);
            return true;
        }

        $this->db->prepare(
            'DELETE FROM rep_post_comment_likes WHERE comment_id = :cid AND user_id = :uid'
        )->execute(['cid' => $commentId, 'uid' => $userId]);
        $this->db->prepare(
            'UPDATE rep_post_comments SET like_count = GREATEST(0, like_count - 1) WHERE id = :id'
        )->execute(['id' => $commentId]);
        return false;
    }

    public function reportComment(int $commentId, int $userId, ?string $reason): bool
    {
        try {
            $this->db->prepare(
                'INSERT INTO rep_post_comment_reports (comment_id, user_id, reason)
                 VALUES (:cid, :uid, :reason)'
            )->execute([
                'cid' => $commentId,
                'uid' => $userId,
                'reason' => $reason,
            ]);
            return true;
        } catch (\PDOException) {
            return false; // duplicate
        }
    }

    public function isFollowing(int $repUserId, int $userId): bool
    {
        $stmt = $this->db->prepare(
            'SELECT 1 FROM rep_page_followers WHERE rep_user_id = :rep_user_id AND user_id = :user_id LIMIT 1'
        );
        $stmt->execute(['rep_user_id' => $repUserId, 'user_id' => $userId]);
        return $stmt->fetch() !== false;
    }

    public function followerCount(int $repUserId): int
    {
        $stmt = $this->db->prepare(
            'SELECT COUNT(*) AS c FROM rep_page_followers WHERE rep_user_id = :rep_user_id'
        );
        $stmt->execute(['rep_user_id' => $repUserId]);
        $row = $stmt->fetch();
        return (int) ($row['c'] ?? 0);
    }

    public function toggleFollow(int $repUserId, int $userId): bool
    {
        $stmt = $this->db->prepare(
            'SELECT id FROM rep_page_followers WHERE rep_user_id = :rep_user_id AND user_id = :user_id LIMIT 1'
        );
        $stmt->execute(['rep_user_id' => $repUserId, 'user_id' => $userId]);
        $existing = $stmt->fetch();

        if ($existing === false) {
            $this->db->prepare(
                'INSERT INTO rep_page_followers (rep_user_id, user_id) VALUES (:rep_user_id, :user_id)'
            )->execute(['rep_user_id' => $repUserId, 'user_id' => $userId]);
            return true;
        }

        $this->db->prepare(
            'DELETE FROM rep_page_followers WHERE rep_user_id = :rep_user_id AND user_id = :user_id'
        )->execute(['rep_user_id' => $repUserId, 'user_id' => $userId]);
        return false;
    }

    private function hasColumn(string $column): bool
    {
        static $cache = [];
        if (isset($cache[$column])) {
            return $cache[$column];
        }
        $stmt = $this->db->prepare(
            'SELECT COUNT(*) FROM information_schema.COLUMNS
             WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = :t AND COLUMN_NAME = :c'
        );
        $stmt->execute(['t' => 'rep_posts', 'c' => $column]);
        return $cache[$column] = (int) $stmt->fetchColumn() > 0;
    }

    private function tableExists(string $table): bool
    {
        static $cache = [];
        if (isset($cache[$table])) {
            return $cache[$table];
        }
        $stmt = $this->db->prepare(
            'SELECT COUNT(*) FROM information_schema.TABLES
             WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = :t'
        );
        $stmt->execute(['t' => $table]);
        return $cache[$table] = (int) $stmt->fetchColumn() > 0;
    }
}
