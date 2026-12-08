<?php

declare(strict_types=1);

namespace Parlink\Services;

use DOMDocument;
use DOMXPath;
use Parlink\Models\ResearchReport;
use Parlink\Models\ReportSyncRun;
use Parlink\Utils\BrowserFetcher;
use Parlink\Utils\Jalali;
use RuntimeException;
use Throwable;

final class MajlisReportScraper
{
    public function __construct(
        private readonly array $config,
        private readonly ResearchReport $reports,
        private readonly ReportSyncRun $runs,
        private readonly ?ReportTextRewriter $rewriter = null,
    ) {
    }

    public function sync(?int $maxPagesLimit = null): array
    {
        $lockPath = sys_get_temp_dir() . DIRECTORY_SEPARATOR . 'parlink_reports_sync.lock';
        $lock = fopen($lockPath, 'c');
        if ($lock === false || !flock($lock, LOCK_EX | LOCK_NB)) {
            throw new RuntimeException('SYNC_IN_PROGRESS');
        }

        $runId = $this->runs->start();
        $stats = ['pagesScanned' => 0, 'reportsFound' => 0, 'reportsSaved' => 0];

        try {
            $fetcher = new BrowserFetcher($this->config);
            try {
                $result = $this->crawl($fetcher, $stats, $maxPagesLimit);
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

    private function crawl(BrowserFetcher $fetcher, array &$stats, ?int $maxPagesLimit): array
    {
        $base = 'https://rc.majlis.ir';
        $maxPages = $maxPagesLimit ?? (int) ($this->config['reports']['max_pages'] ?? 10);
        $delayMs = (int) ($this->config['reports']['request_delay_ms'] ?? 500);
        $seen = [];

        for ($page = 1; $page <= $maxPages; $page++) {
            $listUrl = "{$base}/fa/report?page={$page}";
            $listHtml = $fetcher->get($listUrl);
            $stats['pagesScanned']++;

            $items = $this->extractListItems($listHtml);
            if (empty($items)) {
                break;
            }

            foreach ($items as $item) {
                $sourceId = $item['sourceId'];
                if (isset($seen[$sourceId])) {
                    continue;
                }
                $seen[$sourceId] = true;
                $stats['reportsFound']++;

                $this->pause($delayMs);
                $showUrl = "{$base}/fa/report/show/{$sourceId}";
                try {
                    $showHtml = $fetcher->get($showUrl);
                    $parsed = $this->parseShowPage($sourceId, $base, $showUrl, $showHtml, $item);

                    // Check if AI rewriter is enabled
                    if ($this->rewriter && $this->rewriter->isEnabled()) {
                        try {
                            $aiResult = $this->rewriter->rewrite(
                                $parsed['titleRaw'],
                                $parsed['abstractRaw'] ?? '',
                                $parsed['office'] ?? null,
                                $parsed['reportType'] ?? null
                            );
                            $parsed['title'] = $aiResult['title'];
                            $parsed['summaryAi'] = $aiResult['summary'];
                            $parsed['keyPoints'] = $aiResult['keyPoints'];
                            $parsed['textRewrittenAt'] = date('Y-m-d H:i:s');
                        } catch (Throwable $aiErr) {
                            // If AI rewrite fails for this report, keep raw info and continue
                            error_log("AI Rewrite failed for report {$sourceId}: " . $aiErr->getMessage());
                        }
                    }

                    $this->reports->upsert($parsed);
                    $stats['reportsSaved']++;
                } catch (Throwable $e) {
                    error_log("Failed to parse report {$sourceId}: " . $e->getMessage());
                }
            }
        }

        return $stats;
    }

    private function extractListItems(string $html): array
    {
        $items = [];
        preg_match_all('#href="([^"]*/report/show/(\d+)[^"]*)"#i', $html, $matches, PREG_SET_ORDER);
        $seen = [];

        foreach ($matches as $m) {
            $url = $m[1];
            $sourceId = $m[2];
            if (isset($seen[$sourceId])) {
                continue;
            }
            $seen[$sourceId] = true;
            $items[] = [
                'sourceId' => $sourceId,
                'url' => $url,
            ];
        }

        return $items;
    }

    private function parseShowPage(
        string $sourceId,
        string $base,
        string $sourceUrl,
        string $html,
        array $listItem
    ): array {
        $dom = new DOMDocument();
        @$dom->loadHTML('<?xml encoding="utf-8" ?>' . $html);
        $xpath = new DOMXPath($dom);

        // 1. Title
        $title = '';
        $h1Nodes = $xpath->query('//h1');
        if ($h1Nodes->length > 0) {
            $title = trim($h1Nodes->item(0)->textContent);
        }
        if ($title === '') {
            $titleNodes = $xpath->query('//title');
            if ($titleNodes->length > 0) {
                $rawTitle = trim($titleNodes->item(0)->textContent);
                $title = trim(preg_replace('/^مرکز پژوهش\s*ها\s*[\-\–]\s*/u', '', $rawTitle));
            }
        }

        // 2. Details from detail-report
        $reportType = null;
        $serialNumber = null;
        $publishedJalali = null;
        $year = null;

        $detailNodes = $xpath->query('//div[contains(@class, "detail-report")]');
        if ($detailNodes->length > 0) {
            $detailText = trim($detailNodes->item(0)->textContent);
            $cleanDetail = preg_replace('/\s+/', ' ', $detailText);

            if (preg_match('/نوع\s*(.*?)(?=\s*شماره|\s*$)/u', $cleanDetail, $m)) {
                $reportType = trim($m[1]);
            }
            if (preg_match('/شماره مسلسل\s*([۰-۹0-9]+)/u', $cleanDetail, $m)) {
                $serialNumber = Jalali::toEnglishDigits(trim($m[1]));
            }
            if (preg_match('/تاریخ انتشار\s*([۰-۹0-9\/]+)/u', $cleanDetail, $m)) {
                $publishedJalali = Jalali::normalize(trim($m[1]));
            }
            if (preg_match('/سال\s*([۰-۹0-9]+)/u', $cleanDetail, $m)) {
                $year = (int) Jalali::toEnglishDigits(trim($m[1]));
            }
        }

        // 3. Office (دفاتر)
        $office = null;
        foreach ($xpath->query('//div[contains(., "دفاتر :")]') as $node) {
            $text = trim(preg_replace('/\s+/', ' ', $node->textContent));
            if (preg_match('/دفاتر\s*:\s*(.*?)(?=\s*اشتراک|\s*$)/u', $text, $m)) {
                $extracted = trim($m[1]);
                if ($extracted !== '') {
                    $office = $extracted;
                    break;
                }
            }
        }

        // 4. Abstract / Content
        $abstract = '';
        $contentNodes = $xpath->query('//div[contains(@class, "content") and contains(@class, "persian-num")]');
        if ($contentNodes->length > 0) {
            $abstract = trim($contentNodes->item(0)->textContent);
        } else {
            // fallback
            $contentFallback = $xpath->query('//div[contains(@class, "content")]');
            if ($contentFallback->length > 0) {
                $abstract = trim($contentFallback->item(0)->textContent);
            }
        }

        // 5. PDF Download Link
        $pdfUrl = "{$base}/fa/report/download/{$sourceId}";

        // 6. Authors
        $authors = [];
        foreach ($xpath->query('//div[contains(text(), "آقای") or contains(text(), "خانم")]') as $aNode) {
            $aText = trim(preg_replace('/\s+/', ' ', $aNode->textContent));
            if ($aText !== '' && (str_contains($aText, 'آقای') || str_contains($aText, 'خانم'))) {
                $parts = preg_split('/(?=(آقای|خانم))/u', $aText, -1, PREG_SPLIT_NO_EMPTY);
                foreach ($parts as $p) {
                    $name = trim($p);
                    if ($name !== '' && mb_strlen($name) < 40 && !in_array($name, $authors, true)) {
                        $authors[] = $name;
                    }
                }
            }
        }

        $gregorianDate = $publishedJalali ? Jalali::toGregorianDate($publishedJalali) : null;

        return [
            'sourceId' => $sourceId,
            'serialNumber' => $serialNumber,
            'title' => $title,
            'titleRaw' => $title,
            'office' => $office,
            'reportType' => $reportType,
            'year' => $year,
            'publishedDateJalali' => $publishedJalali,
            'publishedDateGregorian' => $gregorianDate,
            'abstractRaw' => $abstract !== '' ? $abstract : null,
            'summaryAi' => null,
            'keyPoints' => null,
            'authors' => !empty($authors) ? $authors : null,
            'topics' => null,
            'pdfUrl' => $pdfUrl,
            'sourceUrl' => $sourceUrl,
            'sourceName' => 'مرکز پژوهش‌های مجلس شورای اسلامی',
            'scrapedAt' => date('Y-m-d H:i:s'),
        ];
    }

    private function pause(int $delayMs): void
    {
        if ($delayMs <= 0) {
            return;
        }
        usleep($delayMs * 1000);
    }
}
