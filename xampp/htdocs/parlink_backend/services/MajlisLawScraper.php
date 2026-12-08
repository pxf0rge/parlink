<?php

declare(strict_types=1);

namespace Parlink\Services;

use Parlink\Models\Law;
use Parlink\Models\LawSyncRun;
use Parlink\Utils\BrowserFetcher;
use Parlink\Utils\Jalali;
use RuntimeException;
use Throwable;

final class MajlisLawScraper
{
    public function __construct(
        private readonly array $config,
        private readonly Law $laws,
        private readonly LawSyncRun $runs,
        private readonly ?LawTextRewriter $rewriter = null,
    ) {
    }

    public function sync(string $triggerType = 'manual', ?int $maxScanIds = null): array
    {
        $lockPath = sys_get_temp_dir() . DIRECTORY_SEPARATOR . 'parlink_laws_sync.lock';
        $lock = fopen($lockPath, 'c');
        if ($lock === false || !flock($lock, LOCK_EX | LOCK_NB)) {
            throw new RuntimeException('SYNC_IN_PROGRESS');
        }

        $maxSourceId = $this->laws->getMaxSourceId();
        $startSourceId = $maxSourceId > 0 ? $maxSourceId + 1 : null;
        $runId = $this->runs->start($triggerType, $startSourceId);
        $stats = [
            'pagesScanned' => 0,
            'lawsFound' => 0,
            'lawsSaved' => 0,
            'aiRewrittenCount' => 0,
            'startSourceId' => $startSourceId,
            'endSourceId' => null,
            'details' => ['savedLaws' => [], 'mode' => $startSourceId !== null ? 'incremental_id' : 'list_crawl'],
        ];

        try {
            $fetcher = new BrowserFetcher($this->config);
            try {
                if ($startSourceId !== null) {
                    $limit = $maxScanIds ?? (int) ($this->config['laws']['max_scan_ids'] ?? 200);
                    $result = $this->crawlIncremental($fetcher, $stats, $startSourceId, max(1, $limit));
                } else {
                    $result = $this->crawl($fetcher, $stats);
                }
            } finally {
                $fetcher->close();
            }
            $this->runs->finish($runId, 'success', $stats);
            return $result;
        } catch (Throwable $e) {
            $this->runs->finish($runId, 'failed', $stats, $e->getMessage());
            throw $e;
        } finally {
            flock($lock, LOCK_UN);
            fclose($lock);
        }
    }

    private function crawlIncremental(
        BrowserFetcher $fetcher,
        array &$stats,
        int $startSourceId,
        int $maxNewLaws,
    ): array {
        $base = rtrim((string) ($this->config['laws']['source_base'] ?? 'https://rc.majlis.ir'), '/');
        $delayMs = (int) ($this->config['laws']['request_delay_ms'] ?? 500);
        $maxListPages = (int) ($this->config['laws']['max_pages'] ?? 50);
        $lastSavedId = $startSourceId - 1;

        $candidates = [];
        $consecutiveKnownOrOld = 0;

        for ($page = 1; $page <= $maxListPages; $page++) {
            $listHtml = $fetcher->get($this->listUrl($base, $page));
            $stats['pagesScanned']++;
            $items = $this->extractListItems($listHtml);
            if ($items === []) {
                break;
            }

            $foundNewOnPage = false;
            foreach ($items as $item) {
                $idInt = (int) $item['sourceId'];
                if ($idInt <= $lastSavedId) {
                    // Skip laws already covered by max source_id (or legacy low-ID edits).
                    if ($idInt > 1000000) {
                        $consecutiveKnownOrOld++;
                    }
                    continue;
                }
                $consecutiveKnownOrOld = 0;
                $foundNewOnPage = true;
                $candidates[$idInt] = $item;
            }

            if (!$foundNewOnPage && $consecutiveKnownOrOld >= 10) {
                break;
            }
            $this->pause($delayMs);
        }

        if ($candidates === []) {
            return $this->result($stats);
        }

        // Process strictly in ascending order from the last saved source_id upward.
        ksort($candidates, SORT_NUMERIC);
        if (count($candidates) > $maxNewLaws) {
            $candidates = array_slice($candidates, 0, $maxNewLaws, true);
        }

        foreach ($candidates as $sourceIdInt => $item) {
            $sourceId = (string) $sourceIdInt;
            $sourceUrl = $base . '/fa/law/show/' . $sourceId;
            $printUrl = $base . '/fa/law/print_version/' . $sourceId;

            $html = $fetcher->get($sourceUrl);
            $stats['pagesScanned']++;

            if ($this->isMissingLawPage($html)) {
                $this->pause($delayMs);
                continue;
            }

            $parsed = $this->parseShowPage($sourceId, $base, $sourceUrl, $printUrl, $html, $item);
            $rawBody = trim((string) ($parsed['bodyTextRaw'] ?? $parsed['bodyText'] ?? ''));
            if (mb_strlen($rawBody) < 30) {
                $this->pause($delayMs);
                continue;
            }

            $stats['lawsFound']++;
            $stats['endSourceId'] = $sourceIdInt;

            $parsed = $this->applyTextRewriting($parsed);
            if (!empty($parsed['textRewrittenAt'])) {
                $stats['aiRewrittenCount']++;
            }

            $this->laws->upsert($parsed);
            $stats['lawsSaved']++;

            if (count($stats['details']['savedLaws']) < 50) {
                $stats['details']['savedLaws'][] = [
                    'sourceId' => $sourceId,
                    'title' => (string) ($parsed['title'] ?? ''),
                    'approvalDateJalali' => $parsed['approvalDateJalali'] ?? null,
                    'rewritten' => !empty($parsed['textRewrittenAt']),
                ];
            }

            $this->pause($delayMs);
        }

        return $this->result($stats);
    }

