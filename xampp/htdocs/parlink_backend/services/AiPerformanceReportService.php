<?php

declare(strict_types=1);

namespace Parlink\Services;

use Parlink\Models\AiPerformanceReport;
use Throwable;

final class AiPerformanceReportService
{
    public function __construct(
        private readonly array $config,
        private readonly AiPerformanceReport $model,
        private readonly GapGptClient $gptClient,
    ) {
    }

    /**
     * تولید یا بازتولید گزارش جامع ارزیابی عملکرد دوره‌ای با دستیار هوش مصنوعی.
     */
    public function generateReport(
        int $repUserId,
        string $periodType = 'last_30_days',
        ?string $customStart = null,
        ?string $customEnd = null
    ): array {
        $today = date('Y-m-d');
        switch ($periodType) {
            case 'last_90_days':
                $startDate = date('Y-m-d', strtotime('-90 days'));
                $endDate = $today;
                break;
            case 'current_month':
                $startDate = date('Y-m-01');
                $endDate = $today;
                break;
            case 'custom':
                $startDate = $customStart ?: date('Y-m-d', strtotime('-30 days'));
                $endDate = $customEnd ?: $today;
                break;
            case 'last_30_days':
            default:
                $periodType = 'last_30_days';
                $startDate = date('Y-m-d', strtotime('-30 days'));
                $endDate = $today;
                break;
        }

        // ۱. گردآوری داده‌ها و شاخص‌های آماری
        $kpi = $this->model->collectKpiMetrics($repUserId, $startDate, $endDate);

        // ۲. تلاش برای تحلیل از طریق GapGPT / LLM
        $aiAnalysis = $this->requestAiAnalysis($kpi);

        // ۳. ذخیره در دیتابیس
        $reportId = $this->model->saveReport(
            $repUserId,
            $periodType,
            $startDate,
            $endDate,
            $kpi,
            $aiAnalysis['summary'],
            $aiAnalysis['strengths'],
            $aiAnalysis['improvement_areas'],
            $aiAnalysis['recommendations']
        );

        $savedReport = $this->model->findById($reportId);
        return $savedReport ?: [
            'id' => $reportId,
            'rep_user_id' => $repUserId,
            'period_type' => $periodType,
            'start_date' => $startDate,
            'end_date' => $endDate,
            'kpi_metrics' => $kpi,
            'ai_summary' => $aiAnalysis['summary'],
            'strengths' => $aiAnalysis['strengths'],
            'improvement_areas' => $aiAnalysis['improvement_areas'],
            'actionable_recommendations' => $aiAnalysis['recommendations'],
            'created_at' => date('Y-m-d H:i:s'),
        ];
    }

    public function listReports(int $repUserId, int $limit = 20): array
    {
        return $this->model->listReports($repUserId, $limit);
    }

    public function getReport(int $reportId): ?array
    {
        return $this->model->findById($reportId);
    }

    /**
     * ارسال پرامپت تحلیل راهبردی به هوش مصنوعی با قابلیت فال‌بک دقیق مبتنی بر داده.
     */
    private function requestAiAnalysis(array $kpi): array
    {
        $prompt = $this->buildPrompt($kpi);
        $system = 'شما یک دستیار راهبردی ارشد برای تحلیل عملکرد نمایندگان مجلس در سامانه پارلینک هستید. باید خروجی را با دقت به صورت JSON معتبر حاوی ۴ کلید "summary", "strengths", "improvement_areas", "recommendations" ارائه دهید.';

        try {
            $raw = $this->gptClient->chatComplete([
                ['role' => 'system', 'content' => $system],
                ['role' => 'user', 'content' => $prompt],
            ], [
                'temperature' => 0.4,
                'max_tokens' => 1200,
            ]);

            if ($raw !== null && trim($raw) !== '') {
                $cleaned = trim($raw);
                if (preg_match('/\{[\s\S]*\}/u', $cleaned, $m)) {
                    $decoded = json_decode($m[0], true);
                    if (is_array($decoded) && isset($decoded['summary'])) {
                        return [
                            'summary' => (string) $decoded['summary'],
                            'strengths' => is_array($decoded['strengths'] ?? null) ? $decoded['strengths'] : [],
                            'improvement_areas' => is_array($decoded['improvement_areas'] ?? null) ? $decoded['improvement_areas'] : [],
                            'recommendations' => is_array($decoded['recommendations'] ?? null) ? $decoded['recommendations'] : [],
                        ];
                    }
                }
            }
        } catch (Throwable) {
            // نادیده‌گیری خطای شبکه یا سهمیه و استفاده از الگوریتم هوشمند پایه
        }

        return $this->generateHeuristicAnalysis($kpi);
    }

