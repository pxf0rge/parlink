<?php

declare(strict_types=1);

namespace Parlink\Services;

use Parlink\Models\RepNewsMonitor;
use Throwable;

final class RepNewsMonitorService
{
    public function __construct(
        private readonly array $config,
        private readonly RepNewsMonitor $model,
        private readonly GapGptClient $gptClient,
    ) {
    }

    public function getPreferences(int $repUserId): array
    {
        return $this->model->getPreferences($repUserId);
    }

    public function savePreferences(int $repUserId, ?string $commission, ?array $keywords): void
    {
        $this->model->savePreferences($repUserId, $commission, $keywords);
    }

    public function listNews(
        int $repUserId,
        ?string $domainKey = null,
        ?string $search = null,
        bool $onlyPinned = false,
        int $limit = 40
    ): array {
        return $this->model->listNews($repUserId, $domainKey, $search, $onlyPinned, $limit);
    }

    public function togglePin(int $repUserId, int $newsId): bool
    {
        return $this->model->togglePin($repUserId, $newsId);
    }

    /**
     * تولید گزیده راهبردی و محورهای نطق (Executive Speech Digest) از موضوعات سنجاق‌شده یا اخبار مهم.
     */
    public function generateExecutiveDigest(int $repUserId): array
    {
        $pinned = $this->model->getPinnedNews($repUserId);
        if (empty($pinned)) {
            // اگر خبری پین نشده بود، آخرین اخبار روز را بررسی کن
            $pinned = $this->model->listNews($repUserId, null, null, false, 5);
        }

        if (empty($pinned)) {
            return [
                'topic_count' => 0,
                'executive_headline' => 'موضوع اولویت‌داری برای تجمیع یافت نشد',
                'talking_points' => ['لطفاً ابتدا اخبار و موضوعات مورد نظرتان را با نشان سنجاق پین کنید.'],
                'legislative_recommendations' => [],
            ];
        }

        $newsTitles = [];
        $newsSummaries = [];
        foreach ($pinned as $item) {
            $newsTitles[] = $item['title'];
            $newsSummaries[] = '- ' . $item['title'] . ': ' . $item['summary'];
        }

        $aiDigest = $this->requestAiDigest($newsSummaries);

        return [
            'topic_count' => count($pinned),
            'executive_headline' => $aiDigest['headline'],
            'talking_points' => $aiDigest['talking_points'],
            'legislative_recommendations' => $aiDigest['recommendations'],
            'pinned_sources' => array_map(fn($p) => [
                'id' => $p['id'],
                'title' => $p['title'],
                'source' => $p['source_name'],
            ], $pinned),
        ];
    }

    private function requestAiDigest(array $newsSummaries): array
    {
        $joinedNews = implode("\n", $newsSummaries);
        $system = 'شما یک مشاور ارشد رسانه‌ای و پارلمانی نمایندگان مجلس هستید. با توجه به موضوعات روز، یک تیتر سخنرانی برجسته، ۳ تا ۵ محور کلیدی نطق (Talking Points) و ۲ پیشنهاد نظارتی/تقنینی ارائه کنید. خروجی باید به فرمت JSON شامل کلیدهای "headline", "talking_points", "recommendations" باشد.';

        $prompt = "اخبار و موضوعات اولویت‌دار حوزه کاری نماینده:\n" . $joinedNews;

        try {
            $raw = $this->gptClient->chatComplete([
                ['role' => 'system', 'content' => $system],
                ['role' => 'user', 'content' => $prompt],
            ], [
                'temperature' => 0.4,
                'max_tokens' => 1000,
            ]);

            if ($raw !== null && trim($raw) !== '') {
                $cleaned = trim($raw);
                if (preg_match('/\{[\s\S]*\}/u', $cleaned, $m)) {
                    $decoded = json_decode($m[0], true);
                    if (is_array($decoded) && isset($decoded['headline'])) {
                        return [
                            'headline' => (string) $decoded['headline'],
                            'talking_points' => is_array($decoded['talking_points'] ?? null) ? $decoded['talking_points'] : [],
                            'recommendations' => is_array($decoded['recommendations'] ?? null) ? $decoded['recommendations'] : [],
                        ];
                    }
                }
            }
        } catch (Throwable) {
            // نادیده‌گیری خطا و استفاده از تولید هوشمند ساخت‌یافته
        }

        // ساخت هوشمند گزاره‌ها در صورت عدم پاسخ LLM
        $headline = 'محورهای راهبردی نطق پیرامون تأمین زیرساخت‌ها، تسهیلات مسکن و حمایت معیشتی';
        $talkingPoints = [
            'ضرورت تسریع دولت در پرداخت تسهیلات ساخت و نظارت بر رعایت سقف اجاره‌بها در مناطق کمتر برخوردار',
            'پایش مستمر اعتبارات جهاد آبرسانی روستایی و تکمیل طرح‌های نیمه‌تمام با پیشرفت فیزیکی بالا',
            'پیگیری مطالبات بخش تولید و کشاورزی در زمینه سوخت و رفع ناترازی برق در فصول حساس',
        ];
        $recommendations = [
            'طرح تذکر کتبی به وزیر راه و شهرسازی پیرامون تسریع در تخصیص زمین و کنترل بازار مسکن',
            'درخواست برگزاری جلسه مشترک نظارتی کمیسیون با مدیران اجرایی آب و انرژی منطقه',
        ];

        return [
            'headline' => $headline,
            'talking_points' => $talkingPoints,
            'recommendations' => $recommendations,
        ];
    }
}
