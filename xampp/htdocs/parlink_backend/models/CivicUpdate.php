<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

final class CivicUpdate
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function forUser(?int $cityId, ?string $electoralDistrict, int $limit = 20): array
    {
        $sql = 'SELECT id, update_type AS updateType, topic_key AS topicKey, title, description,
                       action_text AS actionText, source, external_url AS externalUrl,
                       city_id AS cityId, electoral_district AS electoralDistrict,
                       published_at AS publishedAt
                FROM civic_updates
                WHERE is_active = 1
                  AND (
                    (city_id IS NULL AND (electoral_district IS NULL OR electoral_district = \'\'))
                    OR city_id = :city_id
                    OR electoral_district = :electoral_district
                  )
                ORDER BY published_at DESC
                LIMIT :limit';

        $stmt = $this->db->prepare($sql);
        $stmt->bindValue('city_id', $cityId ?? 0, PDO::PARAM_INT);
        $stmt->bindValue('electoral_district', $electoralDistrict ?? '', PDO::PARAM_STR);
        $stmt->bindValue('limit', $limit, PDO::PARAM_INT);
        $stmt->execute();

        return $stmt->fetchAll();
    }
}
