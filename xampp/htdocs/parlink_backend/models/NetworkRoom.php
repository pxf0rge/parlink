<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

final class NetworkRoom
{
    public const AUDIENCE_CITIZEN = 'citizen';
    public const AUDIENCE_REPRESENTATIVE = 'representative';

    public function __construct(private readonly PDO $db)
    {
    }

    public function findByProvinceId(int $provinceId, string $audience = self::AUDIENCE_CITIZEN): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT r.id, r.province_id AS provinceId, r.audience, r.title, p.name AS provinceName
             FROM network_rooms r
             INNER JOIN provinces p ON p.id = r.province_id
             WHERE r.province_id = :province_id AND r.audience = :audience
             LIMIT 1'
        );
        $stmt->execute([
            'province_id' => $provinceId,
            'audience' => $audience,
        ]);
        $row = $stmt->fetch();
        return $row === false ? null : $row;
    }

    public function findById(int $id): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT r.id, r.province_id AS provinceId, r.audience, r.title, p.name AS provinceName
             FROM network_rooms r
             INNER JOIN provinces p ON p.id = r.province_id
             WHERE r.id = :id
             LIMIT 1'
        );
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch();
        return $row === false ? null : $row;
    }

    public function create(int $provinceId, string $title, string $audience = self::AUDIENCE_CITIZEN): int
    {
        $stmt = $this->db->prepare(
            'INSERT INTO network_rooms (province_id, audience, title)
             VALUES (:province_id, :audience, :title)'
        );
        $stmt->execute([
            'province_id' => $provinceId,
            'audience' => $audience,
            'title' => $title,
        ]);
        return (int) $this->db->lastInsertId();
    }
}
