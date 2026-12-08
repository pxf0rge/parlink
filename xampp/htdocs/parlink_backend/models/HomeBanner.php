<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

final class HomeBanner
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function active(): array
    {
        $stmt = $this->db->query(
            'SELECT id, title, description, cta_text AS ctaText, icon, image_url AS imageUrl, link_route AS linkRoute, sort_order AS sortOrder
             FROM home_banners
             WHERE is_active = 1
               AND (starts_at IS NULL OR starts_at <= NOW())
               AND (ends_at IS NULL OR ends_at >= NOW())
             ORDER BY sort_order ASC, id ASC'
        );
        return $stmt->fetchAll();
    }
}
