<?php

declare(strict_types=1);

namespace Parlink\Services;

use Parlink\Models\Law;
use Parlink\Models\LawHistoryCache;
use RuntimeException;

/**
 * «سرگذشت قانون» با هوش مصنوعی — برای بانک اطلاعاتی قوانین نمایندگان.
 *
 * خروجی: خلاصه + خط زمانی رویدادهای قانون (تصویب، ابلاغ، اصلاحیه‌ها، مسیر اجرا)
 * اگر سرویس هوش مصنوعی در دسترس نباشد، خط زمانی پایه از خود متادیتای قانون
 * ساخته می‌شود تا ویژگی آفلاین هم کار کند.
 */
final class LawHistoryService
{
    public function __construct(
        private readonly Law $laws,
        private readonly LawHistoryCache $cache,
        private readonly GapGptClient $ai,
        private readonly array $config,
    ) {
    }

    public function history(int $lawId): array
    {
        $law = $this->laws->findById($lawId);
        if ($law === null) {
            throw new RuntimeException('LAW_NOT_FOUND');
        }

        $cached = $this->cache->find($lawId);
        if ($cached !== null) {
            return $this->payload($law, $cached['summary'], $this->decodeTimeline($cached['timeline']), true);
        }

        try {
            [$summary, $timeline] = $this->generateWithAi($law);
        } catch (RuntimeException) {
            // AI در دسترس نیست → خط زمانی پایه از متادیتا
            $summary = $law['summary'] ?? '';
            $timeline = $this->metadataTimeline($law);
        }

        $this->cache->save($lawId, $summary, $timeline);
        return $this->payload($law, $summary, $timeline, false);
    }

    private function generateWithAi(array $law): array
    {
        $bodySnippet = mb_substr(trim(strip_tags((string) ($law['bodyText'] ?? ''))), 0, (int) ($this->config['ai']['max_input_chars'] ?? 14000));

        $messages = [
            [
                'role' => 'system',
                'content' => 'تو دستیار حقوقی سامانه پارلینک هستی. سرگذشت قانون‌ها را برای نمایندگان مجلس خلاصه می‌کنی. '
                    . 'پاسخ را فقط به‌صورت JSON معتبر با کلیدهای "summary" (رشته) و "timeline" (آرایه‌ای از '
                    . '{"dateLabel","title","description","kind"}) بده. kind یکی از approval, announcement, amendment, '
                    . 'executive, note است. فارسی روان بنویس.',
            ],
            [
                'role' => 'user',
                'content' => "سرگذشت و مسیر این قانون را از تصویب تا اجرا و اصلاحات بعدی مرتب کن.\n\n"
                    . 'عنوان: ' . (string) $law['title'] . "\n"
                    . 'تاریخ تصویب: ' . (string) ($law['approvalDateJalali'] ?? 'نامشخص') . "\n"
                    . 'مرجع تصویب: ' . (string) ($law['approvingAuthority'] ?? 'نامشخص') . "\n"
                    . 'شماره ابلاغ: ' . (string) ($law['announcementNumber'] ?? 'نامشخص') . "\n"
                    . 'روزنامه رسمی: ' . (string) ($law['gazetteNumber'] ?? 'نامشخص') . "\n"
                    . 'چکیده: ' . (string) ($law['summary'] ?? '') . "\n\n"
                    . "متن قانون:\n" . $bodySnippet,
            ],
        ];

        $content = $this->ai->chat($messages, maxTokens: 2400);
        $decoded = json_decode($content, true);
        if (!is_array($decoded)) {
            // مدل گاهی JSON را در بلوک کد می‌گذارد
            if (preg_match('/\{.*\}/s', $content, $m) === 1) {
                $decoded = json_decode($m[0], true);
            }
        }
        if (!is_array($decoded) || !isset($decoded['timeline']) || !is_array($decoded['timeline'])) {
            throw new RuntimeException('AI_INVALID_HISTORY');
        }

        $summary = is_string($decoded['summary'] ?? null) ? trim((string) $decoded['summary']) : '';
        $timeline = [];
        foreach ($decoded['timeline'] as $event) {
            if (!is_array($event)) {
                continue;
            }
            $timeline[] = [
                'dateLabel' => (string) ($event['dateLabel'] ?? ''),
                'title' => (string) ($event['title'] ?? ''),
                'description' => (string) ($event['description'] ?? ''),
                'kind' => in_array($event['kind'] ?? '', ['approval', 'announcement', 'amendment', 'executive', 'note'], true)
                    ? (string) $event['kind'] : 'note',
            ];
        }
        if ($timeline === []) {
            throw new RuntimeException('AI_INVALID_HISTORY');
        }
        return [$summary, $timeline];
    }

    private function metadataTimeline(array $law): array
    {
        $timeline = [];
        if (!empty($law['approvalDateJalali'])) {
            $timeline[] = [
                'dateLabel' => (string) $law['approvalDateJalali'],
                'title' => 'تصویب قانون',
                'description' => 'تصویب در ' . (string) ($law['approvingAuthority'] ?? 'مجلس شورای اسلامی'),
                'kind' => 'approval',
            ];
        }
        if (!empty($law['announcementDateJalali'])) {
            $timeline[] = [
                'dateLabel' => (string) $law['announcementDateJalali'],
                'title' => 'ابلاغ رسمی',
                'description' => 'ابلاغ با شماره ' . (string) ($law['announcementNumber'] ?? '—'),
                'kind' => 'announcement',
            ];
        }
        if (!empty($law['gazetteNumber'])) {
            $timeline[] = [
                'dateLabel' => '',
                'title' => 'انتشار در روزنامه رسمی',
                'description' => 'شماره روزنامه رسمی: ' . (string) $law['gazetteNumber'],
                'kind' => 'announcement',
            ];
        }
        $timeline[] = [
            'dateLabel' => '',
            'title' => 'وضعیت کنونی',
            'description' => (string) ($law['status'] ?? 'معتبر'),
            'kind' => 'note',
        ];
        return $timeline;
    }

    private function decodeTimeline(?string $json): array
    {
        if ($json === null || trim($json) === '') {
            return [];
        }
        $decoded = json_decode($json, true);
        return is_array($decoded) ? $decoded : [];
    }

    private function payload(array $law, string $summary, array $timeline, bool $fromCache): array
    {
        return [
            'law' => [
                'id' => (int) $law['id'],
                'title' => (string) $law['title'],
                'subject' => (string) ($law['subject'] ?? ''),
                'approvalDateJalali' => (string) ($law['approvalDateJalali'] ?? ''),
                'status' => (string) ($law['status'] ?? ''),
                'sourceUrl' => (string) ($law['sourceUrl'] ?? ''),
            ],
            'summary' => $summary,
            'timeline' => $timeline,
            'fromCache' => $fromCache,
        ];
    }
}