    private function isMissingLawPage(string $html): bool
    {
        if (preg_match('#<h1[^>]*class="[^"]*law-title[^"]*"[^>]*>(.*?)</h1>#si', $html, $match) !== 1) {
            return true;
        }
        $title = $this->clean(html_entity_decode(strip_tags($match[1]), ENT_QUOTES | ENT_HTML5, 'UTF-8')) ?? '';
        if ($title === '' || str_contains($title, 'یافت نشد') || str_contains($title, '404')) {
            return true;
        }
        return false;
    }

    private function crawl(BrowserFetcher $fetcher, array &$stats): array
    {
        $base = rtrim((string) ($this->config['laws']['source_base'] ?? 'https://rc.majlis.ir'), '/');
        $minJalali = (string) ($this->config['laws']['sync_min_jalali_date']
            ?? $this->config['laws']['min_jalali_date']
            ?? '1405/01/01');
        $maxPages = (int) ($this->config['laws']['max_pages'] ?? 50);
        $delayMs = (int) ($this->config['laws']['request_delay_ms'] ?? 500);
        $seen = [];
        $consecutiveOld = 0;

        for ($page = 1; $page <= $maxPages; $page++) {
            $listHtml = $fetcher->get($this->listUrl($base, $page));
            $stats['pagesScanned']++;
            $items = $this->extractListItems($listHtml);
            if ($items === []) {
                break;
            }

            $newOnPage = 0;
            foreach ($items as $item) {
                $sourceId = $item['sourceId'];
                if (isset($seen[$sourceId])) {
                    continue;
                }
                $seen[$sourceId] = true;
                $stats['lawsFound']++;

                $listDate = Jalali::normalize($item['approvalDateJalali'] ?? '');
                if ($listDate !== null && Jalali::compare($listDate, $minJalali) < 0) {
                    $consecutiveOld++;
                    if ($consecutiveOld >= 12) {
                        return $this->result($stats);
                    }
                    continue;
                }

                $this->pause($delayMs);
                $sourceUrl = $base . '/fa/law/show/' . $sourceId;
                $printUrl = $base . '/fa/law/print_version/' . $sourceId;
                $html = $fetcher->get($sourceUrl);
                $parsed = $this->parseShowPage($sourceId, $base, $sourceUrl, $printUrl, $html, $item);
                $approval = $parsed['approvalDateJalali'];
                if ($approval === null || Jalali::compare($approval, $minJalali) < 0) {
                    $consecutiveOld++;
                    if ($consecutiveOld >= 12) {
                        return $this->result($stats);
                    }
                    continue;
                }

                $consecutiveOld = 0;
                $parsed = $this->applyTextRewriting($parsed);
                $this->laws->upsert($parsed);
                $stats['lawsSaved']++;
                $newOnPage++;
            }

            if ($newOnPage === 0 && $consecutiveOld >= 8) {
                break;
            }
            $this->pause($delayMs);
        }

        return $this->result($stats);
    }

