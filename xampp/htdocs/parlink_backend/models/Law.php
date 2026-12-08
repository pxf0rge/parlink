<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

final class Law
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function upsert(array $row): int
    {
        $officialTitle = (string) ($row['titleRaw'] ?? $row['title'] ?? '');
        $displayTitle = (string) ($row['title'] ?? $officialTitle);

        $sql = 'INSERT INTO laws (
                    source_id, title, title_raw, subject, approval_date_jalali, approval_date_gregorian,
                    announcement_date_jalali, announcement_number, gazette_number,
                    approving_authority, status, summary, body_text, body_text_raw,
                    text_rewritten_at, source_url, print_url, scraped_at
                ) VALUES (
                    :source_id, :title, :title_raw, :subject, :approval_date_jalali, :approval_date_gregorian,
                    :announcement_date_jalali, :announcement_number, :gazette_number,
                    :approving_authority, :status, :summary, :body_text, :body_text_raw,
                    :text_rewritten_at, :source_url, :print_url, :scraped_at
                )
                ON DUPLICATE KEY UPDATE
                    subject = VALUES(subject),
                    approval_date_jalali = VALUES(approval_date_jalali),
                    approval_date_gregorian = VALUES(approval_date_gregorian),
                    announcement_date_jalali = VALUES(announcement_date_jalali),
                    announcement_number = VALUES(announcement_number),
                    gazette_number = VALUES(gazette_number),
                    approving_authority = VALUES(approving_authority),
                    status = VALUES(status),
                    -- Keep AI-rewritten title/body; refresh official raw fields on re-scrape.
                    title_raw = COALESCE(VALUES(title_raw), title_raw),
                    title = IF(text_rewritten_at IS NULL, VALUES(title), title),
                    body_text_raw = COALESCE(VALUES(body_text_raw), body_text_raw),
                    summary = IF(text_rewritten_at IS NULL, VALUES(summary), summary),
                    body_text = IF(text_rewritten_at IS NULL, VALUES(body_text), body_text),
                    text_rewritten_at = IF(text_rewritten_at IS NULL, VALUES(text_rewritten_at), text_rewritten_at),
                    source_url = VALUES(source_url),
                    print_url = VALUES(print_url),
                    scraped_at = VALUES(scraped_at)';

        $stmt = $this->db->prepare($sql);
        $stmt->execute([
            'source_id' => $row['sourceId'],
            'title' => $displayTitle,
            'title_raw' => $officialTitle !== '' ? $officialTitle : null,
            'subject' => $row['subject'],
            'approval_date_jalali' => $row['approvalDateJalali'],
            'approval_date_gregorian' => $row['approvalDateGregorian'],
            'announcement_date_jalali' => $row['announcementDateJalali'],
            'announcement_number' => $row['announcementNumber'],
            'gazette_number' => $row['gazetteNumber'],
            'approving_authority' => $row['approvingAuthority'],
            'status' => $row['status'],
            'summary' => $row['summary'],
            'body_text' => $row['bodyText'],
            'body_text_raw' => $row['bodyTextRaw'] ?? null,
            'text_rewritten_at' => $row['textRewrittenAt'] ?? null,
            'source_url' => $row['sourceUrl'],
            'print_url' => $row['printUrl'],
            'scraped_at' => $row['scrapedAt'],
        ]);

        $existing = $this->findBySourceId((string) $row['sourceId']);
        return (int) ($existing['id'] ?? $this->db->lastInsertId());
    }

    public function paginate(string $minJalali, int $page, int $perPage, ?string $query = null): array
    {
        $where = 'approval_date_jalali IS NOT NULL AND approval_date_jalali >= :min_jalali';
        $params = ['min_jalali' => $minJalali];
        if ($query !== null && trim($query) !== '') {
            $like = '%' . trim($query) . '%';
            $where .= ' AND (title LIKE :q1 OR title_raw LIKE :q2 OR subject LIKE :q3 OR summary LIKE :q4)';
            $params['q1'] = $like;
            $params['q2'] = $like;
            $params['q3'] = $like;
            $params['q4'] = $like;
        }

        $countStmt = $this->db->prepare("SELECT COUNT(*) FROM laws WHERE $where");
        $countStmt->execute($params);
        $total = (int) $countStmt->fetchColumn();

        $offset = max(0, ($page - 1) * $perPage);
        $sql = "SELECT id, source_id AS sourceId, title, title_raw AS titleRaw, subject,
                       approval_date_jalali AS approvalDateJalali,
                       approval_date_gregorian AS approvalDateGregorian,
                       announcement_date_jalali AS announcementDateJalali,
                       announcement_number AS announcementNumber,
                       gazette_number AS gazetteNumber,
                       approving_authority AS approvingAuthority,
                       status, summary,
                       text_rewritten_at AS textRewrittenAt,
                       source_url AS sourceUrl, print_url AS printUrl
                FROM laws
                WHERE $where
                ORDER BY approval_date_jalali DESC, id DESC
                LIMIT :limit OFFSET :offset";
        $stmt = $this->db->prepare($sql);
        foreach ($params as $key => $value) {
            $stmt->bindValue($key, $value);
        }
        $stmt->bindValue('limit', $perPage, PDO::PARAM_INT);
        $stmt->bindValue('offset', $offset, PDO::PARAM_INT);
        $stmt->execute();

        return [
            'items' => $stmt->fetchAll(),
            'total' => $total,
            'page' => $page,
            'perPage' => $perPage,
        ];
    }

    /**
     * جست‌وجوی جداگانه برای هر کلمهٔ کلیدی در عنوان، موضوع، خلاصه و متن قوانین و تجمیع نتایج یکتا.
     *
     * @param list<string> $tokens
     * @return list<array<string, mixed>>
     */
    public function searchForChat(array $tokens, string $phrase, int $limit = 6): array
    {
        $terms = [];
        foreach (array_slice($tokens, 0, 6) as $token) {
            $t = trim($token);
            if ($t !== '' && !in_array($t, $terms, true)) {
                $terms[] = $t;
            }
        }
        if ($terms === [] && trim($phrase) !== '') {
            $terms[] = trim($phrase);
        }
        if ($terms === []) {
            return [];
        }

        $cols = 'id, title, title_raw AS titleRaw, subject, summary, status,
                 approval_date_jalali AS approvalDateJalali,
                 announcement_number AS announcementNumber,
                 gazette_number AS gazetteNumber,
                 approving_authority AS approvingAuthority,
                 text_rewritten_at AS textRewrittenAt,
                 source_url AS sourceUrl,
                 LEFT(COALESCE(body_text, ""), 1500) AS bodyText';

        $metaStmt = $this->db->prepare(
            "SELECT $cols FROM laws
             WHERE title LIKE ? OR title_raw LIKE ? OR subject LIKE ? OR summary LIKE ?
             LIMIT 25"
        );
        $bodyStmt = $this->db->prepare(
            "SELECT $cols FROM laws
             WHERE body_text LIKE ?
             LIMIT 15"
        );

        $byId = [];
        foreach ($terms as $term) {
            $like = '%' . $term . '%';
            $metaStmt->execute([$like, $like, $like, $like]);
            $metaRows = $metaStmt->fetchAll() ?: [];
            foreach ($metaRows as $row) {
                $byId[(int) $row['id']] = $row;
            }

            if (count($metaRows) < 10) {
                $bodyStmt->execute([$like]);
                $bodyRows = $bodyStmt->fetchAll() ?: [];
                foreach ($bodyRows as $row) {
                    $id = (int) $row['id'];
                    if (!isset($byId[$id])) {
                        $byId[$id] = $row;
                    }
                }
            }
        }

        return array_values($byId);
    }

    /**
     * همهٔ قوانین برای جست‌وجوی محلی (چت‌بات قوانین). فقط ستون‌های سبک.
     *
     * @return list<array<string, mixed>>
     */
    public function allForSearch(): array
    {
        $stmt = $this->db->query(
            'SELECT id, title, title_raw AS titleRaw, subject, summary, status,
                    approval_date_jalali AS approvalDateJalali,
                    text_rewritten_at AS textRewrittenAt,
                    source_url AS sourceUrl
             FROM laws'
        );
        return $stmt->fetchAll() ?: [];
    }

    public function findById(int $id): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT id, source_id AS sourceId, title, title_raw AS titleRaw, subject,
                    approval_date_jalali AS approvalDateJalali,
                    approval_date_gregorian AS approvalDateGregorian,
                    announcement_date_jalali AS announcementDateJalali,
                    announcement_number AS announcementNumber,
                    gazette_number AS gazetteNumber,
                    approving_authority AS approvingAuthority,
                    status, summary,
                    body_text AS bodyText,
                    body_text_raw AS bodyTextRaw,
                    text_rewritten_at AS textRewrittenAt,
                    source_url AS sourceUrl, print_url AS printUrl, scraped_at AS scrapedAt
             FROM laws WHERE id = :id LIMIT 1'
        );
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch();
        return $row === false ? null : $row;
    }

    public function findBySourceId(string $sourceId): ?array
    {
        $stmt = $this->db->prepare('SELECT id FROM laws WHERE source_id = :source_id LIMIT 1');
        $stmt->execute(['source_id' => $sourceId]);
        $row = $stmt->fetch();
        return $row === false ? null : $row;
    }

    /** @return list<array<string, mixed>> */
    public function findPendingRewrite(int $limit = 1): array
    {
        $stmt = $this->db->prepare(
            'SELECT id, source_id AS sourceId,
                    title,
                    title_raw AS titleRaw,
                    body_text AS bodyText,
                    body_text_raw AS bodyTextRaw
             FROM laws
             WHERE text_rewritten_at IS NULL
               AND body_text IS NOT NULL
               AND TRIM(body_text) <> \'\'
             ORDER BY id ASC
             LIMIT :limit'
        );
        $stmt->bindValue('limit', max(1, $limit), PDO::PARAM_INT);
        $stmt->execute();
        return $stmt->fetchAll() ?: [];
    }

    public function countPendingRewrite(): int
    {
        $stmt = $this->db->query(
            'SELECT COUNT(*) FROM laws
             WHERE text_rewritten_at IS NULL
               AND body_text IS NOT NULL
               AND TRIM(body_text) <> \'\''
        );
        return (int) $stmt->fetchColumn();
    }

    public function getMaxSourceId(): int
    {
        $stmt = $this->db->query('SELECT COALESCE(MAX(CAST(source_id AS UNSIGNED)), 0) FROM laws');
        return (int) $stmt->fetchColumn();
    }

    public function countAll(): int
    {
        $stmt = $this->db->query('SELECT COUNT(*) FROM laws');
        return (int) $stmt->fetchColumn();
    }

    public function saveRewritten(int $id, array $row): void
    {
        $stmt = $this->db->prepare(
            'UPDATE laws
             SET title = :title,
                 title_raw = COALESCE(title_raw, :title_raw),
                 summary = :summary,
                 body_text = :body_text,
                 body_text_raw = COALESCE(body_text_raw, :body_text_raw),
                 text_rewritten_at = :text_rewritten_at
             WHERE id = :id'
        );
        $stmt->execute([
            'id' => $id,
            'title' => $row['title'],
            'title_raw' => $row['titleRaw'],
            'summary' => $row['summary'],
            'body_text' => $row['bodyText'],
            'body_text_raw' => $row['bodyTextRaw'],
            'text_rewritten_at' => $row['textRewrittenAt'],
        ]);
    }
}
