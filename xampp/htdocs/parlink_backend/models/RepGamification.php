<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;
use RuntimeException;

final class RepGamification
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function submitFeedback(
        int $userId,
        int $repId,
        int $rating,
        ?array $tags = null,
        ?string $comment = null,
        string $interactionType = 'chat',
        ?string $interactionId = null
    ): int {
        if ($rating < 1 || $rating > 5) {
            throw new RuntimeException('INVALID_RATING');
        }

        $stmt = $this->db->prepare(
            'INSERT INTO representative_feedbacks
             (representative_id, user_id, interaction_type, interaction_id, rating, tags_json, comment)
             VALUES (:rep_id, :user_id, :itype, :iid, :rating, :tags, :comment)'
        );
        $stmt->execute([
            'rep_id' => $repId,
            'user_id' => $userId,
            'itype' => $interactionType,
            'iid' => $interactionId,
            'rating' => $rating,
            'tags' => !empty($tags) ? json_encode($tags, JSON_UNESCAPED_UNICODE) : null,
            'comment' => $comment,
        ]);

        $feedbackId = (int) $this->db->lastInsertId();

        // Refresh scores & badge checks for this representative
        $this->refreshSingleRepresentativeScore($repId);

        return $feedbackId;
    }

    public function refreshSingleRepresentativeScore(int $repId): void
    {
        // 1. Calculate feedback metrics
        $fbStmt = $this->db->prepare(
            'SELECT COUNT(*) as cnt, AVG(rating) as avg_rating
             FROM representative_feedbacks
             WHERE representative_id = :rep_id'
        );
        $fbStmt->execute(['rep_id' => $repId]);
        $fb = $fbStmt->fetch(PDO::FETCH_ASSOC);

        $fbCount = (int) ($fb['cnt'] ?? 0);
        $avgRating = (float) ($fb['avg_rating'] ?? 0.0);
        $feedbackScore = min(100.0, max(0.0, ($avgRating / 5.0) * 100.0));

        // 2. Activity score (based on rep_posts / public updates)
        $postStmt = $this->db->prepare(
            'SELECT COUNT(*) FROM rep_posts WHERE rep_user_id = :rep_id'
        );
        $postStmt->execute(['rep_id' => $repId]);
        $postCount = (int) $postStmt->fetchColumn();
        $activityScore = min(100.0, (float) ($postCount * 10.0)); // 10 posts = 100 score

        // 3. Response score (based on office citizen cases resolved)
        $caseStmt = $this->db->prepare(
            'SELECT COUNT(*) as total_cases,
                    SUM(CASE WHEN status IN (\'answered\', \'resolved\', \'done\') THEN 1 ELSE 0 END) as done_cases
             FROM office_citizen_cases
             WHERE rep_user_id = :rep_id'
        );
        $caseStmt->execute(['rep_id' => $repId]);
        $cases = $caseStmt->fetch(PDO::FETCH_ASSOC);
        $totalCases = (int) ($cases['total_cases'] ?? 0);
        $doneCases = (int) ($cases['done_cases'] ?? 0);
        $responseScore = $totalCases > 0 ? min(100.0, ($doneCases / $totalCases) * 100.0) : 85.0; // default baseline

        // 4. Presence score (meetings / sessions held)
        $meetStmt = $this->db->prepare(
            'SELECT COUNT(*) FROM meetings WHERE rep_user_id = :rep_id'
        );
        $meetStmt->execute(['rep_id' => $repId]);
        $meetingCount = (int) $meetStmt->fetchColumn();
        $presenceScore = min(100.0, (float) ($meetingCount * 25.0)); // 4 meetings = 100 score

        // 5. Total composite score:
        // Total = (Feedback * 0.40) + (Response * 0.25) + (Activity * 0.20) + (Presence * 0.15)
        $totalScore = round(
            ($feedbackScore * 0.40) +
            ($responseScore * 0.25) +
            ($activityScore * 0.20) +
            ($presenceScore * 0.15),
            2
        );

        $upsertStmt = $this->db->prepare(
            'INSERT INTO representative_scores
             (representative_id, feedback_score, feedback_count, feedback_avg_rating,
              response_score, activity_score, presence_score, total_score, calculated_at)
             VALUES (:rep_id, :fs, :fc, :far, :rs, :as, :ps, :ts, NOW())
             ON DUPLICATE KEY UPDATE
              feedback_score = VALUES(feedback_score),
              feedback_count = VALUES(feedback_count),
              feedback_avg_rating = VALUES(feedback_avg_rating),
              response_score = VALUES(response_score),
              activity_score = VALUES(activity_score),
              presence_score = VALUES(presence_score),
              total_score = VALUES(total_score),
              calculated_at = NOW()'
        );
        $upsertStmt->execute([
            'rep_id' => $repId,
            'fs' => $feedbackScore,
            'fc' => $fbCount,
            'far' => round($avgRating, 2),
            'rs' => $responseScore,
            'as' => $activityScore,
            'ps' => $presenceScore,
            'ts' => $totalScore,
        ]);

        // Evaluate automated badges
        $this->evaluateBadgesForRep($repId, $fbCount, $avgRating, $responseScore, $postCount, $meetingCount);
    }

    public function evaluateBadgesForRep(
        int $repId,
        int $fbCount,
        float $avgRating,
        float $responseScore,
        int $postCount,
        int $meetingCount
    ): void {
        $awardBadge = function (string $badgeKey, string $reason) use ($repId): void {
            $stmt = $this->db->prepare(
                'INSERT IGNORE INTO representative_badges (representative_id, badge_key, awarded_at, reason)
                 VALUES (:rep_id, :bkey, NOW(), :reason)'
            );
            $stmt->execute(['rep_id' => $repId, 'bkey' => $badgeKey, 'reason' => $reason]);
        };

        // 1. Responsive badge (پاسخگو): responseScore >= 80%
        if ($responseScore >= 80.0) {
            $awardBadge('responsive', 'پاسخگویی به بیش از ۸۰٪ مطالبات مردمی');
        }

        // 2. People's Choice (محبوب شهروندان): avg rating >= 4.5 and at least 5 reviews
        if ($fbCount >= 5 && $avgRating >= 4.5) {
            $awardBadge('peoples_choice', 'رضایت بیش از ۴.۵ از ۵ در نظرسنجی‌های مردمی');
        }

        // 3. Transparency Champion (صدای شفاف): at least 5 posts/reports
        if ($postCount >= 5) {
            $awardBadge('transparency_champion', 'شفافیت و ثبت منظم گزارش‌ها و فعالیت‌ها');
        }

        // 4. Community Leader (مردمی‌ترین): at least 2 meetings
        if ($meetingCount >= 2) {
            $awardBadge('community_leader', 'برگزاری مستمر جلسات ملاقات و گفتگو با شهروندان');
        }

        // 5. Policy Expert (پژوهش‌محور): active by default for all legislative reps
        $awardBadge('policy_expert', 'تعامل با گزارش‌های مرکز پژوهش‌ها و سامانه قوانین');
    }

    public function recalculateAllRanks(): void
    {
        // 1. Refresh all representative scores
        $reps = $this->db->query('SELECT id FROM representatives')->fetchAll(PDO::FETCH_COLUMN);
        foreach ($reps as $repId) {
            $this->refreshSingleRepresentativeScore((int) $repId);
        }

        // 2. Update national rank
        $this->db->exec(
            'UPDATE representative_scores s
             JOIN (
                 SELECT representative_id,
                        ROW_NUMBER() OVER (ORDER BY total_score DESC, feedback_avg_rating DESC, feedback_count DESC) as rnk
                 FROM representative_scores
             ) ranked ON s.representative_id = ranked.representative_id
             SET s.rank_national = ranked.rnk'
        );

        // 3. Update province rank
        $this->db->exec(
            'UPDATE representative_scores s
             JOIN representatives r ON s.representative_id = r.id
             JOIN (
                 SELECT s2.representative_id,
                        ROW_NUMBER() OVER (PARTITION BY r2.province_id ORDER BY s2.total_score DESC, s2.feedback_avg_rating DESC) as prnk
                 FROM representative_scores s2
                 JOIN representatives r2 ON s2.representative_id = r2.id
             ) pranked ON s.representative_id = pranked.representative_id
             SET s.rank_province = pranked.prnk'
        );
    }

    public function getScoreboard(int $page = 1, int $perPage = 20, ?int $provinceId = null): array
    {
        $where = ['1=1'];
        $params = [];

        if ($provinceId !== null && $provinceId > 0) {
            $where[] = 'r.province_id = :prov_id';
            $params['prov_id'] = $provinceId;
        }

        $whereSql = implode(' AND ', $where);

        $countStmt = $this->db->prepare(
            "SELECT COUNT(*) FROM representative_scores s
             JOIN representatives r ON s.representative_id = r.id
             WHERE $whereSql"
        );
        $countStmt->execute($params);
        $total = (int) $countStmt->fetchColumn();

        $offset = max(0, ($page - 1) * $perPage);
        $sql = "SELECT r.id, r.full_name, r.province_name, r.electoral_district, r.photo_url,
                       s.total_score, s.feedback_score, s.feedback_count, s.feedback_avg_rating,
                       s.response_score, s.activity_score, s.presence_score,
                       s.rank_national, s.rank_province
                FROM representative_scores s
                JOIN representatives r ON s.representative_id = r.id
                WHERE $whereSql
                ORDER BY s.total_score DESC, s.feedback_avg_rating DESC, s.feedback_count DESC
                LIMIT :limit OFFSET :offset";

        $stmt = $this->db->prepare($sql);
        foreach ($params as $k => $v) {
            $stmt->bindValue($k, $v);
        }
        $stmt->bindValue('limit', $perPage, PDO::PARAM_INT);
        $stmt->bindValue('offset', $offset, PDO::PARAM_INT);
        $stmt->execute();
        $items = $stmt->fetchAll(PDO::FETCH_ASSOC);

        // Fetch badges for each representative in the page
        $repIds = array_column($items, 'id');
        $badgesMap = [];
        if (!empty($repIds)) {
            $inClause = implode(',', array_map('intval', $repIds));
            $bStmt = $this->db->query(
                "SELECT rb.representative_id, d.badge_key, d.title, d.icon, d.color_hex
                 FROM representative_badges rb
                 JOIN rep_badge_definitions d ON rb.badge_key = d.badge_key
                 WHERE rb.representative_id IN ($inClause)"
            );
            while ($bRow = $bStmt->fetch(PDO::FETCH_ASSOC)) {
                $badgesMap[(int) $bRow['representative_id']][] = [
                    'key' => $bRow['badge_key'],
                    'title' => $bRow['title'],
                    'icon' => $bRow['icon'],
                    'color' => $bRow['color_hex'],
                ];
            }
        }

        foreach ($items as &$it) {
            $it['badges'] = $badgesMap[(int) $it['id']] ?? [];
        }

        return [
            'items' => $items,
            'total' => $total,
            'page' => $page,
            'perPage' => $perPage,
            'totalPages' => (int) ceil($total / max(1, $perPage)),
        ];
    }

    public function getRepGamificationProfile(int $repId): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT r.id, r.full_name, r.province_name, r.electoral_district, r.photo_url,
                    COALESCE(s.total_score, 0) as total_score,
                    COALESCE(s.feedback_score, 0) as feedback_score,
                    COALESCE(s.feedback_count, 0) as feedback_count,
                    COALESCE(s.feedback_avg_rating, 0) as feedback_avg_rating,
                    COALESCE(s.response_score, 0) as response_score,
                    COALESCE(s.activity_score, 0) as activity_score,
                    COALESCE(s.presence_score, 0) as presence_score,
                    COALESCE(s.rank_national, 0) as rank_national,
                    COALESCE(s.rank_province, 0) as rank_province
             FROM representatives r
             LEFT JOIN representative_scores s ON r.id = s.representative_id
             WHERE r.id = :id'
        );
        $stmt->execute(['id' => $repId]);
        $rep = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!$rep) return null;

        // Badges
        $bStmt = $this->db->prepare(
            'SELECT d.badge_key, d.title, d.description, d.icon, d.color_hex, rb.awarded_at, rb.reason
             FROM representative_badges rb
             JOIN rep_badge_definitions d ON rb.badge_key = d.badge_key
             WHERE rb.representative_id = :id
             ORDER BY rb.awarded_at DESC'
        );
        $bStmt->execute(['id' => $repId]);
        $rep['badges'] = $bStmt->fetchAll(PDO::FETCH_ASSOC);

        // Recent feedbacks
        $fStmt = $this->db->prepare(
            'SELECT rating, tags_json, comment, created_at
             FROM representative_feedbacks
             WHERE representative_id = :id
             ORDER BY created_at DESC LIMIT 10'
        );
        $fStmt->execute(['id' => $repId]);
        $feedbacks = $fStmt->fetchAll(PDO::FETCH_ASSOC);
        foreach ($feedbacks as &$f) {
            $f['tags'] = !empty($f['tags_json']) ? json_decode($f['tags_json'], true) : [];
        }
        $rep['recentFeedbacks'] = $feedbacks;

        return $rep;
    }
}
