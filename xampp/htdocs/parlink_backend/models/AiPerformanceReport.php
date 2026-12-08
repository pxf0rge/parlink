<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

final class AiPerformanceReport
{
    public function __construct(private readonly PDO $db)
    {
    }

    /**
     * جمع‌آوری شاخص‌های عملکردی مستند نماینده در یک بازه تاریخی مشخص.
     */
    public function collectKpiMetrics(int $repUserId, string $startDate, string $endDate): array
    {
        // 1. فعالیت‌ها و نطق‌ها
        $stmtAct = $this->db->prepare(
            'SELECT COUNT(*) FROM rep_posts
             WHERE rep_user_id = :rep_user_id AND created_at BETWEEN :start AND :end'
        );
        $stmtAct->execute([
            'rep_user_id' => $repUserId,
            'start' => $startDate . ' 00:00:00',
            'end' => $endDate . ' 23:59:59',
        ]);
        $activityCount = (int) $stmtAct->fetchColumn();

        // 2. پرونده‌ها و نامه‌های مردمی دفتر
        $stmtCases = $this->db->prepare(
            'SELECT 
                COUNT(*) AS total_cases,
                SUM(CASE WHEN status IN ("closed", "done", "answered", "completed") THEN 1 ELSE 0 END) AS resolved_cases
             FROM office_citizen_cases
             WHERE rep_user_id = :rep_user_id AND created_at BETWEEN :start AND :end'
        );
        $stmtCases->execute([
            'rep_user_id' => $repUserId,
            'start' => $startDate . ' 00:00:00',
            'end' => $endDate . ' 23:59:59',
        ]);
        $casesRow = $stmtCases->fetch(PDO::FETCH_ASSOC) ?: ['total_cases' => 0, 'resolved_cases' => 0];
        $totalCases = (int) ($casesRow['total_cases'] ?? 0);
        $resolvedCases = (int) ($casesRow['resolved_cases'] ?? 0);
        $resolutionRate = $totalCases > 0 ? round(($resolvedCases / $totalCases) * 100, 1) : 100.0;

        // 3. جلسات و ملاقات‌های مردمی
        $stmtMeetings = $this->db->prepare(
            'SELECT COUNT(*) FROM meetings
             WHERE rep_user_id = :rep_user_id AND created_at BETWEEN :start AND :end'
        );
        $stmtMeetings->execute([
            'rep_user_id' => $repUserId,
            'start' => $startDate . ' 00:00:00',
            'end' => $endDate . ' 23:59:59',
        ]);
        $meetingsCount = (int) $stmtMeetings->fetchColumn();

        // 4. بازخوردها و رضایت مردمی در دوره
        $stmtFb = $this->db->prepare(
            'SELECT COUNT(*) AS feedback_count, AVG(rating) AS avg_rating
             FROM representative_feedbacks
             WHERE representative_id = :rep_user_id AND created_at BETWEEN :start AND :end'
        );
        $stmtFb->execute([
            'rep_user_id' => $repUserId,
            'start' => $startDate . ' 00:00:00',
            'end' => $endDate . ' 23:59:59',
        ]);
        $fbRow = $stmtFb->fetch(PDO::FETCH_ASSOC) ?: ['feedback_count' => 0, 'avg_rating' => 0.0];
        $periodFeedbackCount = (int) ($fbRow['feedback_count'] ?? 0);
        $periodAvgRating = round((float) ($fbRow['avg_rating'] ?? 0.0), 2);

        // 5. کارنامه کلی گیمیفیکیشن فعلی
        $stmtScore = $this->db->prepare(
            'SELECT total_score, rank_national, feedback_avg_rating AS avg_rating, feedback_count
             FROM representative_scores
             WHERE representative_id = :rep_user_id LIMIT 1'
        );
        $stmtScore->execute(['rep_user_id' => $repUserId]);
        $scoreRow = $stmtScore->fetch(PDO::FETCH_ASSOC) ?: [];

        return [
            'period' => [
                'start_date' => $startDate,
                'end_date' => $endDate,
            ],
            'activities' => [
                'count' => $activityCount,
            ],
            'citizen_cases' => [
                'total' => $totalCases,
                'resolved' => $resolvedCases,
                'resolution_rate' => $resolutionRate,
            ],
            'meetings' => [
                'count' => $meetingsCount,
            ],
            'period_feedback' => [
                'count' => $periodFeedbackCount,
                'avg_rating' => $periodAvgRating,
            ],
            'overall_standing' => [
                'total_score' => (float) ($scoreRow['total_score'] ?? 0.0),
                'rank_national' => (int) ($scoreRow['rank_national'] ?? 0),
                'all_time_rating' => (float) ($scoreRow['avg_rating'] ?? 0.0),
                'all_time_feedback_count' => (int) ($scoreRow['feedback_count'] ?? 0),
            ],
        ];
    }

