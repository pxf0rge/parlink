<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

final class RewardOffer
{
    public function __construct(private readonly PDO $db)
    {
    }

    /** @return list<array<string,mixed>> */
    public function listAll(): array
    {
        $stmt = $this->db->query(
            'SELECT * FROM reward_offers ORDER BY featured DESC, sort_order ASC, id ASC'
        );
        return $stmt->fetchAll() ?: [];
    }

    public function findById(string $id): ?array
    {
        $stmt = $this->db->prepare('SELECT * FROM reward_offers WHERE id = :id LIMIT 1');
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch();
        return $row === false ? null : $row;
    }

    public function createRedemption(int $userId, string $offerId, int $pointsSpent, string $code): int
    {
        $stmt = $this->db->prepare(
            'INSERT INTO reward_redemptions (user_id, offer_id, points_spent, redemption_code, status)
             VALUES (:uid, :oid, :pts, :code, \'issued\')'
        );
        $stmt->execute([
            'uid' => $userId,
            'oid' => $offerId,
            'pts' => $pointsSpent,
            'code' => $code,
        ]);
        return (int) $this->db->lastInsertId();
    }

    /** @return list<array<string,mixed>> */
    public function listRedemptions(int $userId, int $limit = 20): array
    {
        $limit = max(1, min(50, $limit));
        $stmt = $this->db->prepare(
            'SELECT r.*, o.title AS offer_title, o.partner_label
             FROM reward_redemptions r
             INNER JOIN reward_offers o ON o.id = r.offer_id
             WHERE r.user_id = :uid
             ORDER BY r.id DESC
             LIMIT ' . $limit
        );
        $stmt->execute(['uid' => $userId]);
        return $stmt->fetchAll() ?: [];
    }

    public function upsertOffer(array $data): void
    {
        $stmt = $this->db->prepare(
            'INSERT INTO reward_offers (id, title, description, partner_label, category, points_cost, available, featured, sort_order)
             VALUES (:id, :title, :description, :partner_label, :category, :points_cost, :available, :featured, :sort_order)
             ON DUPLICATE KEY UPDATE
             title = VALUES(title),
             description = VALUES(description),
             partner_label = VALUES(partner_label),
             category = VALUES(category),
             points_cost = VALUES(points_cost),
             available = VALUES(available),
             featured = VALUES(featured),
             sort_order = VALUES(sort_order)'
        );
        $stmt->execute([
            'id' => $data['id'],
            'title' => $data['title'],
            'description' => $data['description'] ?? '',
            'partner_label' => $data['partner_label'] ?? '',
            'category' => $data['category'] ?? 'general',
            'points_cost' => (int) $data['points_cost'],
            'available' => (int) ($data['available'] ?? 1),
            'featured' => (int) ($data['featured'] ?? 0),
            'sort_order' => (int) ($data['sort_order'] ?? 0),
        ]);
    }

    public function toggleAvailable(string $id, int $available): void
    {
        $stmt = $this->db->prepare('UPDATE reward_offers SET available = :av WHERE id = :id');
        $stmt->execute(['av' => $available, 'id' => $id]);
    }
}

