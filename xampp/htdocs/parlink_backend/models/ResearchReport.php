<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

/**
 * مدل گزارش‌های مرکز پژوهش‌های مجلس شورای اسلامی و موتور تحلیل آماری
 */
final class ResearchReport
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function upsert(array $row): int
    {
        $officialTitle = (string) ($row['titleRaw'] ?? $row['title'] ?? '');
        $displayTitle = (string) ($row['title'] ?? $officialTitle);

        $sql = 'INSERT INTO research_reports (
                    source_id, serial_number, domain_id, title, title_raw, office, report_type,
                    year, published_date_jalali, published_date_gregorian,
                    abstract_raw, summary_ai, key_points_json, authors_json, topics_json,
                    pdf_url, source_url, source_name, text_rewritten_at, scraped_at
                ) VALUES (
                    :source_id, :serial_number, :domain_id, :title, :title_raw, :office, :report_type,
                    :year, :published_date_jalali, :published_date_gregorian,
                    :abstract_raw, :summary_ai, :key_points_json, :authors_json, :topics_json,
                    :pdf_url, :source_url, :source_name, :text_rewritten_at, :scraped_at
                )
                ON DUPLICATE KEY UPDATE
                    serial_number = COALESCE(VALUES(serial_number), serial_number),
                    domain_id = COALESCE(VALUES(domain_id), domain_id),
                    office = COALESCE(VALUES(office), office),
                    report_type = COALESCE(VALUES(report_type), report_type),
                    year = COALESCE(VALUES(year), year),
                    published_date_jalali = COALESCE(VALUES(published_date_jalali), published_date_jalali),
                    published_date_gregorian = COALESCE(VALUES(published_date_gregorian), published_date_gregorian),
                    abstract_raw = COALESCE(VALUES(abstract_raw), abstract_raw),
                    authors_json = COALESCE(VALUES(authors_json), authors_json),
                    topics_json = COALESCE(VALUES(topics_json), topics_json),
                    pdf_url = COALESCE(VALUES(pdf_url), pdf_url),
                    source_url = VALUES(source_url),
                    title_raw = COALESCE(VALUES(title_raw), title_raw),
                    title = IF(text_rewritten_at IS NULL, VALUES(title), title),
                    summary_ai = IF(text_rewritten_at IS NULL, VALUES(summary_ai), summary_ai),
                    key_points_json = IF(text_rewritten_at IS NULL, VALUES(key_points_json), key_points_json),
                    text_rewritten_at = IF(text_rewritten_at IS NULL, VALUES(text_rewritten_at), text_rewritten_at),
                    scraped_at = VALUES(scraped_at)';

        $stmt = $this->db->prepare($sql);
        $stmt->execute([
            'source_id' => (string) $row['sourceId'],
            'serial_number' => $row['serialNumber'] ?? null,
            'domain_id' => $row['domainId'] ?? null,
            'title' => $displayTitle,
            'title_raw' => $officialTitle !== '' ? $officialTitle : null,
            'office' => $row['office'] ?? null,
            'report_type' => $row['reportType'] ?? null,
            'year' => isset($row['year']) ? (int) $row['year'] : null,
            'published_date_jalali' => $row['publishedDateJalali'] ?? null,
            'published_date_gregorian' => $row['publishedDateGregorian'] ?? null,
            'abstract_raw' => $row['abstractRaw'] ?? null,
            'summary_ai' => $row['summaryAi'] ?? null,
            'key_points_json' => isset($row['keyPoints']) ? json_encode($row['keyPoints'], JSON_UNESCAPED_UNICODE) : null,
            'authors_json' => isset($row['authors']) ? json_encode($row['authors'], JSON_UNESCAPED_UNICODE) : null,
            'topics_json' => isset($row['topics']) ? json_encode($row['topics'], JSON_UNESCAPED_UNICODE) : null,
            'pdf_url' => $row['pdfUrl'] ?? null,
            'source_url' => $row['sourceUrl'] ?? ('https://rc.majlis.ir/fa/report/show/' . $row['sourceId']),
            'source_name' => $row['sourceName'] ?? 'مرکز پژوهش‌های مجلس شورای اسلامی',
            'text_rewritten_at' => $row['textRewrittenAt'] ?? null,
            'scraped_at' => $row['scrapedAt'] ?? date('Y-m-d H:i:s'),
        ]);

        $existing = $this->findBySourceId((string) $row['sourceId']);
        return (int) ($existing['id'] ?? $this->db->lastInsertId());
    }

    public function findById(int $id): ?array
    {
        $stmt = $this->db->prepare('SELECT * FROM research_reports WHERE id = :id LIMIT 1');
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);
        return $row ?: null;
    }

    public function findBySourceId(string $sourceId): ?array
    {
        $stmt = $this->db->prepare('SELECT * FROM research_reports WHERE source_id = :source_id LIMIT 1');
        $stmt->execute(['source_id' => $sourceId]);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);
        return $row ?: null;
    }

    /** @return list<array<string,mixed>> */
    public function listByDomain(int $domainId): array
    {
        $stmt = $this->db->prepare(
            "SELECT id, domain_id, title,
                    COALESCE(summary_ai, abstract_raw, '') AS summary,
                    source_name,
                    COALESCE(serial_number, report_type, source_name) AS document_label,
                    COALESCE(published_date_jalali, DATE_FORMAT(scraped_at, '%Y-%m-%d')) AS published_at
             FROM research_reports
             WHERE domain_id = :domain_id
             ORDER BY id DESC
             LIMIT 30"
        );
        $stmt->execute(['domain_id' => $domainId]);
        return $stmt->fetchAll(PDO::FETCH_ASSOC) ?: [];
    }

    public function paginate(
        int $page = 1,
        int $perPage = 20,
        ?string $query = null,
        ?string $office = null,
        ?string $reportType = null,
        ?int $year = null
    ): array {
        $where = ['1=1'];
        $params = [];

        if ($query !== null && trim($query) !== '') {
            $like = '%' . trim($query) . '%';
            $where[] = '(title LIKE :q1 OR title_raw LIKE :q2 OR abstract_raw LIKE :q3 OR summary_ai LIKE :q4 OR serial_number LIKE :q5)';
            $params['q1'] = $like;
            $params['q2'] = $like;
            $params['q3'] = $like;
            $params['q4'] = $like;
            $params['q5'] = $like;
        }

        if ($office !== null && trim($office) !== '') {
            $where[] = 'office = :office';
            $params['office'] = trim($office);
        }

        if ($reportType !== null && trim($reportType) !== '') {
            $where[] = 'report_type = :report_type';
            $params['report_type'] = trim($reportType);
        }

        if ($year !== null && $year > 0) {
            $where[] = 'year = :year';
            $params['year'] = $year;
        }

        $whereSql = implode(' AND ', $where);

        $countStmt = $this->db->prepare("SELECT COUNT(*) FROM research_reports WHERE $whereSql");
        $countStmt->execute($params);
        $total = (int) $countStmt->fetchColumn();

        $offset = max(0, ($page - 1) * $perPage);
        $sql = "SELECT id, source_id AS sourceId, serial_number AS serialNumber, title, title_raw AS titleRaw,
                       office, report_type AS reportType, year,
                       published_date_jalali AS publishedDateJalali,
                       published_date_gregorian AS publishedDateGregorian,
                       summary_ai AS summaryAi,
                       abstract_raw AS abstractRaw,
                       key_points_json AS keyPointsJson,
                       authors_json AS authorsJson,
                       topics_json AS topicsJson,
                       pdf_url AS pdfUrl,
                       source_url AS sourceUrl,
                       source_name AS sourceName,
                       text_rewritten_at AS textRewrittenAt,
                       created_at AS createdAt
                FROM research_reports
                WHERE $whereSql
                ORDER BY published_date_jalali DESC, id DESC
                LIMIT :limit OFFSET :offset";

        $stmt = $this->db->prepare($sql);
        foreach ($params as $k => $v) {
            $stmt->bindValue($k, $v);
        }
        $stmt->bindValue('limit', $perPage, PDO::PARAM_INT);
        $stmt->bindValue('offset', $offset, PDO::PARAM_INT);
        $stmt->execute();

        $items = $stmt->fetchAll(PDO::FETCH_ASSOC);
        foreach ($items as &$item) {
            if (!empty($item['keyPointsJson'])) {
                $item['keyPoints'] = json_decode($item['keyPointsJson'], true);
            }
            if (!empty($item['authorsJson'])) {
                $item['authors'] = json_decode($item['authorsJson'], true);
            }
            if (!empty($item['topicsJson'])) {
                $item['topics'] = json_decode($item['topicsJson'], true);
            }
        }

        return [
            'items' => $items,
            'total' => $total,
            'page' => $page,
            'perPage' => $perPage,
            'totalPages' => (int) ceil($total / max(1, $perPage)),
        ];
    }

    public function getOffices(): array
    {
        $stmt = $this->db->query(
            'SELECT office, COUNT(*) as count FROM research_reports
             WHERE office IS NOT NULL AND office != ""
             GROUP BY office ORDER BY count DESC'
        );
        return $stmt->fetchAll(PDO::FETCH_ASSOC);
    }

    public function getReportTypes(): array
    {
        $stmt = $this->db->query(
            'SELECT report_type, COUNT(*) as count FROM research_reports
             WHERE report_type IS NOT NULL AND report_type != ""
             GROUP BY report_type ORDER BY count DESC'
        );
        return $stmt->fetchAll(PDO::FETCH_ASSOC);
    }

    /**
     * موتور تحلیل آماری و فراوانی گزارش‌ها (Frequency Analytics Engine)
     */
    public function getFrequencyAnalytics(?int $year = null, ?string $office = null): array
    {
        $where = ['1=1'];
        $params = [];

        if ($year !== null && $year > 0) {
            $where[] = 'year = :year';
            $params['year'] = $year;
        }

        if ($office !== null && trim($office) !== '') {
            $where[] = 'office = :office';
            $params['office'] = trim($office);
        }

        $whereSql = implode(' AND ', $where);

        // ۱. تعداد کل
        $countStmt = $this->db->prepare("SELECT COUNT(*) FROM research_reports WHERE $whereSql");
        $countStmt->execute($params);
        $totalReports = (int) $countStmt->fetchColumn();

        // ۲. فراوانی بر اساس دفاتر پژوهشی
        $officeSql = "SELECT COALESCE(office, 'نامشخص') AS label, COUNT(*) AS count
                      FROM research_reports
                      WHERE $whereSql
                      GROUP BY office
                      ORDER BY count DESC";
        $officeStmt = $this->db->prepare($officeSql);
        $officeStmt->execute($params);
        $byOfficeRaw = $officeStmt->fetchAll(PDO::FETCH_ASSOC);

        $byOffice = [];
        foreach ($byOfficeRaw as $row) {
            $cnt = (int) $row['count'];
            $pct = $totalReports > 0 ? round(($cnt / $totalReports) * 100, 1) : 0;
            $byOffice[] = [
                'label' => $row['label'],
                'count' => $cnt,
                'percentage' => $pct,
            ];
        }

        // ۳. فراوانی بر اساس نوع گزارش (تقنینی، نظارتی، راهبردی)
        $typeSql = "SELECT COALESCE(report_type, 'نامشخص') AS label, COUNT(*) AS count
                    FROM research_reports
                    WHERE $whereSql
                    GROUP BY report_type
                    ORDER BY count DESC";
        $typeStmt = $this->db->prepare($typeSql);
        $typeStmt->execute($params);
        $byTypeRaw = $typeStmt->fetchAll(PDO::FETCH_ASSOC);

        $byType = [];
        foreach ($byTypeRaw as $row) {
            $cnt = (int) $row['count'];
            $pct = $totalReports > 0 ? round(($cnt / $totalReports) * 100, 1) : 0;
            $byType[] = [
                'label' => $row['label'],
                'count' => $cnt,
                'percentage' => $pct,
            ];
        }

        // ۴. روند زمانی (سری زمانی بر اساس ماه‌های شمسی / سال‌ها)
        $timeSql = "SELECT SUBSTRING(published_date_jalali, 1, 7) AS period, COUNT(*) AS count
                    FROM research_reports
                    WHERE $whereSql AND published_date_jalali IS NOT NULL
                    GROUP BY period
                    ORDER BY period ASC";
        $timeStmt = $this->db->prepare($timeSql);
        $timeStmt->execute($params);
        $byTimeline = $timeStmt->fetchAll(PDO::FETCH_ASSOC);

        // ۵. سال‌های دارای گزارش
        $yearsStmt = $this->db->query("SELECT DISTINCT year FROM research_reports WHERE year IS NOT NULL ORDER BY year DESC");
        $availableYears = array_map('intval', $yearsStmt->fetchAll(PDO::FETCH_COLUMN));

        // ۶. آخرین گزارش‌های منتشرشده
        $recentStmt = $this->db->prepare(
            "SELECT id, source_id AS sourceId, title, office, report_type AS reportType,
                    published_date_jalali AS publishedDateJalali, pdf_url AS pdfUrl
             FROM research_reports
             WHERE $whereSql
             ORDER BY published_date_jalali DESC, id DESC
             LIMIT 5"
        );
        $recentStmt->execute($params);
        $recentReports = $recentStmt->fetchAll(PDO::FETCH_ASSOC);

        // ۷. خلاصه KPI
        $kpi = [
            'totalReports' => $totalReports,
            'activeOfficesCount' => count($byOffice),
            'topOffice' => $byOffice[0]['label'] ?? 'نامشخص',
            'topOfficeCount' => $byOffice[0]['count'] ?? 0,
            'topReportType' => $byType[0]['label'] ?? 'نامشخص',
        ];

        return [
            'kpi' => $kpi,
            'byOffice' => $byOffice,
            'byReportType' => $byType,
            'byTimeline' => $byTimeline,
            'availableYears' => $availableYears,
            'recentReports' => $recentReports,
        ];
    }

    public function updateAiSummary(int $id, string $title, string $summary, ?array $keyPoints = null): void
    {
        $stmt = $this->db->prepare(
            'UPDATE research_reports
             SET title = :title, summary_ai = :summary_ai, key_points_json = :key_points_json, text_rewritten_at = NOW()
             WHERE id = :id'
        );
        $stmt->execute([
            'id' => $id,
            'title' => $title,
            'summary_ai' => $summary,
            'key_points_json' => $keyPoints ? json_encode($keyPoints, JSON_UNESCAPED_UNICODE) : null,
        ]);
    }
}
