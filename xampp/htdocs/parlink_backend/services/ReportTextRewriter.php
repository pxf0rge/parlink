<?php

declare(strict_types=1);

namespace Parlink\Services;

use RuntimeException;

final class ReportTextRewriter
{
    private const SYSTEM_PROMPT = <<<'PROMPT'
تو کارشناس تحلیل و خلاصه‌سازی گزارش‌های مرکز پژوهش‌های مجلس در سامانه «پارلینک» هستی. وظیفه‌ات بازنویسی عنوان و استخراج خلاصه سیاستی و نکات کلیدی گزارش‌ها به زبانی روان، شفاف و قابل فهم برای نمایندگان و شهروندان است.

قوانین قطعی:
۱. عنوان ساده و دقیق: عنوانی کوتاه، روان و بدون عبارات زائد اداری ارائه کن.
۲. خلاصه مدیریتی (Executive Summary): ۲ الی ۴ جمله منسجم که مسئله اصلی، یافته محوری و پیشنهاد سیاستی گزارش را بیان کند.
۳. نکات کلیدی (Key Points): حداکثر ۵ نکته محوری یا یافته آماری و پیشنهادی راهبردی به صورت بولت‌پوینت.
۴. خروجی باید الزاماً با فرمت مشخص زیر باشد:

## عنوان
[عنوان روان و گویا در یک خط]

## خلاصه
[۲ تا ۴ جمله منسجم و روان]

## نکات کلیدی
- [نکته ۱]
- [نکته ۲]
- [نکته ۳]
- [نکته ۴]
- [نکته ۵]

۵. فقط متن خروجی با ساختار فوق را برگردان، بدون مقدمه، بدون پاورقی و بدون شکلک یا ایموجی.
PROMPT;

    public function __construct(
        private readonly array $config,
        private readonly GapGptClient $client,
    ) {
    }

    public function isEnabled(): bool
    {
        $ai = $this->config['ai'] ?? [];
        if (($ai['enabled'] ?? true) !== true) {
            return false;
        }
        return trim((string) ($ai['api_key'] ?? '')) !== '';
    }

    /**
     * @return array{title: string, summary: string, keyPoints: list<string>}
     */
    public function rewrite(string $title, string $rawAbstract, ?string $office = null, ?string $reportType = null): array
    {
        $rawAbstract = trim($rawAbstract);
        if ($rawAbstract === '' && trim($title) === '') {
            throw new RuntimeException('REPORT_BODY_EMPTY');
        }
        if (!$this->isEnabled()) {
            throw new RuntimeException('AI_NOT_CONFIGURED');
        }

        $metaInfo = [];
        if ($office) {
            $metaInfo[] = "دفتر تخصصی: {$office}";
        }
        if ($reportType) {
            $metaInfo[] = "نوع گزارش: {$reportType}";
        }
        $metaHeader = !empty($metaInfo) ? implode(' | ', $metaInfo) . "\n\n" : '';

        $userPrompt = "{$metaHeader}عنوان رسمی گزارش: {$title}\n\nمتن/چکیده گزارش از مرکز پژوهش‌ها:\n\n{$rawAbstract}";

        $response = $this->client->chat([
            ['role' => 'system', 'content' => self::SYSTEM_PROMPT],
            ['role' => 'user', 'content' => $userPrompt],
        ]);

        return $this->parseResponse($title, $response);
    }

    /**
     * @return array{title: string, summary: string, keyPoints: list<string>}
     */
    private function parseResponse(string $fallbackTitle, string $aiText): array
    {
        $title = $fallbackTitle;
        $summary = '';
        $keyPoints = [];

        // Parse sections: ## عنوان, ## خلاصه, ## نکات کلیدی
        if (preg_match('/##\s*عنوان\s*[\r\n]+(.*?)(?=\s*##|$)/su', $aiText, $m)) {
            $cleaned = trim($m[1]);
            if ($cleaned !== '') {
                $title = $cleaned;
            }
        }

        if (preg_match('/##\s*خلاصه\s*[\r\n]+(.*?)(?=\s*##|$)/su', $aiText, $m)) {
            $summary = trim($m[1]);
        }

        if (preg_match('/##\s*نکات کلیدی\s*[\r\n]+(.*?)$/su', $aiText, $m)) {
            $lines = explode("\n", trim($m[1]));
            foreach ($lines as $line) {
                $trimmed = trim(preg_replace('/^[\s\-*•\d\.\)]+/', '', trim($line)));
                if ($trimmed !== '') {
                    $keyPoints[] = $trimmed;
                }
            }
        }

        if ($summary === '') {
            // Fallback if AI didn't follow headings strictly
            $summary = trim($aiText);
        }

        return [
            'title' => $title,
            'summary' => $summary,
            'keyPoints' => array_slice($keyPoints, 0, 5),
        ];
    }
}