    /**
     * ذخیره گزارش ارزیابی تولیدشده توسط هوش مصنوعی.
     */
    public function saveReport(
        int $repUserId,
        string $periodType,
        string $startDate,
        string $endDate,
        array $kpiMetrics,
        string $aiSummary,
        array $strengths = [],
        array $improvementAreas = [],
        array $actionableRecommendations = []
    ): int {
        $stmt = $this->db->prepare(
            'INSERT INTO rep_ai_performance_reports
             (rep_user_id, period_type, start_date, end_date, kpi_metrics, ai_summary, strengths, improvement_areas, actionable_recommendations, created_at)
             VALUES
             (:rep_user_id, :period_type, :start_date, :end_date, :kpi_metrics, :ai_summary, :strengths, :improvement_areas, :actionable_recommendations, NOW())'
        );

        $stmt->execute([
            'rep_user_id' => $repUserId,
            'period_type' => $periodType,
            'start_date' => $startDate,
            'end_date' => $endDate,
            'kpi_metrics' => json_encode($kpiMetrics, JSON_UNESCAPED_UNICODE),
            'ai_summary' => $aiSummary,
            'strengths' => json_encode($strengths, JSON_UNESCAPED_UNICODE),
            'improvement_areas' => json_encode($improvementAreas, JSON_UNESCAPED_UNICODE),
            'actionable_recommendations' => json_encode($actionableRecommendations, JSON_UNESCAPED_UNICODE),
        ]);

        return (int) $this->db->lastInsertId();
    }

    /**
     * دریافت لیست گزارش‌های ادواری هوش مصنوعی نماینده.
     */
    public function listReports(int $repUserId, int $limit = 20): array
    {
        $stmt = $this->db->prepare(
            'SELECT id, rep_user_id, period_type, start_date, end_date, kpi_metrics, ai_summary, strengths, improvement_areas, actionable_recommendations, created_at
             FROM rep_ai_performance_reports
             WHERE rep_user_id = :rep_user_id
             ORDER BY created_at DESC
             LIMIT :limit'
        );
        $stmt->bindValue('rep_user_id', $repUserId, PDO::PARAM_INT);
        $stmt->bindValue('limit', $limit, PDO::PARAM_INT);
        $stmt->execute();
        $rows = $stmt->fetchAll(PDO::FETCH_ASSOC);

        return array_map(function ($row) {
            $row['kpi_metrics'] = $row['kpi_metrics'] ? json_decode($row['kpi_metrics'], true) : [];
            $row['strengths'] = $row['strengths'] ? json_decode($row['strengths'], true) : [];
            $row['improvement_areas'] = $row['improvement_areas'] ? json_decode($row['improvement_areas'], true) : [];
            $row['actionable_recommendations'] = $row['actionable_recommendations'] ? json_decode($row['actionable_recommendations'], true) : [];
            return $row;
        }, $rows);
    }

    /**
     * دریافت یک گزارش بر اساس شناسه.
     */
    public function findById(int $reportId): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT * FROM rep_ai_performance_reports WHERE id = :id LIMIT 1'
        );
        $stmt->execute(['id' => $reportId]);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!$row) {
            return null;
        }

        $row['kpi_metrics'] = $row['kpi_metrics'] ? json_decode($row['kpi_metrics'], true) : [];
        $row['strengths'] = $row['strengths'] ? json_decode($row['strengths'], true) : [];
        $row['improvement_areas'] = $row['improvement_areas'] ? json_decode($row['improvement_areas'], true) : [];
        $row['actionable_recommendations'] = $row['actionable_recommendations'] ? json_decode($row['actionable_recommendations'], true) : [];
        return $row;
    }
}
