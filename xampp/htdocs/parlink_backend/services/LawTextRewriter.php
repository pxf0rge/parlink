<?php

declare(strict_types=1);

namespace Parlink\Services;

use RuntimeException;

final class LawTextRewriter
{
    private const SYSTEM_PROMPT = <<<'PROMPT'
تو متن‌نویس حقوقی سامانه «پارلینک» هستی. وظیفه‌ات بازنویسی عنوان و متن قانون‌های رسمی مجلس به زبانی روان، یکدست و قابل فهم برای شهروند عادی است.

قوانین قطعی:
1. حقوقی بودن و دقت معنا: هیچ بند، تعهد یا محدودیت حقوقی حذف یا تحریف نشود.
2. لحن یکسان در همه قوانین: رسمی-عامیانه، محترمانه، بدون اصطلاحات پیچیده غیرضروری.
3. ساختار ثابت برای همه قوانین (دقیقاً با این عناوین و به همین ترتیب):

## عنوان
[یک عنوان کوتاه، روشن و روان در حداکثر یک خط؛ بدون شماره ابلاغ، تاریخ، شماره ویژه نامه یا جزئیات اداری]

## خلاصه
[۲ تا ۴ جمله که ماهیت و هدف اصلی قانون را بگوید]

## متن بازنویسی‌شده
[متن کامل قانون به زبان ساده و روان، با حفظ ساختار مواد و بندها در صورت وجود]

## نکات مهم
- [نکته کلیدی ۱]
- [نکته کلیدی ۲]
[حداکثر ۵ نکته]

4. فقط متن نهایی را برگردان، بدون توضیح اضافه یا مقدمه.
5. از emoji و علائم غیرضروری استفاده نکن.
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

    public function rewrite(string $title, string $rawBody): string
    {
        $rawBody = trim($rawBody);
        if ($rawBody === '') {
            throw new RuntimeException('LAW_BODY_EMPTY');
        }
        if (!$this->isEnabled()) {
            throw new RuntimeException('AI_NOT_CONFIGURED');
        }

        $maxInputChars = max(2000, (int) ($this->config['ai']['max_input_chars'] ?? 14000));
        $inputBody = $rawBody;
        $truncated = false;
        if (mb_strlen($inputBody) > $maxInputChars) {
            $inputBody = mb_substr($inputBody, 0, $maxInputChars) . "\n\n[ادامه متن در نسخه کامل قانون موجود است.]";
            $truncated = true;
        }

        $userPrompt = "عنوان رسمی قانون: {$title}\n\nمتن خام دریافت‌شده از rc.majlis.ir:\n\n{$inputBody}";
        if ($truncated) {
            $userPrompt .= "\n\nتوجه: متن ورودی به دلیل محدودیت طول بریده شده؛ بخش‌های موجود را با همان ساختار ثابت بازنویسی کن.";
        }

        return $this->client->chat([
            ['role' => 'system', 'content' => self::SYSTEM_PROMPT],
            ['role' => 'user', 'content' => $userPrompt],
        ]);
    }

    public function extractTitle(string $rewrittenText, ?string $fallback = null): ?string
    {
        if (preg_match('/##\s*عنوان\s*\R+(.*?)(?:\R+##|\z)/su', $rewrittenText, $match) === 1) {
            $title = $this->normalizeTitle($match[1]);
            if ($title !== null) {
                return $title;
            }
        }

        return $this->normalizeTitle($fallback);
    }

    public function extractSummary(string $rewrittenText): ?string
    {
        if (preg_match('/##\s*خلاصه\s*\R+(.*?)(?:\R+##|\z)/su', $rewrittenText, $match) === 1) {
            $summary = trim($match[1]);
            if ($summary !== '') {
                return mb_strlen($summary) <= 500 ? $summary : mb_substr($summary, 0, 497) . '…';
            }
        }

        $plain = trim(preg_replace('/#+\s*/u', '', $rewrittenText) ?? $rewrittenText);
        if ($plain === '') {
            return null;
        }
        if (mb_strlen($plain) <= 280) {
            return $plain;
        }
        return mb_substr($plain, 0, 277) . '…';
    }

    private function normalizeTitle(?string $title): ?string
    {
        if ($title === null) {
            return null;
        }
        $title = trim(preg_replace('/\s+/u', ' ', $title) ?? $title);
        $title = trim($title, " \t\n\r\0\x0B\"'«»");
        if ($title === '') {
            return null;
        }
        if (mb_strlen($title) > 500) {
            $title = mb_substr($title, 0, 497) . '…';
        }
        return $title;
    }
}
