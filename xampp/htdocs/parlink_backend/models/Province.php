<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

final class Province
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function allActive(): array
    {
        $stmt = $this->db->query(
            'SELECT id, name, slug, tel_prefix AS telPrefix
             FROM provinces
             WHERE is_active = 1
             ORDER BY name ASC'
        );
        return $stmt->fetchAll();
    }

    public function findById(int $id): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT * FROM provinces WHERE id = :id AND is_active = 1 LIMIT 1'
        );
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch();
        return $row ?: null;
    }

    public function findByName(string $name): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT * FROM provinces WHERE (name = :name OR slug = :slug) AND is_active = 1 LIMIT 1'
        );
        $stmt->execute(['name' => $name, 'slug' => $name]);
        $row = $stmt->fetch();
        return $row ?: null;
    }
}

