<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

final class SharafRole
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function getAll(): array
    {
        $stmt = $this->db->query('SELECT * FROM sharaf_roles WHERE is_active = 1 ORDER BY id ASC');
        return $stmt->fetchAll(PDO::FETCH_ASSOC);
    }

    public function findById(string $id): ?array
    {
        $stmt = $this->db->prepare('SELECT * FROM sharaf_roles WHERE id = :id AND is_active = 1 LIMIT 1');
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);
        return $row ?: null;
    }

    public function exists(string $id): bool
    {
        $stmt = $this->db->prepare('SELECT 1 FROM sharaf_roles WHERE id = :id AND is_active = 1 LIMIT 1');
        $stmt->execute(['id' => $id]);
        return (bool) $stmt->fetchColumn();
    }
}
