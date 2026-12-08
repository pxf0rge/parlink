<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

/**
 * کشِ «سرگذشت قانون» تولیدشده با هوش مصنوعی.
 */
final class LawHistoryCache
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function find(int $lawId): ?array
    {
        $stmt = $this->db->prepare('SELECT * FROM law_history_cache WHERE law_id = :law_id LIMIT 1');
        $stmt->execute(['law_id' => $lawId]);
        $row = $stmt->fetch();
        return $row === false ? null : $row;
    }

    public function save(int $lawId, string $summary, array $timeline): void
    {
        $stmt = $this->db->prepare(
            'INSERT INTO law_history_cache (law_id, summary, timeline, generated_at)
             VALUES (:law_id, :summary, :timeline, NOW())
             ON DUPLICATE KEY UPDATE
                summary = VALUES(summary),
                timeline = VALUES(timeline),
                generated_at = NOW()'
        );
        $stmt->execute([
            'law_id' => $lawId,
            'summary' => $summary,
            'timeline' => json_encode($timeline, JSON_UNESCAPED_UNICODE),
        ]);
    }
}
