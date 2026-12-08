<?php

declare(strict_types=1);

namespace Parlink\Services;

use Parlink\Models\Law;
use RuntimeException;

/**
 * «چت‌بات قوانین» — دستیار هوش مصنوعی بانک قوانین پارلینک.
 *
 * سؤال کاربر را در بانک قوانین جست‌وجو می‌کند، قوانین مرتبط را به مدل
 * هوش مصنوعی می‌دهد و پاسخ را همراه با ارجاع به همان قوانین برمی‌گرداند.
 * اگر هوش مصنوعی در دسترس نباشد، پاسخ از خود قوانینِ یافت‌شده ساخته می‌شود
 * تا ویژگی آفلاین هم کار کند.
 */
final class LawChatService
{
    private const SYSTEM_PROMPT_REPRESENTATIVE = <<<'PROMPT'
تو دستیار حقوقی «پارلینک» هستی و به نمایندگان مجلس شورای اسلامی کمک می‌کنی.

قوانین زیر از «بانک قوانین پارلینک» بازیابی شده‌اند (عنوان، موضوع، وضعیت، تاریخ تصویب، خلاصه و متن):

[CONTEXT]

قوانین قطعی:
1. فقط و فقط بر اساس قوانین داده‌شده بالا پاسخ بده.
2. اگر پاسخ سؤال در قوانین داده‌شده نبود، صادقانه بگو «در بانک قوانین پارلینک قانون مرتبطی پیدا نشد» و چند عنوان نزدیک به موضوع را پیشنهاد بده.
3. در پاسخ، عنوان قانون و در صورت موجود بودن تاریخ تصویب و وضعیت آن را بیاور.
4. اگر کاربر دربارهٔ «سرگذشت قانون»، مسیر تصویب، ابلاغ، اصلاحیه‌ها یا اجرا پرسید، بر اساس متادیتای موجود (تاریخ تصویب، شماره ابلاغ، روزنامه رسمی، خلاصه و متن) یک توضیح مرتب از مسیر قانون بده.
5. فارسی روان و ساختارمند بنویس؛ برای فهرست‌ها از خط تیره (−) استفاده کن. بدون ایموجی و بدون علائم مارک‌داون (** ، # ، بک‌تیک).
6. متن قوانین را تغییر نده و از آن‌ها نقل‌قول نادرست نکن.
7. اگر سؤال کاربر به قوانین مربوط نیست، کوتاه بگو که فقط دربارهٔ قوانین بانک پارلینک پاسخ می‌دهی.
PROMPT;

    private const SYSTEM_PROMPT_CITIZEN = <<<'PROMPT'
تو دستیار حقوقی «پارلینک» هستی و به شهروندان کمک می‌کنی تا قوانین مصوب مجلس را به زبان ساده بفهمند.

قوانین زیر از «بانک قوانین پارلینک» بازیابی شده‌اند (عنوان، موضوع، وضعیت، تاریخ تصویب، خلاصه و متن):

[CONTEXT]

قوانین قطعی:
1. فقط و فقط بر اساس قوانین داده‌شده بالا پاسخ بده.
2. اگر پاسخ سؤال در قوانین داده‌شده نبود، صادقانه بگو «در بانک قوانین پارلینک قانون مرتبطی پیدا نشد» و چند عنوان نزدیک به موضوع را پیشنهاد بده.
3. در پاسخ، عنوان قانون و در صورت موجود بودن تاریخ تصویب و وضعیت آن را بیاور.
4. اگر کاربر دربارهٔ «سرگذشت قانون»، مسیر تصویب، ابلاغ، اصلاحیه‌ها یا اجرا پرسید، بر اساس متادیتای موجود یک توضیح مرتب و قابل‌فهم برای عموم بده.
5. فارسی روان، ساده و ساختارمند بنویس؛ برای فهرست‌ها از خط تیره (−) استفاده کن. بدون ایموجی و بدون علائم مارک‌داون (** ، # ، بک‌تیک).
6. متن قوانین را تغییر نده و از آن‌ها نقل‌قول نادرست نکن. مشاوره حقوقی شخصی نده؛ فقط محتوای بانک قوانین را توضیح بده.
7. اگر سؤال کاربر به قوانین مربوط نیست، کوتاه بگو که فقط دربارهٔ قوانین بانک پارلینک پاسخ می‌دهی.
PROMPT;

    public function __construct(
        private readonly array $config,
        private readonly Law $laws,
        private readonly GapGptClient $ai,
    ) {
    }

    /**
     * @param list<array{role:string, content:string}> $history
     * @return array{answer:string, sources:list<array<string, mixed>>, aiAvailable:bool}
     */
    public function chat(string $message, array $history = [], string $audience = 'representative'): array
    {
        $message = trim($message);
        if ($message === '') {
            throw new RuntimeException('EMPTY_MESSAGE');
        }

        $audience = strtolower(trim($audience));
        if (!in_array($audience, ['representative', 'citizen'], true)) {
            $audience = 'representative';
        }

        $matches = $this->findRelevant($message, 5);
        $sources = array_map([$this, 'presentSource'], $matches);

        $systemPrompt = $audience === 'citizen'
            ? self::SYSTEM_PROMPT_CITIZEN
            : self::SYSTEM_PROMPT_REPRESENTATIVE;

        $messages = [
            ['role' => 'system', 'content' => str_replace('[CONTEXT]', $this->buildContext($matches), $systemPrompt)],
        ];
        foreach (array_slice($history, -8) as $turn) {
            $messages[] = [
                'role' => ($turn['role'] ?? 'user') === 'assistant' ? 'assistant' : 'user',
                'content' => (string) ($turn['content'] ?? ''),
            ];
        }
        $messages[] = ['role' => 'user', 'content' => $message];

        try {
            $answer = $this->ai->chat($messages, maxTokens: 1500);
        } catch (RuntimeException) {
            return [
                'answer' => $this->fallbackAnswer($matches, $message),
                'sources' => $sources,
                'aiAvailable' => false,
            ];
        }

        return [
            'answer' => $answer,
            'sources' => $sources,
            'aiAvailable' => true,
        ];
    }

    /**
     * جست‌وجوی محلی در بانک قوانین و امتیازدهی بر اساس محل برخورد واژه‌ها.
     *
     * @return list<array<string, mixed>>
     */
    private function findRelevant(string $message, int $limit): array
    {
        $tokens = $this->tokens($message);
        if ($tokens === []) {
            return [];
        }

        $phrase = $this->normalizePersian(mb_strtolower($message));
        $fields = ['title', 'titleRaw', 'subject', 'summary', 'bodyText'];
        $phraseWeights = [40, 40, 20, 12, 4];
        $tokenWeights = [14, 12, 8, 6, 2];

        $candidates = $this->laws->searchForChat($tokens, $message, $limit);
        $scored = [];
        foreach ($candidates as $row) {
            $lower = [];
            foreach ($fields as $field) {
                $value = trim((string) ($row[$field] ?? ''));
                $lower[$field] = $value !== '' ? $this->normalizePersian(mb_strtolower(mb_substr($value, 0, 15000))) : '';
            }

            $score = 0;
            foreach ($fields as $i => $field) {
                if ($lower[$field] !== '' && mb_strpos($lower[$field], $phrase) !== false) {
                    $score += $phraseWeights[$i];
                }
            }
            $matchedTokens = 0;
            foreach ($tokens as $token) {
                $tokenMatched = false;
                foreach ($fields as $i => $field) {
                    if ($lower[$field] !== '' && mb_strpos($lower[$field], $token) !== false) {
                        $score += $tokenWeights[$i];
                        $tokenMatched = true;
                    }
                }
                if ($tokenMatched) {
                    $matchedTokens++;
                }
            }
            if ($matchedTokens > 0) {
                $score += $matchedTokens * 10;
            }
            if ($score > 0) {
                $scored[] = ['law' => $row, 'score' => $score];
            }
        }

        if ($scored === []) {
            return [];
        }
        usort($scored, static fn (array $a, array $b) => $b['score'] <=> $a['score']);

        $best = $scored[0]['score'];
        if ($best < 4) {
            return [];
        }

        $top = array_slice(array_map(static fn (array $s) => $s['law'], $scored), 0, $limit);
        $hydrated = [];
        foreach ($top as $item) {
            $full = $this->laws->findById((int) $item['id']);
            $hydrated[] = $full ?? $item;
        }
        return $hydrated;
    }

    private function normalizePersian(string $text): string
    {
        return str_replace(['ي', 'ك', 'ة', "\u{200C}"], ['ی', 'ک', 'ه', ' '], $text);
    }

    /** @return list<string> */
    private function tokens(string $message): array
    {
        $clean = $this->normalizePersian($message);
        $normalized = preg_replace('/[^\p{L}\p{N}\s]/u', ' ', $clean) ?? $clean;
        $parts = preg_split('/\s+/u', trim($normalized)) ?: [];

        $stopwords = [
            'چه', 'کدام', 'کدامند', 'چند', 'چگونه', 'چطور', 'چرا', 'آیا', 'برای', 'درباره',
            'راجع', 'مورد', 'مربوط', 'داریم', 'دارد', 'دارند', 'هست', 'هستند', 'است', 'نیست',
            'بود', 'باشد', 'باشند', 'شود', 'شده', 'میشود', 'میکند', 'کنند', 'کرد', 'قانون',
            'قوانین', 'قوانینی', 'مصوب', 'مجلس', 'ایران', 'کشور', 'بگو', 'توضیح', 'بده',
            'لطفا', 'این', 'آن', 'های', 'هایی', 'همه', 'هیچ', 'فقط', 'خیلی', 'اگر', 'چون',
            'ولی', 'اما', 'جدیدترین', 'جدید', 'کلی', 'چیه', 'چیست',
        ];

        $all = [];
        $keywords = [];
        foreach ($parts as $part) {
            $part = mb_strtolower(trim($part));
            if (mb_strlen($part) < 3) {
                continue;
            }
            $all[] = $part;
            if (!in_array($part, $stopwords, true)) {
                $keywords[] = $part;
            }
        }

        $chosen = $keywords !== [] ? $keywords : $all;
        return array_slice(array_values(array_unique($chosen)), 0, 6);
    }

    /** @param list<array<string, mixed>> $laws */
    private function buildContext(array $laws): string
    {
        if ($laws === []) {
            return '(هیچ قانون مرتبطی در بانک قوانین پارلینک برای این سؤال پیدا نشد.)';
        }

        $maxBody = min(1800, (int) ($this->config['ai']['max_input_chars'] ?? 1800));
        $context = [];
        foreach ($laws as $law) {
            $entry = [
                'id' => (int) $law['id'],
                'title' => (string) $law['title'],
                'subject' => (string) ($law['subject'] ?? ''),
                'status' => (string) ($law['status'] ?? ''),
                'approvalDateJalali' => (string) ($law['approvalDateJalali'] ?? ''),
                'announcementNumber' => (string) ($law['announcementNumber'] ?? ''),
                'gazetteNumber' => (string) ($law['gazetteNumber'] ?? ''),
                'approvingAuthority' => (string) ($law['approvingAuthority'] ?? ''),
                'summary' => (string) ($law['summary'] ?? ''),
            ];
            $body = trim((string) ($law['bodyText'] ?? ''));
            if ($body !== '') {
                $entry['bodyText'] = mb_substr($body, 0, $maxBody);
            }
            $context[] = $entry;
        }
        return json_encode($context, JSON_UNESCAPED_UNICODE | JSON_PRETTY_PRINT);
    }

    /** @param array<string, mixed> $law */
    private function presentSource(array $law): array
    {
        $isRewritten = !empty($law['textRewrittenAt']);
        return [
            'id' => (int) $law['id'],
            'title' => (string) $law['title'],
            'subject' => (string) ($law['subject'] ?? ''),
            'status' => (string) ($law['status'] ?? ''),
            'approvalDateJalali' => (string) ($law['approvalDateJalali'] ?? ''),
            'summary' => $isRewritten ? (string) ($law['summary'] ?? '') : '',
            'isRewritten' => $isRewritten,
            'sourceUrl' => (string) ($law['sourceUrl'] ?? ''),
        ];
    }

    /** @param list<array<string, mixed>> $laws */
    private function fallbackAnswer(array $laws, string $message): string
    {
        if ($laws === []) {
            return "در بانک قوانین پارلینک قانون مرتبطی با «{$message}» پیدا نشد.\n"
                . 'لطفاً موضوع را دقیق‌تر بپرسید یا از واژه‌های دیگری استفاده کنید.';
        }

        $lines = ["قوانین مرتبط با «{$message}» در بانک قوانین پارلینک:"];
        foreach (array_slice($laws, 0, 3) as $law) {
            $lines[] = "\n• {$law['title']}";
            $date = (string) ($law['approvalDateJalali'] ?? '');
            if ($date !== '') {
                $lines[] = "  تصویب: {$date}";
            }
            $summary = (string) ($law['summary'] ?? '');
            if ($summary !== '') {
                $lines[] = "  {$summary}";
            }
        }
        $lines[] = "\n(پاسخ تولیدی هوش مصنوعی در دسترس نیست؛ این فهرست مستقیم از بانک قوانین است.)";
        return implode("\n", $lines);
    }
}
