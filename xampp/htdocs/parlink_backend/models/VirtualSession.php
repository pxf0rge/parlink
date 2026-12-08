<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

/**
 * لایه دسترسی به جداول جلسات مجازی (کشف، عضویت، چت، پرسش، یادآوری).
 * پخش تصویر/صدا روی SFU جداست و این‌جا نگه‌داری نمی‌شود.
 */
final class VirtualSession
{
    public function __construct(private readonly PDO $db)
    {
    }

    /** @param array<string, mixed> $data */
    public function create(array $data): int
    {
        $stmt = $this->db->prepare(
            'INSERT INTO virtual_sessions
                (rep_user_id, created_by_user_id, title, description, electoral_district,
                 status, scheduled_at, livekit_room, max_participants, scope, council_id, council_member_id, city_id)
             VALUES
                (:rep_user_id, :created_by_user_id, :title, :description, :electoral_district,
                 :status, :scheduled_at, :livekit_room, :max_participants, :scope, :council_id, :council_member_id, :city_id)'
        );
        $stmt->execute([
            'rep_user_id' => $data['repUserId'] ?? null,
            'created_by_user_id' => $data['createdByUserId'],
            'title' => $data['title'],
            'description' => $data['description'] ?? null,
            'electoral_district' => $data['electoralDistrict'] ?? null,
            'status' => $data['status'] ?? 'scheduled',
            'scheduled_at' => $data['scheduledAt'] ?? null,
            'livekit_room' => $data['livekitRoom'] ?? null,
            'max_participants' => $data['maxParticipants'] ?? null,
            'scope' => $data['scope'] ?? 'parliament',
            'council_id' => $data['councilId'] ?? null,
            'council_member_id' => $data['councilMemberId'] ?? null,
            'city_id' => $data['cityId'] ?? null,
        ]);
        return (int) $this->db->lastInsertId();
    }

    public function findById(int $id): ?array
    {
        $stmt = $this->db->prepare('SELECT * FROM virtual_sessions WHERE id = :id LIMIT 1');
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch();
        return $row === false ? null : $row;
    }

