<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

final class LawGame
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function ensureUserStats(int $userId): void
    {
        $stmt = $this->db->prepare(
            'INSERT IGNORE INTO user_game_stats (user_id) VALUES (:user_id)'
        );
        $stmt->execute(['user_id' => $userId]);
    }

    public function getUserStats(int $userId): array
    {
        $this->ensureUserStats($userId);
        $stmt = $this->db->prepare('SELECT * FROM user_game_stats WHERE user_id = :user_id LIMIT 1');
        $stmt->execute(['user_id' => $userId]);
        return $stmt->fetch() ?: [];
    }

    public function addXp(int $userId, int $xp): void
    {
        $this->ensureUserStats($userId);
        $stmt = $this->db->prepare(
            'UPDATE user_game_stats SET total_xp = total_xp + :xp WHERE user_id = :user_id'
        );
        $stmt->execute(['xp' => $xp, 'user_id' => $userId]);
    }

    public function touchStreak(int $userId): void
    {
        $stats = $this->getUserStats($userId);
        $today = date('Y-m-d');
        $last = $stats['last_play_date'] ?? null;
        $current = (int) ($stats['current_streak'] ?? 0);
        $longest = (int) ($stats['longest_streak'] ?? 0);

        if ($last === $today) {
            return;
        }

        $yesterday = date('Y-m-d', strtotime('-1 day'));
        if ($last === $yesterday) {
            $current++;
        } else {
            $current = 1;
        }
        $longest = max($longest, $current);

        $stmt = $this->db->prepare(
            'UPDATE user_game_stats
             SET current_streak = :current, longest_streak = :longest, last_play_date = :today
             WHERE user_id = :user_id'
        );
        $stmt->execute([
            'current' => $current,
            'longest' => $longest,
            'today' => $today,
            'user_id' => $userId,
        ]);
    }

    /** @return list<array<string,mixed>> */
    public function listCategories(): array
    {
        $stmt = $this->db->query(
            'SELECT * FROM law_game_categories WHERE is_active = 1 ORDER BY sort_order ASC, id ASC'
        );
        return $stmt->fetchAll() ?: [];
    }

    public function findCategory(int $id): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT * FROM law_game_categories WHERE id = :id AND is_active = 1 LIMIT 1'
        );
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch();
        return $row ?: null;
    }

    /** @return list<array<string,mixed>> */
    public function levelsForCategory(int $categoryId): array
    {
        $stmt = $this->db->prepare(
            'SELECT * FROM law_game_levels
             WHERE category_id = :category_id AND is_active = 1
             ORDER BY sort_order ASC, id ASC'
        );
        $stmt->execute(['category_id' => $categoryId]);
        return $stmt->fetchAll() ?: [];
    }

    public function findLevel(int $id): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT l.*, c.title AS category_title, c.slug AS category_slug
             FROM law_game_levels l
             JOIN law_game_categories c ON c.id = l.category_id
             WHERE l.id = :id AND l.is_active = 1 LIMIT 1'
        );
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch();
        return $row ?: null;
    }

    /** @return list<array<string,mixed>> */
    public function questionsForLevel(int $levelId): array
    {
        $hasActive = $this->columnExists('law_game_questions', 'is_active');
        $sql = 'SELECT * FROM law_game_questions WHERE level_id = :level_id';
        if ($hasActive) {
            $sql .= ' AND is_active = 1';
        }
        $sql .= ' ORDER BY sort_order ASC, id ASC';
        $stmt = $this->db->prepare($sql);
        $stmt->execute(['level_id' => $levelId]);
        return $stmt->fetchAll() ?: [];
    }

    public function findQuestion(int $questionId): ?array
    {
        $stmt = $this->db->prepare('SELECT * FROM law_game_questions WHERE id = :id LIMIT 1');
        $stmt->execute(['id' => $questionId]);
        $row = $stmt->fetch();
        return $row ?: null;
    }

    public function answerKeyForQuestion(int $questionId): ?array
    {
        if (!$this->tableExists('law_game_answer_keys')) {
            return $this->legacyAnswerKey($questionId);
        }
        $stmt = $this->db->prepare(
            'SELECT correct_payload_json FROM law_game_answer_keys WHERE question_id = :id LIMIT 1'
        );
        $stmt->execute(['id' => $questionId]);
        $raw = $stmt->fetchColumn();
        if (!is_string($raw) || $raw === '') {
            return $this->legacyAnswerKey($questionId);
        }
        $decoded = json_decode($raw, true);
        return is_array($decoded) ? $decoded : $this->legacyAnswerKey($questionId);
    }

    /** @return array<int,array<string,mixed>> */
    public function answerKeysForLevel(int $levelId): array
    {
        $map = [];
        foreach ($this->questionsForLevel($levelId) as $question) {
            $qid = (int) $question['id'];
            $key = $this->answerKeyForQuestion($qid);
            if ($key !== null) {
                $map[$qid] = $key;
            }
        }
        return $map;
    }

    private function legacyAnswerKey(int $questionId): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT id FROM law_game_question_options
             WHERE question_id = :qid AND is_correct = 1
             ORDER BY sort_order ASC, id ASC LIMIT 1'
        );
        $stmt->execute(['qid' => $questionId]);
        $optionId = (int) ($stmt->fetchColumn() ?: 0);
        return $optionId > 0 ? ['optionId' => $optionId] : null;
    }

    /** @return list<array<string,mixed>> */
    public function listBadges(): array
    {
        if (!$this->tableExists('law_game_badges')) {
            return [];
        }
        $stmt = $this->db->query(
            'SELECT * FROM law_game_badges WHERE is_active = 1 ORDER BY id ASC'
        );
        return $stmt->fetchAll() ?: [];
    }

    /** @return list<array<string,mixed>> */
    public function badgesForUser(int $userId): array
    {
        if (!$this->tableExists('user_law_game_badges')) {
            return [];
        }
        $stmt = $this->db->prepare(
            'SELECT b.*, ub.earned_at
             FROM user_law_game_badges ub
             JOIN law_game_badges b ON b.id = ub.badge_id
             WHERE ub.user_id = :user_id
             ORDER BY ub.earned_at DESC'
        );
        $stmt->execute(['user_id' => $userId]);
        return $stmt->fetchAll() ?: [];
    }

    public function awardBadge(int $userId, int $badgeId): bool
    {
        if (!$this->tableExists('user_law_game_badges')) {
            return false;
        }
        $stmt = $this->db->prepare(
            'INSERT IGNORE INTO user_law_game_badges (user_id, badge_id, earned_at)
             VALUES (:user_id, :badge_id, :earned_at)'
        );
        $stmt->execute([
            'user_id' => $userId,
            'badge_id' => $badgeId,
            'earned_at' => date('Y-m-d H:i:s'),
        ]);
        return $stmt->rowCount() > 0;
    }

    public function createAttempt(int $userId, int $levelId): int
    {
        if (!$this->tableExists('law_game_attempts')) {
            return 0;
        }
        $stmt = $this->db->prepare(
            'INSERT INTO law_game_attempts (user_id, level_id, started_at, status)
             VALUES (:user_id, :level_id, :started_at, :status)'
        );
        $stmt->execute([
            'user_id' => $userId,
            'level_id' => $levelId,
            'started_at' => date('Y-m-d H:i:s'),
            'status' => 'started',
        ]);
        return (int) $this->db->lastInsertId();
    }

    public function finishAttempt(
        int $attemptId,
        string $status,
        int $correct,
        int $wrong,
        int $comboMax,
        int $xpEarned,
        ?int $durationMs = null,
        ?array $meta = null,
    ): void {
        if ($attemptId <= 0 || !$this->tableExists('law_game_attempts')) {
            return;
        }
        $stmt = $this->db->prepare(
            'UPDATE law_game_attempts SET
                finished_at = :finished_at,
                status = :status,
                correct_count = :correct_count,
                wrong_count = :wrong_count,
                combo_max = :combo_max,
                xp_earned = :xp_earned,
                duration_ms = :duration_ms,
                meta_json = :meta_json
             WHERE id = :id'
        );
        $stmt->execute([
            'finished_at' => date('Y-m-d H:i:s'),
            'status' => $status,
            'correct_count' => $correct,
            'wrong_count' => $wrong,
            'combo_max' => $comboMax,
            'xp_earned' => $xpEarned,
            'duration_ms' => $durationMs,
            'meta_json' => $meta === null ? null : json_encode($meta, JSON_UNESCAPED_UNICODE),
            'id' => $attemptId,
        ]);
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
        return $cache[$table] = ((int) $stmt->fetchColumn() > 0);
    }

    private function columnExists(string $table, string $column): bool
    {
        static $cache = [];
        $key = $table . '.' . $column;
        if (array_key_exists($key, $cache)) {
            return $cache[$key];
        }
        $stmt = $this->db->prepare(
            'SELECT COUNT(*) FROM information_schema.COLUMNS
             WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = :t AND COLUMN_NAME = :c'
        );
        $stmt->execute(['t' => $table, 'c' => $column]);
        return $cache[$key] = ((int) $stmt->fetchColumn() > 0);
    }

    /** @return list<array<string,mixed>> */
    public function optionsForQuestion(int $questionId): array
    {
        $stmt = $this->db->prepare(
            'SELECT id, label, sort_order FROM law_game_question_options
             WHERE question_id = :question_id
             ORDER BY sort_order ASC, id ASC'
        );
        $stmt->execute(['question_id' => $questionId]);
        return $stmt->fetchAll() ?: [];
    }

    /** @return list<array<string,mixed>> */
    public function correctOptionsForLevel(int $levelId): array
    {
        $stmt = $this->db->prepare(
            'SELECT q.id AS question_id, o.id AS option_id, o.is_correct, q.explanation
             FROM law_game_questions q
             JOIN law_game_question_options o ON o.question_id = q.id
             WHERE q.level_id = :level_id'
        );
        $stmt->execute(['level_id' => $levelId]);
        return $stmt->fetchAll() ?: [];
    }

    public function getProgress(int $userId, int $levelId): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT * FROM user_law_game_progress WHERE user_id = :user_id AND level_id = :level_id LIMIT 1'
        );
        $stmt->execute(['user_id' => $userId, 'level_id' => $levelId]);
        $row = $stmt->fetch();
        return $row ?: null;
    }

    /** @return array<int,array<string,mixed>> */
    public function progressMapForUser(int $userId): array
    {
        $stmt = $this->db->prepare(
            'SELECT * FROM user_law_game_progress WHERE user_id = :user_id'
        );
        $stmt->execute(['user_id' => $userId]);
        $map = [];
        foreach ($stmt->fetchAll() ?: [] as $row) {
            $map[(int) $row['level_id']] = $row;
        }
        return $map;
    }

    public function upsertProgress(int $userId, int $levelId, array $data): void
    {
        $existing = $this->getProgress($userId, $levelId);
        if ($existing === null) {
            $stmt = $this->db->prepare(
                'INSERT INTO user_law_game_progress
                (user_id, level_id, status, first_answers, review_answers, xp_earned, completed_at)
                VALUES
                (:user_id, :level_id, :status, :first_answers, :review_answers, :xp_earned, :completed_at)'
            );
            $stmt->execute([
                'user_id' => $userId,
                'level_id' => $levelId,
                'status' => $data['status'],
                'first_answers' => $data['first_answers'] ?? null,
                'review_answers' => $data['review_answers'] ?? null,
                'xp_earned' => $data['xp_earned'] ?? 0,
                'completed_at' => $data['completed_at'] ?? null,
            ]);
            return;
        }

        $stmt = $this->db->prepare(
            'UPDATE user_law_game_progress SET
                status = :status,
                first_answers = COALESCE(:first_answers, first_answers),
                review_answers = COALESCE(:review_answers, review_answers),
                xp_earned = :xp_earned,
                completed_at = COALESCE(:completed_at, completed_at)
             WHERE user_id = :user_id AND level_id = :level_id'
        );
        $stmt->execute([
            'status' => $data['status'],
            'first_answers' => $data['first_answers'] ?? null,
            'review_answers' => $data['review_answers'] ?? null,
            'xp_earned' => $data['xp_earned'] ?? (int) ($existing['xp_earned'] ?? 0),
            'completed_at' => $data['completed_at'] ?? null,
            'user_id' => $userId,
            'level_id' => $levelId,
        ]);
    }

    public function getDailyLaw(?string $date = null): ?array
    {
        $date ??= date('Y-m-d');
        $stmt = $this->db->prepare(
            'SELECT * FROM law_game_daily_laws WHERE calendar_date = :date LIMIT 1'
        );
        $stmt->execute(['date' => $date]);
        $row = $stmt->fetch();
        return $row ?: null;
    }

    public function countCompletedLevels(int $userId): int
    {
        $stmt = $this->db->prepare(
            "SELECT COUNT(*) FROM user_law_game_progress WHERE user_id = :user_id AND status = 'completed'"
        );
        $stmt->execute(['user_id' => $userId]);
        return (int) $stmt->fetchColumn();
    }
}