    private function listUrl(string $base, int $page): string
    {
        return $page <= 1 ? $base . '/fa/law' : $base . '/fa/law?page=' . $page;
    }

    /** @return list<array{sourceId:string,title:string,approvalDateJalali:?string}> */
    private function extractListItems(string $html): array
    {
        preg_match_all(
            '#href="https://rc\.majlis\.ir/fa/law/show/(\d+)"[^>]*>\s*<h2[^>]*>(.*?)</h2>.*?تاریخ تصویب.*?\(([^)]+)\)#su',
            $html,
            $matches,
            PREG_SET_ORDER
        );
        $items = [];
        foreach ($matches as $match) {
            $items[] = [
                'sourceId' => $match[1],
                'title' => $this->clean(html_entity_decode(strip_tags($match[2]), ENT_QUOTES | ENT_HTML5, 'UTF-8')) ?? '',
                'approvalDateJalali' => Jalali::normalize($match[3]),
            ];
        }
        return $items;
    }

    private function parseShowPage(
        string $sourceId,
        string $base,
        string $sourceUrl,
        string $printUrl,
        string $html,
        array $listItem,
    ): array {
        $text = $this->htmlToText($html);
        $title = $listItem['title'] ?? '';
        if (preg_match('#<h1[^>]*class="[^"]*law-title[^"]*"[^>]*>(.*?)</h1>#si', $html, $match) === 1) {
            $title = $this->clean(html_entity_decode(strip_tags($match[1]), ENT_QUOTES | ENT_HTML5, 'UTF-8')) ?? $title;
        }

        $fields = $this->extractMetaFields($html);
        $body = $this->extractBody($html, $text, $title);
        $approval = Jalali::normalize((string) ($fields['تاریخ تصویب'] ?? $listItem['approvalDateJalali'] ?? ''));
        $announcement = Jalali::normalize((string) ($fields['تاریخ ابلاغ'] ?? ''));
        if (preg_match('/شماره ویژه نامه\s*[:：]?\s*([^\n<]+)/u', $text, $gazette) === 1) {
            $fields['شماره ویژه نامه'] = $this->clean($gazette[1]) ?? ($fields['شماره ویژه نامه'] ?? null);
        }

        return [
            'sourceId' => $sourceId,
            'title' => $title !== '' ? $title : 'قانون شماره ' . $sourceId,
            'titleRaw' => $title !== '' ? $title : 'قانون شماره ' . $sourceId,
            'subject' => $this->clean($fields['موضوع'] ?? null),
            'approvalDateJalali' => $approval,
            'approvalDateGregorian' => $approval !== null ? Jalali::toGregorianDate($approval) : null,
            'announcementDateJalali' => $announcement,
            'announcementNumber' => $this->clean($fields['شماره ابلاغ'] ?? null),
            'gazetteNumber' => $this->clean($fields['شماره ویژه نامه'] ?? $fields['روزنامه رسمی'] ?? null),
            'approvingAuthority' => $this->clean($fields['مرجع تصویب'] ?? 'مجلس شورای اسلامی'),
            'status' => $this->clean($fields['وضعیت'] ?? null),
            'summary' => $this->summarize($body),
            'bodyText' => $body,
            'bodyTextRaw' => $body,
            'textRewrittenAt' => null,
            'sourceUrl' => $sourceUrl,
            'printUrl' => $printUrl,
            'scrapedAt' => date('Y-m-d H:i:s'),
        ];
    }

