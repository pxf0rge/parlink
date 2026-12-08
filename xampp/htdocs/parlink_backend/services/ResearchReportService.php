<?php

declare(strict_types=1);

namespace Parlink\Services;

use Parlink\Models\ResearchReport;
use RuntimeException;

final class ResearchReportService
{
    public function __construct(
        private readonly array $config,
        private readonly ResearchReport $reports,
        private readonly MajlisReportScraper $scraper,
    ) {
    }

    public function list(
        int $page = 1,
        int $perPage = 20,
        ?string $query = null,
        ?string $office = null,
        ?string $reportType = null,
        ?int $year = null
    ): array {
        $page = max(1, $page);
        $perPage = min(50, max(1, $perPage));
        $result = $this->reports->paginate($page, $perPage, $query, $office, $reportType, $year);
        $result['items'] = array_map([$this, 'presentListItem'], $result['items']);
        return $result;
    }

    public function show(int $id): array
    {
        $report = $this->reports->findById($id);
        if ($report === null) {
            throw new RuntimeException('REPORT_NOT_FOUND');
        }
        return ['report' => $this->presentDetail($report)];
    }

    public function sync(?int $maxPages = null): array
    {
        return $this->scraper->sync($maxPages);
    }

    public function getFilters(): array
    {
        return [
            'offices' => $this->reports->getOffices(),
            'reportTypes' => $this->reports->getReportTypes(),
        ];
    }

    public function analytics(?int $year = null, ?string $office = null): array
    {
        return $this->reports->getFrequencyAnalytics($year, $office);
    }

    private function presentListItem(array $row): array
    {
        $isRewritten = !empty($row['textRewrittenAt']);
        return [
            'id' => (int) $row['id'],
            'sourceId' => (string) ($row['sourceId'] ?? $row['source_id']),
            'serialNumber' => $row['serialNumber'] ?? $row['serial_number'] ?? null,
            'title' => (string) $row['title'],
            'titleRaw' => $row['titleRaw'] ?? $row['title_raw'] ?? null,
            'office' => $row['office'] ?? null,
            'reportType' => $row['reportType'] ?? $row['report_type'] ?? null,
            'year' => isset($row['year']) ? (int) $row['year'] : null,
            'publishedDateJalali' => $row['publishedDateJalali'] ?? $row['published_date_jalali'] ?? null,
            'summary' => $row['summaryAi'] ?? $row['summary_ai'] ?? mb_substr($row['abstractRaw'] ?? $row['abstract_raw'] ?? '', 0, 150),
            'keyPoints' => $row['keyPoints'] ?? (isset($row['key_points_json']) ? json_decode($row['key_points_json'], true) : []),
            'authors' => $row['authors'] ?? (isset($row['authors_json']) ? json_decode($row['authors_json'], true) : []),
            'pdfUrl' => $row['pdfUrl'] ?? $row['pdf_url'] ?? null,
            'sourceUrl' => $row['sourceUrl'] ?? $row['source_url'] ?? null,
            'sourceName' => $row['sourceName'] ?? $row['source_name'] ?? 'مرکز پژوهش‌های مجلس شورای اسلامی',
            'isRewritten' => $isRewritten,
        ];
    }

    private function presentDetail(array $row): array
    {
        $isRewritten = !empty($row['text_rewritten_at']);
        $keyPoints = !empty($row['key_points_json']) ? json_decode($row['key_points_json'], true) : [];
        $authors = !empty($row['authors_json']) ? json_decode($row['authors_json'], true) : [];
        $topics = !empty($row['topics_json']) ? json_decode($row['topics_json'], true) : [];

        return [
            'id' => (int) $row['id'],
            'sourceId' => (string) $row['source_id'],
            'serialNumber' => $row['serial_number'],
            'title' => (string) $row['title'],
            'titleRaw' => $row['title_raw'],
            'office' => $row['office'],
            'reportType' => $row['report_type'],
            'year' => isset($row['year']) ? (int) $row['year'] : null,
            'publishedDateJalali' => $row['published_date_jalali'],
            'publishedDateGregorian' => $row['published_date_gregorian'],
            'abstract' => $row['abstract_raw'],
            'summaryAi' => $row['summary_ai'],
            'keyPoints' => $keyPoints,
            'authors' => $authors,
            'topics' => $topics,
            'pdfUrl' => $row['pdf_url'],
            'sourceUrl' => $row['source_url'],
            'sourceName' => $row['source_name'],
            'isRewritten' => $isRewritten,
            'createdAt' => $row['created_at'],
        ];
    }
}
