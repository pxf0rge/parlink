<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

/**
 * اخبار هر حوزه تخصصی — اتصال نماینده به بانک خبری حوزه خودش.
 */
final class FieldNews
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function listByDomain(int $domainId, int $limit = 30): array
    {
        $stmt = $this->db->prepare(
            'SELECT * FROM field_news WHERE domain_id = :domain_id
             ORDER BY published_at DESC, id DESC LIMIT :limit'
        );
        $stmt->bindValue('domain_id', $domainId, PDO::PARAM_INT);
        $stmt->bindValue('limit', $limit, PDO::PARAM_INT);
        $stmt->execute();
        return $stmt->fetchAll();
    }

    public function create(array $data): int
    {
        $stmt = $this->db->prepare(
            'INSERT INTO field_news (domain_id, title, summary, source_name, published_at)
             VALUES (:domain_id, :title, :summary, :source_name, :published_at)'
        );
        $stmt->execute([
            'domain_id' => $data['domainId'],
            'title' => $data['title'],
            'summary' => $data['summary'] ?? null,
            'source_name' => $data['sourceName'] ?? null,
            'published_at' => $data['publishedAt'] ?? null,
        ]);
        return (int) $this->db->lastInsertId();
    }
}