    /** @return array<string, string> */
    private function extractMetaFields(string $html): array
    {
        $fields = [];
        if (preg_match_all('#<span class="law-meta-title">\s*([^:<]+)[:：]?\s*</span>\s*<span[^>]*>(.*?)</span>#su', $html, $rows, PREG_SET_ORDER)) {
            foreach ($rows as $row) {
                $label = $this->clean(html_entity_decode(strip_tags($row[1]), ENT_QUOTES | ENT_HTML5, 'UTF-8'));
                $value = $this->clean(html_entity_decode(strip_tags($row[2]), ENT_QUOTES | ENT_HTML5, 'UTF-8'));
                if ($label !== null && $value !== null) {
                    $fields[$label] = $value;
                }
            }
        }
        return $fields;
    }

    private function extractBody(string $html, string $text, string $title): string
    {
        foreach (['law_text', 'law-content', 'print-content', 'article-body', 'content'] as $class) {
            if (preg_match('#<(?:div|article|section)[^>]*class="[^"]*' . preg_quote($class, '#') . '[^"]*"[^>]*>(.*?)</(?:div|article|section)>#si', $html, $match) === 1) {
                $body = $this->htmlToText($match[1]);
                if (mb_strlen($body) > 80) {
                    return $body;
                }
            }
        }
        $body = $text;
        if ($title !== '') {
            $body = preg_replace('/^' . preg_quote($title, '/') . '\s*/u', '', $body) ?? $body;
        }
        return trim($body);
    }

    private function htmlToText(string $html): string
    {
        $html = preg_replace('#<(script|style)[^>]*>.*?</\1>#si', ' ', $html) ?? $html;
        $html = preg_replace('#<(br|p|div|li|tr|h1|h2|h3)\b[^>]*>#i', "\n", $html) ?? $html;
        $text = html_entity_decode(strip_tags($html), ENT_QUOTES | ENT_HTML5, 'UTF-8');
        $text = preg_replace("/[ \t]+/u", ' ', $text) ?? $text;
        $text = preg_replace("/\n{3,}/u", "\n\n", $text) ?? $text;
        return trim($text);
    }

    private function summarize(string $body): ?string
    {
        $plain = trim($body);
        if ($plain === '') {
            return null;
        }
        if (mb_strlen($plain) <= 280) {
            return $plain;
        }
        return mb_substr($plain, 0, 280) . '…';
    }

    /** @param array<string, mixed> $parsed */
    private function applyTextRewriting(array $parsed): array
    {
        $rewriter = $this->rewriter;
        if ($rewriter === null || !$rewriter->isEnabled()) {
            return $parsed;
        }

        $rawBody = trim((string) ($parsed['bodyTextRaw'] ?? $parsed['bodyText'] ?? ''));
        if ($rawBody === '') {
            return $parsed;
        }

        try {
            $officialTitle = (string) ($parsed['titleRaw'] ?? $parsed['title'] ?? 'قانون');
            $rewritten = $rewriter->rewrite($officialTitle, $rawBody);
            $simpleTitle = $rewriter->extractTitle($rewritten, $officialTitle) ?? $officialTitle;
            $parsed['titleRaw'] = $officialTitle;
            $parsed['title'] = $simpleTitle;
            $parsed['bodyTextRaw'] = $rawBody;
            $parsed['bodyText'] = $rewritten;
            $parsed['summary'] = $rewriter->extractSummary($rewritten) ?? $parsed['summary'];
            $parsed['textRewrittenAt'] = date('Y-m-d H:i:s');
        } catch (Throwable $e) {
            error_log('[Parlink] Law AI rewrite failed for source ' . ($parsed['sourceId'] ?? '?') . ': ' . $e->getMessage());
        }

        return $parsed;
    }

    private function clean(?string $value): ?string
    {
        if ($value === null) {
            return null;
        }
        $value = trim(preg_replace('/\s+/u', ' ', $value) ?? $value);
        return $value === '' ? null : $value;
    }

    private function pause(int $delayMs): void
    {
        if ($delayMs > 0) {
            usleep($delayMs * 1000);
        }
    }

    private function result(array $stats): array
    {
        return [
            'pagesScanned' => $stats['pagesScanned'],
            'lawsFound' => $stats['lawsFound'],
            'lawsSaved' => $stats['lawsSaved'],
            'aiRewrittenCount' => $stats['aiRewrittenCount'] ?? 0,
            'startSourceId' => $stats['startSourceId'] ?? null,
            'endSourceId' => $stats['endSourceId'] ?? null,
        ];
    }
}
