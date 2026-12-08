<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

final class City
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function allActive(): array
    {
        $stmt = $this->db->query(
            'SELECT c.id, c.name, c.province_id AS provinceId, p.name AS province,
                    c.electoral_district AS electoralDistrict
             FROM cities c
             INNER JOIN provinces p ON p.id = c.province_id
             WHERE c.is_active = 1 AND p.is_active = 1
             ORDER BY p.name ASC, c.name ASC'
        );
        return $stmt->fetchAll();
    }

    public function byProvinceId(int $provinceId): array
    {
        $stmt = $this->db->prepare(
            'SELECT c.id, c.name, c.province_id AS provinceId, p.name AS province,
                    c.electoral_district AS electoralDistrict
             FROM cities c
             INNER JOIN provinces p ON p.id = c.province_id
             WHERE c.is_active = 1 AND p.is_active = 1 AND c.province_id = :province_id
             ORDER BY c.name ASC'
        );
        $stmt->execute(['province_id' => $provinceId]);
        return $stmt->fetchAll();
    }

    public function findById(int $id): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT c.*, p.name AS province_name
             FROM cities c
             INNER JOIN provinces p ON p.id = c.province_id
             WHERE c.id = :id AND c.is_active = 1 AND p.is_active = 1
             LIMIT 1'
        );
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch();
        return $row ?: null;
    }
}
