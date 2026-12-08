<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

final class HomeQuickAccess
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function allActive(): array
    {
        $stmt = $this->db->query(
            'SELECT item_key AS itemKey, title, subtitle, icon, route, sort_order AS sortOrder
             FROM home_quick_access
             WHERE is_active = 1
             ORDER BY sort_order ASC, id ASC'
        );
        return $stmt->fetchAll();
    }
}