    private function buildPrompt(array $kpi): string
    {
        $act = $kpi['activities']['count'] ?? 0;
        $totalCases = $kpi['citizen_cases']['total'] ?? 0;
        $resCases = $kpi['citizen_cases']['resolved'] ?? 0;
        $resRate = $kpi['citizen_cases']['resolution_rate'] ?? 0;
        $meetings = $kpi['meetings']['count'] ?? 0;
        $fbCount = $kpi['period_feedback']['count'] ?? 0;
        $fbAvg = $kpi['period_feedback']['avg_rating'] ?? 0;
        $totalScore = $kpi['overall_standing']['total_score'] ?? 0;

        return <<<TEXT
شاخص‌های عملکردی نماینده در دوره از تاریخ {$kpi['period']['start_date']} تا {$kpi['period']['end_date']}:
- تعداد نطق‌ها و فعالیت‌های ثبت‌شده: {$act} مورد
- کل پرونده‌ها و نامه‌های مردمی: {$totalCases} مورد (حل و پاسخ‌داده‌شده: {$resCases} مورد - نرخ پاسخگویی: {$resRate}٪)
- تعداد جلسات و دیدارهای عمومی با مردم: {$meetings} جلسه
- میانگین امتیاز رضایت مردمی در این دوره: {$fbAvg} از ۵ (تعداد آرا: {$fbCount})
- امتیاز کل تابلوی رتبه‌بندی: {$totalScore} از ۱۰۰

لطفاً یک خروجی JSON با فرمت زیر تولید کن:
{
  "summary": "خلاصه ارزیابی راهبردی عملکرد این دوره در ۳ الی ۴ جمله روان و رسمی",
  "strengths": ["نقطه قوت ۱ با استناد به آمار", "نقطه قوت ۲"],
  "improvement_areas": ["حوزه قابل بهبود ۱", "حوزه قابل بهبود ۲"],
  "recommendations": ["پیشنهاد عملیاتی و محور نطق ۱", "پیشنهاد عملیاتی ۲"]
}
TEXT;
    }

    /**
     * تحلیل هوشمند داده‌محور بر اساس پارامترهای واقعی عملکردی در زمان قطعی API خارجی.
     */
    private function generateHeuristicAnalysis(array $kpi): array
    {
        $act = $kpi['activities']['count'] ?? 0;
        $totalCases = $kpi['citizen_cases']['total'] ?? 0;
        $resCases = $kpi['citizen_cases']['resolved'] ?? 0;
        $resRate = $kpi['citizen_cases']['resolution_rate'] ?? 100.0;
        $meetings = $kpi['meetings']['count'] ?? 0;
        $fbAvg = $kpi['period_feedback']['avg_rating'] ?? 0.0;
        $fbCount = $kpi['period_feedback']['count'] ?? 0;

        $summary = "در بازه زمانی ارزیابی، نماینده با پاسخگویی به {$resCases} پرونده از مجموع {$totalCases} مطالبه مردمی (نرخ تحقق {$resRate}٪) و برگزاری {$meetings} جلسه عمومی با اقشار مردم، پیوستگی فعالی با جامعه محلی حفظ نموده است. میانگین رضایت ثبت‌شده {$fbAvg} ستاره نشان‌دهنده بازخورد مساعد شهروندان در کانال‌های ارتباطی پارلینک است.";

        $strengths = [];
        if ($resRate >= 70) {
            $strengths[] = "نرخ بالای حل‌وفصل و رسیدگی به مطالبات شهروندی ({$resRate}٪) در کارتابل دفتر ارتباطات مردمی";
        }
        if ($meetings >= 1) {
            $strengths[] = "استمرار دیدارهای حضوری و جلسات مردمی در حوزه انتخابیه ({$meetings} جلسه ثبت‌شده)";
        }
        if ($fbAvg >= 4.0 && $fbCount > 0) {
            $strengths[] = "کسب میانگین رضایت ممتاز مردمی ({$fbAvg} ستاره از مجموع {$fbCount} ارزیابی ثبت‌شده)";
        } else {
            $strengths[] = "پاسخگویی مستمر به مراجعان و تکریم ارباب‌رجوع در بستر سامانه";
        }
        if ($act > 0) {
            $strengths[] = "اطلاع‌رسانی عمومی و انتشار {$act} گزارش فعالیت و نطق در سامانه پارلینک";
        }

        $improvements = [];
        if ($act < 3) {
            $improvements[] = "افزایش ثبت و اطلاع‌رسانی منظم نطق‌ها، تذکرات کتبی و فعالیت‌های تقنینی در سامانه عمومی";
        }
        if ($resRate < 80 && $totalCases > 0) {
            $improvements[] = "تسریع در فرآیند مکاتبه با دستگاه‌های اجرایی جهت تعیین تکلیف پرونده‌های در انتظار پاسخ";
        }
        if ($meetings < 2) {
            $improvements[] = "توسعه برنامه‌های ملاقات مردمی در بخش‌ها و روستاهای پیرامونی حوزه انتخابیه";
        }
        if (empty($improvements)) {
            $improvements[] = "تقویت سازوکار نظرسنجی دوره‌ای از نخبگان و اصناف محلی در موضوعات تخصصی";
        }

        $recommendations = [
            "تمرکز بر نطق‌های میان‌دستور در صحن علنی پیرامون چالش‌های پرتکرار حوزه انتخابیه (مسکن، اشتغال و تسهیلات)",
            "استفاده از ظرفیت گزارش‌های تحلیلی مرکز پژوهش‌های مجلس برای تدوین طرح‌های قانونی اولویت‌دار",
            "تنظیم جلسات فصلی گزارش‌دهی به مردم و تشریح اقدامات انجام‌شده در کارگروه‌های تخصصی دفتر",
        ];

        return [
            'summary' => $summary,
            'strengths' => $strengths,
            'improvement_areas' => $improvements,
            'recommendations' => $recommendations,
        ];
    }
}
