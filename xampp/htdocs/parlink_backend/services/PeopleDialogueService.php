<?php

declare(strict_types=1);

namespace Parlink\Services;

use PDO;
use RuntimeException;

/**
 * گفتگوی مردم — پست‌های کارت‌محور با پاسخ، ذخیره، گزارش و تبدیل به پیشنهاد.
 */
final class PeopleDialogueService
{
    private const STATUSES = ['draft', 'published', 'needs_edit', 'pending_review', 'hidden'];
    private const REPORT_REASONS = ['personal_info', 'harassment', 'spam', 'other'];

    public function __construct(
        private readonly array $config,
        private readonly PDO $db,
        private readonly SuggestionService $suggestions,
    ) {
    }

    /** @return list<array<string, mixed>> */
    public function topics(?string $scope = null): array
    {
        $sql = 'SELECT id, slug, title, icon_key, sort_order, scope
                FROM people_topics WHERE is_active = 1';
        $params = [];
        if ($scope !== null && $scope !== '' && $scope !== 'all') {
            $sql .= ' AND (scope = :scope OR scope = \'both\')';
            $params['scope'] = $scope;
        }
        $sql .= ' ORDER BY sort_order ASC, id ASC';
        $stmt = $this->db->prepare($sql);
        $stmt->execute($params);
        $rows = $stmt->fetchAll(PDO::FETCH_ASSOC);

        return array_map(static fn (array $r) => [
            'id' => (int) $r['id'],
            'slug' => (string) $r['slug'],
            'title' => (string) $r['title'],
            'iconKey' => (string) ($r['icon_key'] ?? ''),
            'scope' => (string) ($r['scope'] ?? 'both'),
        ], $rows);
    }

    /**
     * @return array{items: list<array<string, mixed>>, total: int}
     */
    public function feed(int $userId, array $query): array
    {
        $tab = (string) ($query['tab'] ?? 'all'); // all | followed | mine
        $scope = (string) ($query['scope'] ?? '');
        $cityId = isset($query['cityId']) && is_numeric($query['cityId']) ? (int) $query['cityId'] : null;
        $topicId = isset($query['topicId']) ? (int) $query['topicId'] : 0;
        $q = trim((string) ($query['q'] ?? ''));
        $page = max(1, (int) ($query['page'] ?? 1));
        $perPage = min(40, max(1, (int) ($query['perPage'] ?? 20)));
        $offset = ($page - 1) * $perPage;

        $where = ['p.deleted_at IS NULL'];
        $params = [];

        if ($scope === 'council') {
            $where[] = "p.scope = 'council'";
            if ($cityId !== null && $cityId > 0) {
                $where[] = "(p.city_id = :city_id OR p.city_id IS NULL)";
                $params['city_id'] = $cityId;
            }
        } elseif ($scope === 'parliament') {
            $where[] = "(p.scope = 'parliament' OR p.scope IS NULL)";
        }

        $district = trim((string) ($query['district'] ?? ''));
        if ($district !== '') {
            $where[] = 'p.district_label LIKE :district';
            $params['district'] = '%' . $district . '%';
        }

        if ($tab === 'mine') {
            $where[] = 'p.author_id = :uid';
            $params['uid'] = $userId;
        } elseif ($tab === 'followed') {
            $where[] = 'p.status = \'published\'';
            $where[] = '(EXISTS (SELECT 1 FROM people_topic_follows tf WHERE tf.topic_id = p.topic_id AND tf.user_id = :uid)
                OR EXISTS (SELECT 1 FROM people_post_follows pf WHERE pf.post_id = p.id AND pf.user_id = :uid2))';
            $params['uid'] = $userId;
            $params['uid2'] = $userId;
        } elseif ($tab === 'suggestions') {
            $where[] = 'p.status = \'published\'';
            $where[] = 'p.linked_suggestion_id IS NOT NULL';
            if ($cityId !== null && $cityId > 0) {
                $where[] = '(p.city_id = :sug_city_id OR p.city_id IS NULL)';
                $params['sug_city_id'] = $cityId;
            }
        } else {
            $where[] = 'p.status = \'published\'';
        }

        if ($topicId > 0) {
            $where[] = 'p.topic_id = :topic_id';
            $params['topic_id'] = $topicId;
        }
        if ($q !== '') {
            $where[] = '(p.title LIKE :q OR p.body LIKE :q2)';
            $params['q'] = '%' . $q . '%';
            $params['q2'] = '%' . $q . '%';
        }

        $sqlWhere = implode(' AND ', $where);
        $countStmt = $this->db->prepare("SELECT COUNT(*) FROM people_posts p WHERE {$sqlWhere}");
        $countStmt->execute($params);
        $total = (int) $countStmt->fetchColumn();