    /**
     * جزئیات جلسه همراه نام نماینده یا عضو شورا و شمارنده‌های زنده.
     *
     * @return array<string, mixed>|null
     */
    public function findEnriched(int $id, ?int $viewerId = null): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT s.*,
                    TRIM(COALESCE(cm.full_name, CONCAT(COALESCE(u.first_name, \'\'), \' \', COALESCE(u.last_name, \'\')))) AS rep_name,
                    COALESCE(cm.photo_url, u.avatar_url) AS rep_avatar,
                    COALESCE(cm.role, \'عضو شورا\') AS host_role,
                    cm.commission AS host_commission,
                    c.city_name,
                    (SELECT COUNT(*) FROM virtual_session_participants p
                      WHERE p.session_id = s.id AND p.left_at IS NULL) AS live_participants,
                    (SELECT COUNT(*) FROM virtual_session_participants p
                      WHERE p.session_id = s.id) AS total_participants
             FROM virtual_sessions s
             LEFT JOIN users u ON u.id = s.rep_user_id
             LEFT JOIN council_members cm ON cm.id = s.council_member_id
             LEFT JOIN councils c ON c.id = s.council_id
             WHERE s.id = :id LIMIT 1'
        );
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch();
        if ($row === false) {
            return null;
        }
        if ($viewerId !== null && $viewerId > 0) {
            $row['joinedByMe'] = $this->isParticipant($id, $viewerId);
            $row['remindedByMe'] = $this->hasReminder($id, $viewerId);
        } else {
            $row['joinedByMe'] = false;
            $row['remindedByMe'] = false;
        }
        return $row;
    }

    /**
     * فهرست جلسات یک حوزه مجلس — زنده‌ها اول، بعد زمان‌بندی‌شده‌ها.
     *
     * @return list<array<string, mixed>>
     */
    public function listForDistrict(?string $district, int $limit = 50): array
    {
        if ($district === null || $district === '') {
            $stmt = $this->db->prepare(
                'SELECT s.*,
                        TRIM(CONCAT(COALESCE(u.first_name, \'\'), \' \', COALESCE(u.last_name, \'\'))) AS rep_name,
                        u.avatar_url AS rep_avatar,
                        (SELECT COUNT(*) FROM virtual_session_participants p
                          WHERE p.session_id = s.id AND p.left_at IS NULL) AS live_participants
                 FROM virtual_sessions s
                 JOIN users u ON u.id = s.rep_user_id
                 WHERE (s.scope = \'parliament\' OR s.scope IS NULL OR s.council_id IS NULL)
                   AND s.status IN (\'live\', \'scheduled\')
                 ORDER BY FIELD(s.status, \'live\', \'scheduled\'), s.scheduled_at IS NULL, s.scheduled_at ASC, s.id DESC
                 LIMIT :limit'
            );
            $stmt->bindValue('limit', $limit, PDO::PARAM_INT);
        } else {
            $stmt = $this->db->prepare(
                'SELECT s.*,
                        TRIM(CONCAT(COALESCE(u.first_name, \'\'), \' \', COALESCE(u.last_name, \'\'))) AS rep_name,
                        u.avatar_url AS rep_avatar,
                        (SELECT COUNT(*) FROM virtual_session_participants p
                          WHERE p.session_id = s.id AND p.left_at IS NULL) AS live_participants
                 FROM virtual_sessions s
                 JOIN users u ON u.id = s.rep_user_id
                 WHERE (s.scope = \'parliament\' OR s.scope IS NULL OR s.council_id IS NULL)
                   AND ((s.status = \'live\') OR (s.status = \'scheduled\' AND (s.electoral_district = :district OR s.electoral_district IS NULL)))
                 ORDER BY FIELD(s.status, \'live\', \'scheduled\'), s.scheduled_at IS NULL, s.scheduled_at ASC, s.id DESC
                 LIMIT :limit'
            );
            $stmt->bindValue('district', $district);
            $stmt->bindValue('limit', $limit, PDO::PARAM_INT);
        }
        $stmt->execute();
        return $stmt->fetchAll() ?: [];
    }

    /**
     * فهرست جلسات شورای شهر یک شهر خاص — زنده‌ها اول، بعد زمان‌بندی‌شده‌ها.
     *
     * @return list<array<string, mixed>>
     */
    public function listForCouncil(?int $cityId = null, ?int $councilId = null, int $limit = 50): array
    {
        $sql = 'SELECT s.*,
                       TRIM(COALESCE(cm.full_name, CONCAT(COALESCE(u.first_name, \'\'), \' \', COALESCE(u.last_name, \'\')))) AS rep_name,
                       COALESCE(cm.photo_url, u.avatar_url) AS rep_avatar,
                       COALESCE(cm.role, \'عضو شورا\') AS host_role,
                       cm.commission AS host_commission,
                       c.city_name,
                       (SELECT COUNT(*) FROM virtual_session_participants p
                         WHERE p.session_id = s.id AND p.left_at IS NULL) AS live_participants,
                       (SELECT COUNT(*) FROM virtual_session_participants p
                         WHERE p.session_id = s.id) AS total_participants
                FROM virtual_sessions s
                LEFT JOIN users u ON u.id = s.rep_user_id
                LEFT JOIN council_members cm ON cm.id = s.council_member_id
                LEFT JOIN councils c ON c.id = s.council_id
                WHERE (s.scope = \'council\' OR s.council_id IS NOT NULL OR s.council_member_id IS NOT NULL)
                  AND s.status IN (\'live\', \'scheduled\')';

        $params = [];
        if ($councilId !== null && $councilId > 0) {
            $sql .= ' AND s.council_id = :cid';
            $params['cid'] = $councilId;
        } elseif ($cityId !== null && $cityId > 0) {
            $sql .= ' AND (s.city_id = :cityId OR c.city_id = :cityId2)';
            $params['cityId'] = $cityId;
            $params['cityId2'] = $cityId;
        }

        $sql .= ' ORDER BY FIELD(s.status, \'live\', \'scheduled\'), s.scheduled_at IS NULL, s.scheduled_at ASC, s.id DESC LIMIT :limit';

        $stmt = $this->db->prepare($sql);
        foreach ($params as $k => $v) {
            $stmt->bindValue($k, $v, PDO::PARAM_INT);
        }
        $stmt->bindValue('limit', $limit, PDO::PARAM_INT);
        $stmt->execute();
        return $stmt->fetchAll() ?: [];
    }

    /** @return list<array<string, mixed>> */
    public function listForRep(int $repUserId, int $limit = 100): array
    {
        $stmt = $this->db->prepare(
            'SELECT s.*,
                    (SELECT COUNT(*) FROM virtual_session_participants p
                      WHERE p.session_id = s.id AND p.left_at IS NULL) AS live_participants,
                    (SELECT COUNT(*) FROM virtual_session_participants p
                      WHERE p.session_id = s.id) AS total_participants
             FROM virtual_sessions s
             WHERE s.rep_user_id = :rid
             ORDER BY FIELD(s.status, \'live\', \'scheduled\', \'ended\', \'cancelled\'), s.id DESC
             LIMIT :limit'
        );
        $stmt->bindValue('rid', $repUserId, PDO::PARAM_INT);
        $stmt->bindValue('limit', $limit, PDO::PARAM_INT);
        $stmt->execute();
        return $stmt->fetchAll() ?: [];
    }

    /** @return list<array<string, mixed>> */
    public function listMine(int $userId, int $limit = 100): array
    {
        $stmt = $this->db->prepare(
            'SELECT s.*,
                    TRIM(COALESCE(cm.full_name, CONCAT(COALESCE(u.first_name, \'\'), \' \', COALESCE(u.last_name, \'\')))) AS rep_name,
                    COALESCE(cm.photo_url, u.avatar_url) AS rep_avatar,
                    COALESCE(cm.role, \'عضو شورا\') AS host_role,
                    cm.commission AS host_commission,
                    c.city_name,
                    (SELECT COUNT(*) FROM virtual_session_participants p
                      WHERE p.session_id = s.id AND p.left_at IS NULL) AS live_participants,
                    (SELECT COUNT(*) FROM virtual_session_participants p
                      WHERE p.session_id = s.id) AS total_participants,
                    EXISTS(SELECT 1 FROM virtual_session_participants p WHERE p.session_id = s.id AND p.user_id = :uid1) AS joinedByMe,
                    EXISTS(SELECT 1 FROM virtual_session_reminders r WHERE r.session_id = s.id AND r.user_id = :uid2) AS remindedByMe
             FROM virtual_sessions s
             LEFT JOIN users u ON u.id = s.rep_user_id
             LEFT JOIN council_members cm ON cm.id = s.council_member_id
             LEFT JOIN councils c ON c.id = s.council_id
             WHERE s.id IN (
                 SELECT session_id FROM virtual_session_participants WHERE user_id = :uid3
                 UNION
                 SELECT session_id FROM virtual_session_reminders WHERE user_id = :uid4
             )
             ORDER BY FIELD(s.status, \'live\', \'scheduled\', \'ended\', \'cancelled\'), s.id DESC
             LIMIT :limit'
        );
        $stmt->bindValue('uid1', $userId, PDO::PARAM_INT);
        $stmt->bindValue('uid2', $userId, PDO::PARAM_INT);
        $stmt->bindValue('uid3', $userId, PDO::PARAM_INT);
        $stmt->bindValue('uid4', $userId, PDO::PARAM_INT);
        $stmt->bindValue('limit', $limit, PDO::PARAM_INT);
        $stmt->execute();
        return $stmt->fetchAll() ?: [];
    }

    /**
     * فهرست تمام جلسات برای پنل ادمین با امکان فیلتر بر اساس وضعیت یا حوزه/شورا.
     *
     * @return list<array<string, mixed>>
     */
    public function listAllForAdmin(int $limit = 100, ?string $status = null, ?string $scope = null): array
    {
        $sql = 'SELECT s.*,
                       TRIM(COALESCE(cm.full_name, CONCAT(COALESCE(u.first_name, \'\'), \' \', COALESCE(u.last_name, \'\')))) AS rep_name,
                       COALESCE(cm.photo_url, u.avatar_url) AS rep_avatar,
                       COALESCE(cm.role, \'عضو شورا\') AS host_role,
                       c.city_name,
                       (SELECT COUNT(*) FROM virtual_session_participants p
                         WHERE p.session_id = s.id AND p.left_at IS NULL) AS live_participants,
                       (SELECT COUNT(*) FROM virtual_session_participants p
                         WHERE p.session_id = s.id) AS total_participants
                FROM virtual_sessions s
                LEFT JOIN users u ON u.id = s.rep_user_id
                LEFT JOIN council_members cm ON cm.id = s.council_member_id
                LEFT JOIN councils c ON c.id = s.council_id';

        $where = [];
        $params = [];
        if ($status !== null && $status !== '') {
            $where[] = 's.status = :status';
            $params['status'] = $status;
        }
        if ($scope !== null && $scope !== '' && $scope !== 'all') {
            if ($scope === 'council') {
                $where[] = "(s.scope = 'council' OR s.council_id IS NOT NULL)";
            } elseif ($scope === 'parliament') {
                $where[] = "(s.scope = 'parliament' OR (s.scope IS NULL AND s.council_id IS NULL))";
            }
        }
        if (!empty($where)) {
            $sql .= ' WHERE ' . implode(' AND ', $where);
        }

        $sql .= ' ORDER BY FIELD(s.status, \'live\', \'scheduled\', \'ended\', \'cancelled\'), s.id DESC LIMIT :limit';

        $stmt = $this->db->prepare($sql);
        foreach ($params as $k => $v) {
            $stmt->bindValue($k, $v);
        }
        $stmt->bindValue('limit', $limit, PDO::PARAM_INT);
        $stmt->execute();
        return $stmt->fetchAll() ?: [];
    }

    /** @param array<string, mixed> $fields */
    public function update(int $id, array $fields): void
    {
        $allowed = [
            'title', 'description', 'electoral_district', 'status', 'scheduled_at',
            'started_at', 'ended_at', 'livekit_room', 'max_participants',
            'peak_participants', 'recording_url', 'scope', 'council_id',
            'council_member_id', 'city_id',
        ];
        $sets = [];
        $params = ['id' => $id];
        foreach ($allowed as $col) {
            if (array_key_exists($col, $fields)) {
                $sets[] = "$col = :$col";
                $params[$col] = $fields[$col];
            }
        }
        if ($sets === []) {
            return;
        }
        $sql = 'UPDATE virtual_sessions SET ' . implode(', ', $sets) . ' WHERE id = :id';
        $this->db->prepare($sql)->execute($params);
    }

    // -- عضویت ---------------------------------------------------------------

    public function join(int $sessionId, int $userId): void
    {
        $stmt = $this->db->prepare(
            'INSERT INTO virtual_session_participants (session_id, user_id, left_at)
             VALUES (:sid, :uid, NULL)
             ON DUPLICATE KEY UPDATE left_at = NULL, joined_at = CURRENT_TIMESTAMP'
        );
        $stmt->execute(['sid' => $sessionId, 'uid' => $userId]);
    }

    public function leave(int $sessionId, int $userId): void
    {
        $stmt = $this->db->prepare(
            'UPDATE virtual_session_participants
             SET left_at = CURRENT_TIMESTAMP
             WHERE session_id = :sid AND user_id = :uid AND left_at IS NULL'
        );
        $stmt->execute(['sid' => $sessionId, 'uid' => $userId]);
    }

    public function isParticipant(int $sessionId, int $userId): bool
    {
        $stmt = $this->db->prepare(
            'SELECT 1 FROM virtual_session_participants
             WHERE session_id = :sid AND user_id = :uid AND left_at IS NULL LIMIT 1'
        );
        $stmt->execute(['sid' => $sessionId, 'uid' => $userId]);
        return $stmt->fetchColumn() !== false;
    }

    public function liveCount(int $sessionId): int
    {
        $stmt = $this->db->prepare(
            'SELECT COUNT(*) FROM virtual_session_participants
             WHERE session_id = :sid AND left_at IS NULL'
        );
        $stmt->execute(['sid' => $sessionId]);
        return (int) $stmt->fetchColumn();
    }

    // -- چت متنی ---------------------------------------------------------------

    /** @return list<array<string, mixed>> */
    public function messages(int $sessionId, int $limit = 50, int $afterId = 0): array
    {
        if ($afterId > 0) {
            $stmt = $this->db->prepare(
                'SELECT m.id, m.user_id, m.body, m.created_at,
                        TRIM(CONCAT(COALESCE(u.first_name, \'\'), \' \', COALESCE(u.last_name, \'\'))) AS author_name,
                        u.avatar_url AS author_avatar, u.role AS author_role
                 FROM virtual_session_messages m
                 JOIN users u ON u.id = m.user_id
                 WHERE m.session_id = :sid AND m.id > :after
                 ORDER BY m.id ASC
                 LIMIT :limit'
            );
            $stmt->bindValue('after', $afterId, PDO::PARAM_INT);
        } else {
            $stmt = $this->db->prepare(
                'SELECT * FROM (
                    SELECT m.id, m.user_id, m.body, m.created_at,
                           TRIM(CONCAT(COALESCE(u.first_name, \'\'), \' \', COALESCE(u.last_name, \'\'))) AS author_name,
                           u.avatar_url AS author_avatar, u.role AS author_role
                    FROM virtual_session_messages m
                    JOIN users u ON u.id = m.user_id
                    WHERE m.session_id = :sid
                    ORDER BY m.id DESC
                    LIMIT :limit
                ) t ORDER BY id ASC'
            );
        }
        $stmt->bindValue('sid', $sessionId, PDO::PARAM_INT);
        $stmt->bindValue('limit', $limit, PDO::PARAM_INT);
        $stmt->execute();
        return $stmt->fetchAll() ?: [];
    }

    public function addMessage(int $sessionId, int $userId, string $body): int
    {
        $stmt = $this->db->prepare(
            'INSERT INTO virtual_session_messages (session_id, user_id, body)
             VALUES (:sid, :uid, :body)'
        );
        $stmt->execute(['sid' => $sessionId, 'uid' => $userId, 'body' => $body]);
        return (int) $this->db->lastInsertId();
    }

    // -- پرسش‌وپاسخ -------------------------------------------------------------

    /** @return list<array<string, mixed>> */
    public function questions(int $sessionId, ?int $viewerId = null): array
    {
        $stmt = $this->db->prepare(
            'SELECT q.id, q.user_id, q.body, q.answer_text, q.is_answered, q.answered_at, q.created_at,
                    TRIM(CONCAT(COALESCE(u.first_name, \'\'), \' \', COALESCE(u.last_name, \'\'))) AS author_name,
                    u.avatar_url AS author_avatar,
                    (SELECT COUNT(*) FROM virtual_session_question_likes l WHERE l.question_id = q.id) AS like_count
             FROM virtual_session_questions q
             JOIN users u ON u.id = q.user_id
             WHERE q.session_id = :sid
             ORDER BY q.is_answered ASC, like_count DESC, q.id ASC'
        );
        $stmt->execute(['sid' => $sessionId]);
        $rows = $stmt->fetchAll() ?: [];
        if ($viewerId !== null && $viewerId > 0 && $rows !== []) {
            $ids = array_map(static fn ($r) => (int) $r['id'], $rows);
            $placeholders = implode(',', array_fill(0, count($ids), '?'));
            $liked = $this->db->prepare(
                "SELECT question_id FROM virtual_session_question_likes
                 WHERE user_id = ? AND question_id IN ($placeholders)"
            );
            $liked->execute(array_merge([$viewerId], $ids));
            $likedIds = [];
            foreach ($liked->fetchAll() ?: [] as $r) {
                $likedIds[(int) $r['question_id']] = true;
            }
            foreach ($rows as &$row) {
                $row['likedByMe'] = isset($likedIds[(int) $row['id']]);
            }
            unset($row);
        } else {
            foreach ($rows as &$row) {
                $row['likedByMe'] = false;
            }
            unset($row);
        }
        return $rows;
    }

    public function addQuestion(int $sessionId, int $userId, string $body): int
    {
        $stmt = $this->db->prepare(
            'INSERT INTO virtual_session_questions (session_id, user_id, body)
             VALUES (:sid, :uid, :body)'
        );
        $stmt->execute(['sid' => $sessionId, 'uid' => $userId, 'body' => $body]);
        return (int) $this->db->lastInsertId();
    }

    /** @return array{liked:bool, likeCount:int} */
    public function toggleQuestionLike(int $questionId, int $userId): array
    {
        $liked = false;
        $stmt = $this->db->prepare(
            'SELECT 1 FROM virtual_session_question_likes WHERE question_id = :q AND user_id = :u LIMIT 1'
        );
        $stmt->execute(['q' => $questionId, 'u' => $userId]);
        if ($stmt->fetchColumn() !== false) {
            $this->db->prepare(
                'DELETE FROM virtual_session_question_likes WHERE question_id = :q AND user_id = :u'
            )->execute(['q' => $questionId, 'u' => $userId]);
            $liked = false;
        } else {
            $this->db->prepare(
                'INSERT IGNORE INTO virtual_session_question_likes (question_id, user_id) VALUES (:q, :u)'
            )->execute(['q' => $questionId, 'u' => $userId]);
            $liked = true;
        }
        $count = $this->db->prepare(
            'SELECT COUNT(*) FROM virtual_session_question_likes WHERE question_id = :q'
        );
        $count->execute(['q' => $questionId]);
        return ['liked' => $liked, 'likeCount' => (int) $count->fetchColumn()];
    }

    public function answerQuestion(int $questionId, string $answerText): void
    {
        $stmt = $this->db->prepare(
            'UPDATE virtual_session_questions
             SET answer_text = :a, is_answered = 1, answered_at = CURRENT_TIMESTAMP
             WHERE id = :id'
        );
        $stmt->execute(['a' => $answerText, 'id' => $questionId]);
    }

    public function findQuestionById(int $questionId): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT * FROM virtual_session_questions WHERE id = :id LIMIT 1'
        );
        $stmt->execute(['id' => $questionId]);
        $row = $stmt->fetch();
        return $row === false ? null : $row;
    }

    // -- یادآوری ---------------------------------------------------------------

    public function toggleReminder(int $sessionId, int $userId): bool
    {
        $stmt = $this->db->prepare(
            'SELECT 1 FROM virtual_session_reminders WHERE session_id = :s AND user_id = :u LIMIT 1'
        );
        $stmt->execute(['s' => $sessionId, 'u' => $userId]);
        if ($stmt->fetchColumn() !== false) {
            $this->db->prepare(
                'DELETE FROM virtual_session_reminders WHERE session_id = :s AND user_id = :u'
            )->execute(['s' => $sessionId, 'u' => $userId]);
            return false;
        }
        $this->db->prepare(
            'INSERT IGNORE INTO virtual_session_reminders (session_id, user_id) VALUES (:s, :u)'
        )->execute(['s' => $sessionId, 'u' => $userId]);
        return true;
    }

    public function hasReminder(int $sessionId, int $userId): bool
    {
        $stmt = $this->db->prepare(
            'SELECT 1 FROM virtual_session_reminders WHERE session_id = :s AND user_id = :u LIMIT 1'
        );
        $stmt->execute(['s' => $sessionId, 'u' => $userId]);
        return $stmt->fetchColumn() !== false;
    }

    /** @return list<int> شناسه کاربران دارای یادآوری برای اطلاع‌رسانی شروع جلسه. */
    public function reminderUserIds(int $sessionId): array
    {
        $stmt = $this->db->prepare(
            'SELECT user_id FROM virtual_session_reminders WHERE session_id = :s LIMIT 2000'
        );
        $stmt->execute(['s' => $sessionId]);
        $ids = [];
        foreach ($stmt->fetchAll() ?: [] as $row) {
            $ids[] = (int) $row['user_id'];
        }
        return $ids;
    }
}
