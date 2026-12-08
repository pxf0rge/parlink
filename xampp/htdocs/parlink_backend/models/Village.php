<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

final class Village
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function byCityId(int $cityId): array
    {
        $stmt = $this->db->prepare(
            'SELECT v.id, v.name, v.city_id AS cityId, v.province_id AS provinceId
             FROM villages v
             WHERE v.is_active = 1 AND v.city_id = :city_id
             ORDER BY v.name ASC'
        );
        $stmt->execute(['city_id' => $cityId]);
        return $stmt->fetchAll();
    }
}