        $sql = "SELECT p.*, t.title AS topic_title, t.slug AS topic_slug, t.icon_key AS topic_icon,
                       u.first_name, u.last_name, u.avatar_url, u.role,
                       cr.title AS resolution_title,
                       cs.title AS council_suggestion_title,
                       (SELECT COUNT(*) FROM people_post_saves s WHERE s.post_id = p.id AND s.user_id = :viewer) AS saved_by_me
                FROM people_posts p
                LEFT JOIN people_topics t ON t.id = p.topic_id
                INNER JOIN users u ON u.id = p.author_id
                LEFT JOIN city_resolutions cr ON cr.id = p.linked_resolution_id
                LEFT JOIN council_suggestions cs ON cs.id = p.linked_council_suggestion_id
                WHERE {$sqlWhere}
                ORDER BY COALESCE(p.published_at, p.created_at) DESC, p.id DESC
                LIMIT {$perPage} OFFSET {$offset}";
        $params['viewer'] = $userId;
        $stmt = $this->db->prepare($sql);
        $stmt->execute($params);
        $rows = $stmt->fetchAll(PDO::FETCH_ASSOC);

        return [
            'items' => array_map(fn (array $r) => $this->serializePost($r, $userId), $rows),
            'total' => $total,
            'page' => $page,
            'perPage' => $perPage,
        ];
    }

    public function myActivity(int $userId, array $query): array
    {
        $kind = (string) ($query['kind'] ?? 'posts'); // posts | replies | saved
        $filter = (string) ($query['filter'] ?? 'all'); // all | drafts | needs_attention

        if ($kind === 'saved') {
            $stmt = $this->db->prepare(
                'SELECT p.*, t.title AS topic_title, t.slug AS topic_slug, t.icon_key AS topic_icon,
                        u.first_name, u.last_name, u.avatar_url, u.role, 1 AS saved_by_me
                 FROM people_post_saves s
                 INNER JOIN people_posts p ON p.id = s.post_id AND p.deleted_at IS NULL
                 LEFT JOIN people_topics t ON t.id = p.topic_id
                 INNER JOIN users u ON u.id = p.author_id
                 WHERE s.user_id = :uid
                 ORDER BY s.created_at DESC'
            );
            $stmt->execute(['uid' => $userId]);
            return ['items' => array_map(fn (array $r) => $this->serializePost($r, $userId), $stmt->fetchAll(PDO::FETCH_ASSOC))];
        }

        if ($kind === 'replies') {
            $stmt = $this->db->prepare(
                'SELECT r.id, r.body, r.created_at, r.post_id, p.title AS post_title
                 FROM people_post_replies r
                 INNER JOIN people_posts p ON p.id = r.post_id AND p.deleted_at IS NULL
                 WHERE r.author_id = :uid AND r.deleted_at IS NULL
                 ORDER BY r.id DESC LIMIT 100'
            );
            $stmt->execute(['uid' => $userId]);
            $items = [];
            foreach ($stmt->fetchAll(PDO::FETCH_ASSOC) as $row) {
                $items[] = [
                    'id' => (int) $row['id'],
                    'body' => (string) $row['body'],
                    'postId' => (int) $row['post_id'],
                    'postTitle' => (string) $row['post_title'],
                    'createdAt' => (string) $row['created_at'],
                ];
            }
            return ['items' => $items];
        }

        $where = ['p.author_id = :uid', 'p.deleted_at IS NULL'];
        $params = ['uid' => $userId];
        if ($filter === 'drafts') {
            $where[] = "p.status = 'draft'";
        } elseif ($filter === 'needs_attention') {
            $where[] = "p.status IN ('needs_edit','pending_review')";
        }
        $sqlWhere = implode(' AND ', $where);
        $stmt = $this->db->prepare(
            "SELECT p.*, t.title AS topic_title, t.slug AS topic_slug, t.icon_key AS topic_icon,
                    u.first_name, u.last_name, u.avatar_url, u.role, 0 AS saved_by_me
             FROM people_posts p
             LEFT JOIN people_topics t ON t.id = p.topic_id
             INNER JOIN users u ON u.id = p.author_id
             WHERE {$sqlWhere}
             ORDER BY p.updated_at DESC"
        );
        $stmt->execute($params);
        return ['items' => array_map(fn (array $r) => $this->serializePost($r, $userId), $stmt->fetchAll(PDO::FETCH_ASSOC))];
    }

    public function getPost(int $userId, int $postId): array
    {
        $row = $this->findPostRow($postId);
        if ($row === null) {
            throw new RuntimeException('POST_NOT_FOUND');
        }
        $isAuthor = (int) $row['author_id'] === $userId;
        if (($row['status'] ?? '') !== 'published' && !$isAuthor) {
            throw new RuntimeException('POST_NOT_FOUND');
        }

        $replies = $this->listReplies($postId);
        return [
            'post' => $this->serializePost($row, $userId),
            'replies' => $replies,
        ];
    }

    public function createPost(int $userId, array $input): array
    {
        $title = trim((string) ($input['title'] ?? ''));
        $body = trim((string) ($input['body'] ?? ''));
        $topicId = (int) ($input['topicId'] ?? 0);
        $topicTitle = trim((string) ($input['topicTitle'] ?? $input['topicName'] ?? ''));
        $district = trim((string) ($input['districtLabel'] ?? $input['district'] ?? ''));
        $status = (string) ($input['status'] ?? 'draft');
        if (!in_array($status, ['draft', 'published'], true)) {
            $status = 'draft';
        }
        if ($title === '' || mb_strlen($title) < 3) {
            throw new RuntimeException('TITLE_REQUIRED');
        }
        if ($body === '') {
            throw new RuntimeException('BODY_REQUIRED');
        }

        $scope = (string) ($input['scope'] ?? 'parliament');
        if (!in_array($scope, ['parliament', 'council'], true)) {
            $scope = 'parliament';
        }

        if ($topicId > 0 && !$this->topicExists($topicId)) {
            throw new RuntimeException('TOPIC_NOT_FOUND');
        }
        if ($topicId <= 0 && $topicTitle !== '') {
            $topicId = $this->resolveOrCreateTopicId($topicTitle, $scope) ?? 0;
        }
        $cityId = isset($input['cityId']) && is_numeric($input['cityId']) && (int) $input['cityId'] > 0
            ? (int) $input['cityId']
            : null;
        $councilId = isset($input['councilId']) && is_numeric($input['councilId']) ? (int) $input['councilId'] : null;
        $linkedSuggestion = (int) ($input['linkedSuggestionId'] ?? 0);
        $linkedLaw = (int) ($input['linkedLawId'] ?? 0);
        $linkedResolution = isset($input['linkedResolutionId']) && is_numeric($input['linkedResolutionId']) ? (int) $input['linkedResolutionId'] : null;
        $linkedCouncilSuggestion = isset($input['linkedCouncilSuggestionId']) && is_numeric($input['linkedCouncilSuggestionId']) ? (int) $input['linkedCouncilSuggestionId'] : null;
        $pollId = $this->maybeCreatePoll($input['poll'] ?? null);

        $stmt = $this->db->prepare(
            'INSERT INTO people_posts
             (author_id, topic_id, title, body, district_label, status, visibility,
              linked_suggestion_id, linked_law_id, poll_id, published_at,
              scope, city_id, council_id, linked_resolution_id, linked_council_suggestion_id)
             VALUES
             (:author_id, :topic_id, :title, :body, :district_label, :status, \'public\',
              :linked_suggestion_id, :linked_law_id, :poll_id, :published_at,
              :scope, :city_id, :council_id, :linked_resolution_id, :linked_council_suggestion_id)'
        );
        $publishedAt = $status === 'published' ? date('Y-m-d H:i:s') : null;
        $stmt->execute([
            'author_id' => $userId,
            'topic_id' => $topicId > 0 ? $topicId : null,
            'title' => $title,
            'body' => $body,
            'district_label' => $district !== '' ? $district : $this->userDistrictLabel($userId),
            'status' => $status,
            'linked_suggestion_id' => $linkedSuggestion > 0 ? $linkedSuggestion : null,
            'linked_law_id' => $linkedLaw > 0 ? $linkedLaw : null,
            'poll_id' => $pollId,
            'published_at' => $publishedAt,
            'scope' => $scope,
            'city_id' => $cityId,
            'council_id' => $councilId,
            'linked_resolution_id' => $linkedResolution > 0 ? $linkedResolution : null,
            'linked_council_suggestion_id' => $linkedCouncilSuggestion > 0 ? $linkedCouncilSuggestion : null,
        ]);
        $id = (int) $this->db->lastInsertId();
        return $this->getPost($userId, $id);
    }

    public function updatePost(int $userId, int $postId, array $input): array
    {
        $row = $this->findPostRow($postId);
        if ($row === null || (int) $row['author_id'] !== $userId) {
            throw new RuntimeException('POST_NOT_FOUND');
        }
        $title = array_key_exists('title', $input) ? trim((string) $input['title']) : (string) $row['title'];
        $body = array_key_exists('body', $input) ? trim((string) $input['body']) : (string) $row['body'];
        $topicId = array_key_exists('topicId', $input) ? (int) $input['topicId'] : (int) ($row['topic_id'] ?? 0);
        $topicTitle = trim((string) ($input['topicTitle'] ?? $input['topicName'] ?? ''));
        if ($topicTitle !== '' && (!array_key_exists('topicId', $input) || (int) $input['topicId'] <= 0)) {
            $rowScope = (string) ($row['scope'] ?? 'parliament');
            $topicId = $this->resolveOrCreateTopicId($topicTitle, $rowScope) ?? 0;
        }
        $district = array_key_exists('districtLabel', $input)
            ? trim((string) $input['districtLabel'])
            : (string) ($row['district_label'] ?? '');

        if ($title === '' || $body === '') {
            throw new RuntimeException('VALIDATION_EMPTY');
        }

        $status = (string) $row['status'];
        // پس از ویرایش پست needs_edit → pending_review
        if ($status === 'needs_edit') {
            $status = 'pending_review';
        }

        $stmt = $this->db->prepare(
            'UPDATE people_posts
             SET title = :title, body = :body, topic_id = :topic_id, district_label = :district_label,
                 status = :status,
                 linked_suggestion_id = COALESCE(:linked_suggestion_id, linked_suggestion_id),
                 linked_law_id = COALESCE(:linked_law_id, linked_law_id)
             WHERE id = :id'
        );
        $ls = isset($input['linkedSuggestionId']) ? (int) $input['linkedSuggestionId'] : null;
        $ll = isset($input['linkedLawId']) ? (int) $input['linkedLawId'] : null;
        $stmt->execute([
            'title' => $title,
            'body' => $body,
            'topic_id' => $topicId > 0 ? $topicId : null,
            'district_label' => $district !== '' ? $district : null,
            'status' => $status,
            'linked_suggestion_id' => $ls !== null && $ls > 0 ? $ls : null,
            'linked_law_id' => $ll !== null && $ll > 0 ? $ll : null,
            'id' => $postId,
        ]);

        if (!empty($input['poll']) && empty($row['poll_id'])) {
            $pollId = $this->maybeCreatePoll($input['poll']);
            if ($pollId !== null) {
                $this->db->prepare('UPDATE people_posts SET poll_id = :p WHERE id = :id')
                    ->execute(['p' => $pollId, 'id' => $postId]);
            }
        }

        return $this->getPost($userId, $postId);
    }

    public function publishPost(int $userId, int $postId): array
    {
        $row = $this->findPostRow($postId);
        if ($row === null || (int) $row['author_id'] !== $userId) {
            throw new RuntimeException('POST_NOT_FOUND');
        }
        $this->db->prepare(
            "UPDATE people_posts SET status = 'published', published_at = COALESCE(published_at, NOW()) WHERE id = :id"
        )->execute(['id' => $postId]);
        return $this->getPost($userId, $postId);
    }

    public function uploadImage(int $userId, int $postId, array $file): array
    {
        $row = $this->findPostRow($postId);
        if ($row === null || (int) $row['author_id'] !== $userId) {
            throw new RuntimeException('POST_NOT_FOUND');
        }
        if (($file['error'] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_OK) {
            throw new RuntimeException('IMAGE_UPLOAD_FAILED');
        }
        $tmp = (string) ($file['tmp_name'] ?? '');
        if ($tmp === '' || !is_uploaded_file($tmp)) {
            throw new RuntimeException('IMAGE_UPLOAD_FAILED');
        }
        $size = (int) ($file['size'] ?? 0);
        if ($size > 8 * 1024 * 1024) {
            throw new RuntimeException('IMAGE_TOO_LARGE');
        }
        $finfo = new \finfo(FILEINFO_MIME_TYPE);
        $mime = (string) $finfo->file($tmp);
        $ext = match ($mime) {
            'image/jpeg' => 'jpg',
            'image/png' => 'png',
            'image/webp' => 'webp',
            'image/gif' => 'gif',
            default => throw new RuntimeException('IMAGE_INVALID_TYPE'),
        };
        $dir = dirname(__DIR__) . '/uploads/people_dialogue';
        if (!is_dir($dir) && !mkdir($dir, 0775, true) && !is_dir($dir)) {
            throw new RuntimeException('IMAGE_UPLOAD_FAILED');
        }
        $filename = 'post_' . $postId . '_' . bin2hex(random_bytes(8)) . '.' . $ext;
        if (!move_uploaded_file($tmp, $dir . '/' . $filename)) {
            throw new RuntimeException('IMAGE_UPLOAD_FAILED');
        }
        $baseUrl = rtrim((string) ($this->config['app']['url'] ?? ''), '/');
        $url = $baseUrl . '/uploads/people_dialogue/' . $filename;
        $this->db->prepare('UPDATE people_posts SET image_path = :p WHERE id = :id')
            ->execute(['p' => $url, 'id' => $postId]);
        return $this->getPost($userId, $postId);
    }

    public function addReply(int $userId, int $postId, array $input): array
    {
        $row = $this->findPostRow($postId);
        if ($row === null || ($row['status'] ?? '') !== 'published') {
            throw new RuntimeException('POST_NOT_FOUND');
        }
        $body = trim((string) ($input['body'] ?? ''));
        if ($body === '') {
            throw new RuntimeException('BODY_REQUIRED');
        }
        $parentId = (int) ($input['parentReplyId'] ?? 0);
        if ($parentId > 0) {
            $p = $this->db->prepare(
                'SELECT id, parent_reply_id FROM people_post_replies WHERE id = :id AND post_id = :post AND deleted_at IS NULL'
            );
            $p->execute(['id' => $parentId, 'post' => $postId]);
            $parent = $p->fetch(PDO::FETCH_ASSOC);
            if (!$parent) {
                throw new RuntimeException('REPLY_NOT_FOUND');
            }
            // فقط یک سطح تو در تو
            if ($parent['parent_reply_id'] !== null) {
                $parentId = (int) $parent['parent_reply_id'];
            }
        }

        $role = $this->userRole($userId);
        $isCouncil = ($row['scope'] ?? '') === 'council';
        $isOffice = in_array($role, ['representative', 'office_chief', 'admin', 'council_member'], true) ? 1 : 0;
        $officeTitle = null;
        if ($isOffice) {
            if ($isCouncil || $role === 'council_member') {
                $officeTitle = $role === 'admin' ? 'روابط عمومی شورا' : 'شورای اسلامی شهر';
            } else {
                $officeTitle = $role === 'admin' ? 'ناظر گفتگو' : 'دفتر نماینده';
            }
        }

        $stmt = $this->db->prepare(
            'INSERT INTO people_post_replies (post_id, author_id, parent_reply_id, body, is_office, office_title)
             VALUES (:post_id, :author_id, :parent_reply_id, :body, :is_office, :office_title)'
        );
        $stmt->execute([
            'post_id' => $postId,
            'author_id' => $userId,
            'parent_reply_id' => $parentId > 0 ? $parentId : null,
            'body' => $body,
            'is_office' => $isOffice,
            'office_title' => $officeTitle,
        ]);
        $this->db->prepare('UPDATE people_posts SET reply_count = reply_count + 1 WHERE id = :id')
            ->execute(['id' => $postId]);

        return $this->getPost($userId, $postId);
    }

    public function toggleSave(int $userId, int $postId): array
    {
        $row = $this->findPostRow($postId);
        if ($row === null) {
            throw new RuntimeException('POST_NOT_FOUND');
        }
        $check = $this->db->prepare('SELECT 1 FROM people_post_saves WHERE post_id = :p AND user_id = :u');
        $check->execute(['p' => $postId, 'u' => $userId]);
        if ($check->fetchColumn()) {
            $this->db->prepare('DELETE FROM people_post_saves WHERE post_id = :p AND user_id = :u')
                ->execute(['p' => $postId, 'u' => $userId]);
            $this->db->prepare('UPDATE people_posts SET save_count = GREATEST(0, CAST(save_count AS SIGNED) - 1) WHERE id = :id')
                ->execute(['id' => $postId]);
            $saved = false;
        } else {
            $this->db->prepare('INSERT INTO people_post_saves (post_id, user_id) VALUES (:p, :u)')
                ->execute(['p' => $postId, 'u' => $userId]);
            $this->db->prepare('UPDATE people_posts SET save_count = save_count + 1 WHERE id = :id')
                ->execute(['id' => $postId]);
            $saved = true;
        }
        return ['saved' => $saved, 'post' => $this->serializePost($this->findPostRow($postId) ?? $row, $userId)];
    }

    public function followTopic(int $userId, int $topicId, bool $follow): array
    {
        if (!$this->topicExists($topicId)) {
            throw new RuntimeException('TOPIC_NOT_FOUND');
        }
        if ($follow) {
            $this->db->prepare(
                'INSERT IGNORE INTO people_topic_follows (topic_id, user_id) VALUES (:t, :u)'
            )->execute(['t' => $topicId, 'u' => $userId]);
        } else {
            $this->db->prepare('DELETE FROM people_topic_follows WHERE topic_id = :t AND user_id = :u')
                ->execute(['t' => $topicId, 'u' => $userId]);
        }
        return ['followed' => $follow];
    }

    public function followPost(int $userId, int $postId, bool $follow): array
    {
        if ($this->findPostRow($postId) === null) {
            throw new RuntimeException('POST_NOT_FOUND');
        }
        if ($follow) {
            $this->db->prepare(
                'INSERT IGNORE INTO people_post_follows (post_id, user_id) VALUES (:p, :u)'
            )->execute(['p' => $postId, 'u' => $userId]);
        } else {
            $this->db->prepare('DELETE FROM people_post_follows WHERE post_id = :p AND user_id = :u')
                ->execute(['p' => $postId, 'u' => $userId]);
        }
        return ['followed' => $follow];
    }

    public function reportPost(int $userId, int $postId, array $input): array
    {
        if ($this->findPostRow($postId) === null) {
            throw new RuntimeException('POST_NOT_FOUND');
        }
        $reason = (string) ($input['reason'] ?? '');
        if (!in_array($reason, self::REPORT_REASONS, true)) {
            throw new RuntimeException('INVALID_REASON');
        }
        $note = trim((string) ($input['note'] ?? ''));
        $this->db->prepare(
            'INSERT INTO people_post_reports (post_id, reporter_id, reason, note)
             VALUES (:p, :u, :r, :n)'
        )->execute([
            'p' => $postId,
            'u' => $userId,
            'r' => $reason,
            'n' => $note !== '' ? $note : null,
        ]);
        return ['ok' => true];
    }

    public function appealPost(int $userId, int $postId, array $input): array
    {
        $row = $this->findPostRow($postId);
        if ($row === null || (int) $row['author_id'] !== $userId) {
            throw new RuntimeException('POST_NOT_FOUND');
        }
        if (($row['status'] ?? '') !== 'needs_edit') {
            throw new RuntimeException('APPEAL_NOT_ALLOWED');
        }
        $explanation = trim((string) ($input['explanation'] ?? ''));
        if ($explanation === '') {
            throw new RuntimeException('EXPLANATION_REQUIRED');
        }
        $this->db->prepare(
            'INSERT INTO people_post_appeals (post_id, user_id, explanation) VALUES (:p, :u, :e)'
        )->execute(['p' => $postId, 'u' => $userId, 'e' => $explanation]);
        $this->db->prepare("UPDATE people_posts SET status = 'pending_review' WHERE id = :id")
            ->execute(['id' => $postId]);
        return $this->getPost($userId, $postId);
    }

    /** جمع‌بندی گفتگو → پیش‌نویس پیشنهاد */
    public function convertToSuggestion(int $userId, int $postId, array $input): array
    {
        $row = $this->findPostRow($postId);
        if ($row === null || ($row['status'] ?? '') !== 'published') {
            throw new RuntimeException('POST_NOT_FOUND');
        }
        $summary = trim((string) ($input['summary'] ?? ''));
        if ($summary === '') {
            throw new RuntimeException('SUMMARY_REQUIRED');
        }
        $title = trim((string) ($input['title'] ?? $row['title']));
        $result = $this->suggestions->create($userId, [
            'title' => $title,
            'description' => $summary,
            'suggestionType' => 'problemAndSolution',
            'publishToPeopleNetwork' => false,
            'cityId' => null,
        ]);
        return [
            'suggestion' => $result['suggestion'] ?? $result,
            'postId' => $postId,
        ];
    }

    /** ادمین: علامت‌گذاری نیاز به ویرایش */
    public function adminSetNeedsEdit(int $adminId, int $postId, array $input): array
    {
        $row = $this->findPostRow($postId);
        if ($row === null) {
            throw new RuntimeException('POST_NOT_FOUND');
        }
        $reason = trim((string) ($input['reason'] ?? ''));
        $note = trim((string) ($input['note'] ?? ''));
        if ($reason === '') {
            throw new RuntimeException('REASON_REQUIRED');
        }
        $this->db->prepare(
            "UPDATE people_posts
             SET status = 'needs_edit', review_reason = :r, reviewer_note = :n,
                 reviewed_at = NOW(), reviewed_by = :admin
             WHERE id = :id"
        )->execute([
            'r' => $reason,
            'n' => $note !== '' ? $note : null,
            'admin' => $adminId,
            'id' => $postId,
        ]);
        return ['post' => $this->serializePost($this->findPostRow($postId) ?? $row, $adminId)];
    }

    public function adminListReports(): array
    {
        $rows = $this->db->query(
            'SELECT r.*, p.title AS post_title
             FROM people_post_reports r
             INNER JOIN people_posts p ON p.id = r.post_id
             WHERE r.status = \'open\'
             ORDER BY r.id DESC LIMIT 100'
        )->fetchAll(PDO::FETCH_ASSOC);
        return ['items' => $rows];
    }

    // ---- helpers ----

    private function findPostRow(int $id): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT p.*, t.title AS topic_title, t.slug AS topic_slug, t.icon_key AS topic_icon,
                    u.first_name, u.last_name, u.avatar_url, u.role,
                    cr.title AS resolution_title,
                    cs.title AS council_suggestion_title
             FROM people_posts p
             LEFT JOIN people_topics t ON t.id = p.topic_id
             INNER JOIN users u ON u.id = p.author_id
             LEFT JOIN city_resolutions cr ON cr.id = p.linked_resolution_id
             LEFT JOIN council_suggestions cs ON cs.id = p.linked_council_suggestion_id
             WHERE p.id = :id AND p.deleted_at IS NULL LIMIT 1'
        );
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);
        return $row ?: null;
    }

    private function listReplies(int $postId): array
    {
        $stmt = $this->db->prepare(
            'SELECT r.*, u.first_name, u.last_name, u.avatar_url, u.role
             FROM people_post_replies r
             INNER JOIN users u ON u.id = r.author_id
             WHERE r.post_id = :p AND r.deleted_at IS NULL
             ORDER BY r.id ASC'
        );
        $stmt->execute(['p' => $postId]);
        $rows = $stmt->fetchAll(PDO::FETCH_ASSOC);
        $roots = [];
        $children = [];
        foreach ($rows as $row) {
            $item = $this->serializeReply($row);
            $parent = $row['parent_reply_id'] !== null ? (int) $row['parent_reply_id'] : null;
            if ($parent === null) {
                $roots[] = $item + ['children' => []];
            } else {
                $children[$parent][] = $item;
            }
        }
        foreach ($roots as &$root) {
            $root['children'] = $children[(int) $root['id']] ?? [];
        }
        unset($root);
        return $roots;
    }

    private function serializePost(array $row, int $viewerId): array
    {
        $authorId = (int) $row['author_id'];
        $saved = isset($row['saved_by_me'])
            ? (int) $row['saved_by_me'] > 0
            : $this->isSaved($viewerId, (int) $row['id']);

        $poll = null;
        if (!empty($row['poll_id'])) {
            $poll = $this->loadPoll((int) $row['poll_id'], $viewerId);
        }

        return [
            'id' => (int) $row['id'],
            'title' => (string) $row['title'],
            'body' => (string) $row['body'],
            'status' => (string) $row['status'],
            'visibility' => (string) ($row['visibility'] ?? 'public'),
            'districtLabel' => (string) ($row['district_label'] ?? ''),
            'scope' => (string) ($row['scope'] ?? 'parliament'),
            'cityId' => isset($row['city_id']) && $row['city_id'] !== null ? (int) $row['city_id'] : null,
            'councilId' => isset($row['council_id']) && $row['council_id'] !== null ? (int) $row['council_id'] : null,
            'topic' => !empty($row['topic_id']) ? [
                'id' => (int) $row['topic_id'],
                'slug' => (string) ($row['topic_slug'] ?? ''),
                'title' => (string) ($row['topic_title'] ?? ''),
                'iconKey' => (string) ($row['topic_icon'] ?? ''),
            ] : null,
            'author' => [
                'id' => $authorId,
                'fullName' => trim(($row['first_name'] ?? '') . ' ' . ($row['last_name'] ?? '')),
                'avatarUrl' => $row['avatar_url'] ?? null,
                'role' => (string) ($row['role'] ?? 'citizen'),
            ],
            'imageUrl' => $row['image_path'] ?? null,
            'linkedSuggestionId' => isset($row['linked_suggestion_id']) ? (int) $row['linked_suggestion_id'] : null,
            'linkedLawId' => isset($row['linked_law_id']) ? (int) $row['linked_law_id'] : null,
            'linkedResolutionId' => isset($row['linked_resolution_id']) ? (int) $row['linked_resolution_id'] : null,
            'linkedResolutionTitle' => $row['resolution_title'] ?? null,
            'linkedCouncilSuggestionId' => isset($row['linked_council_suggestion_id']) ? (int) $row['linked_council_suggestion_id'] : null,
            'linkedCouncilSuggestionTitle' => $row['council_suggestion_title'] ?? null,
            'poll' => $poll,
            'replyCount' => (int) ($row['reply_count'] ?? 0),
            'saveCount' => (int) ($row['save_count'] ?? 0),
            'savedByMe' => $saved,
            'reviewReason' => $row['review_reason'] ?? null,
            'reviewerNote' => $row['reviewer_note'] ?? null,
            'reviewedAt' => $row['reviewed_at'] ?? null,
            'publishedAt' => $row['published_at'] ?? null,
            'createdAt' => (string) $row['created_at'],
            'updatedAt' => (string) ($row['updated_at'] ?? $row['created_at']),
            'isMine' => $authorId === $viewerId,
        ];
    }

    private function serializeReply(array $row): array
    {
        return [
            'id' => (int) $row['id'],
            'body' => (string) $row['body'],
            'parentReplyId' => $row['parent_reply_id'] !== null ? (int) $row['parent_reply_id'] : null,
            'isOffice' => (bool) ($row['is_office'] ?? 0),
            'officeTitle' => $row['office_title'] ?? null,
            'author' => [
                'id' => (int) $row['author_id'],
                'fullName' => trim(($row['first_name'] ?? '') . ' ' . ($row['last_name'] ?? '')),
                'avatarUrl' => $row['avatar_url'] ?? null,
                'role' => (string) ($row['role'] ?? 'citizen'),
            ],
            'createdAt' => (string) $row['created_at'],
        ];
    }

    private function isSaved(int $userId, int $postId): bool
    {
        $s = $this->db->prepare('SELECT 1 FROM people_post_saves WHERE post_id = :p AND user_id = :u');
        $s->execute(['p' => $postId, 'u' => $userId]);
        return (bool) $s->fetchColumn();
    }

    private function topicExists(int $id): bool
    {
        $s = $this->db->prepare('SELECT 1 FROM people_topics WHERE id = :id AND is_active = 1');
        $s->execute(['id' => $id]);
        return (bool) $s->fetchColumn();
    }

    private function userRole(int $userId): string
    {
        $s = $this->db->prepare('SELECT role FROM users WHERE id = :id');
        $s->execute(['id' => $userId]);
        return (string) ($s->fetchColumn() ?: 'citizen');
    }

    private function userDistrictLabel(int $userId): string
    {
        $s = $this->db->prepare(
            'SELECT COALESCE(u.electoral_district, c.name, \'\') AS label
             FROM users u LEFT JOIN cities c ON c.id = u.city_id WHERE u.id = :id'
        );
        $s->execute(['id' => $userId]);
        return (string) ($s->fetchColumn() ?: '');
    }

    /** @param mixed $poll */
    private function maybeCreatePoll($poll): ?int
    {
        if (!is_array($poll)) {
            return null;
        }
        $question = trim((string) ($poll['question'] ?? ''));
        $options = $poll['options'] ?? [];
        if ($question === '' || !is_array($options) || count($options) < 2) {
            return null;
        }
        $this->db->prepare('INSERT INTO network_polls (question) VALUES (:q)')->execute(['q' => $question]);
        $pollId = (int) $this->db->lastInsertId();
        $optStmt = $this->db->prepare(
            'INSERT INTO network_poll_options (poll_id, label, sort_order) VALUES (:p, :l, :s)'
        );
        $i = 0;
        foreach ($options as $opt) {
            $label = trim((string) $opt);
            if ($label === '') {
                continue;
            }
            $optStmt->execute(['p' => $pollId, 'l' => $label, 's' => $i++]);
            if ($i >= 5) {
                break;
            }
        }
        if ($i < 2) {
            $this->db->prepare('DELETE FROM network_polls WHERE id = :id')->execute(['id' => $pollId]);
            return null;
        }
        return $pollId;
    }

    private function loadPoll(int $pollId, int $viewerId): ?array
    {
        $p = $this->db->prepare('SELECT id, question FROM network_polls WHERE id = :id');
        $p->execute(['id' => $pollId]);
        $poll = $p->fetch(PDO::FETCH_ASSOC);
        if (!$poll) {
            return null;
        }
        $opts = $this->db->prepare(
            'SELECT o.id, o.label, o.sort_order,
                    (SELECT COUNT(*) FROM network_poll_votes v WHERE v.option_id = o.id) AS votes
             FROM network_poll_options o WHERE o.poll_id = :p ORDER BY o.sort_order ASC'
        );
        $opts->execute(['p' => $pollId]);
        $options = [];
        $total = 0;
        foreach ($opts->fetchAll(PDO::FETCH_ASSOC) as $o) {
            $v = (int) $o['votes'];
            $total += $v;
            $options[] = [
                'id' => (int) $o['id'],
                'label' => (string) $o['label'],
                'votes' => $v,
            ];
        }
        $my = $this->db->prepare(
            'SELECT option_id FROM network_poll_votes WHERE poll_id = :p AND user_id = :u'
        );
        $my->execute(['p' => $pollId, 'u' => $viewerId]);
        $myOption = $my->fetchColumn();

        return [
            'id' => (int) $poll['id'],
            'question' => (string) $poll['question'],
            'options' => $options,
            'totalVotes' => $total,
            'myOptionId' => $myOption !== false ? (int) $myOption : null,
        ];
    }

    public function votePoll(int $userId, int $pollId, int $optionId): array
    {
        $chk = $this->db->prepare(
            'SELECT 1 FROM network_poll_options WHERE id = :o AND poll_id = :p'
        );
        $chk->execute(['o' => $optionId, 'p' => $pollId]);
        if (!$chk->fetchColumn()) {
            throw new RuntimeException('POLL_NOT_FOUND');
        }
        $this->db->prepare('DELETE FROM network_poll_votes WHERE poll_id = :p AND user_id = :u')
            ->execute(['p' => $pollId, 'u' => $userId]);
        $this->db->prepare(
            'INSERT INTO network_poll_votes (poll_id, option_id, user_id) VALUES (:p, :o, :u)'
        )->execute(['p' => $pollId, 'o' => $optionId, 'u' => $userId]);

        return ['poll' => $this->loadPoll($pollId, $userId)];
    }

    private function resolveOrCreateTopicId(string $topicTitle, string $scope): ?int
    {
        $title = trim($topicTitle);
        if ($title === '') {
            return null;
        }
        $stmt = $this->db->prepare(
            'SELECT id FROM people_topics WHERE title = :t LIMIT 1'
        );
        $stmt->execute(['t' => $title]);
        $existing = $stmt->fetchColumn();
        if ($existing !== false) {
            return (int) $existing;
        }

        $slug = 'custom-' . substr(sha1(mb_strtolower($title) . '|' . microtime(true)), 0, 12);
        $ins = $this->db->prepare(
            'INSERT INTO people_topics (slug, title, icon_key, sort_order, is_active, scope)
             VALUES (:slug, :title, :icon, 999, 1, :scope)'
        );
        $ins->execute([
            'slug' => $slug,
            'title' => mb_substr($title, 0, 120),
            'icon' => 'tag',
            'scope' => $scope,
        ]);
        return (int) $this->db->lastInsertId();
    }
}
