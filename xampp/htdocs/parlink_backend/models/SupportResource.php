<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

/**
 * منابع حمایتی (اسکان/اقامت + وام و مسائل مالی) — فهرست مرجع برای درخواست خودکار مردم.
 */
final class SupportResource
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function listByCategory(
        string $category,
        ?string $city = null,
        ?string $province = null,
        int $limit = 80,
        ?int $createdByUserId = null,
    ): array {
        $sql = 'SELECT * FROM support_resources WHERE is_active = 1 AND category = :category';
        $params = ['category' => $category];
        if ($city !== null && $city !== '') {
            $sql .= ' AND (city = :city OR city IS NULL OR city = "")';
            $params['city'] = $city;
        }
        if ($province !== null && $province !== '') {
            $sql .= ' AND (province = :province OR province IS NULL OR province = "")';
            $params['province'] = $province;
        }
        if ($createdByUserId !== null && $createdByUserId > 0) {
            $sql .= ' AND created_by_user_id = :created_by';
            $params['created_by'] = $createdByUserId;
        }
        $sql .= ' ORDER BY id DESC LIMIT :limit';

        $stmt = $this->db->prepare($sql);
        foreach ($params as $key => $value) {
            $stmt->bindValue($key, $value);
        }
        $stmt->bindValue('limit', $limit, PDO::PARAM_INT);
        $stmt->execute();
        return $stmt->fetchAll();
    }

    public function findById(int $id): ?array
    {
        $stmt = $this->db->prepare('SELECT * FROM support_resources WHERE id = :id LIMIT 1');
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch();
        return $row === false ? null : $row;
    }

    public function create(array $data): int
    {
        $stmt = $this->db->prepare(
            'INSERT INTO support_resources
                (category, subcategory, title, description, province, city, address, phone,
                 cost_label, capacity, capacity_label, eligibility, source_url, created_by_user_id)
             VALUES
                (:category, :subcategory, :title, :description, :province, :city, :address, :phone,
                 :cost_label, :capacity, :capacity_label, :eligibility, :source_url, :created_by)'
        );
        $stmt->execute([
            'category' => $data['category'],
            'subcategory' => $data['subcategory'] ?? null,
            'title' => $data['title'],
            'description' => $data['description'] ?? null,
            'province' => $data['province'] ?? 'تهران',
            'city' => $data['city'] ?? null,
            'address' => $data['address'] ?? null,
            'phone' => $data['phone'] ?? null,
            'cost_label' => $data['costLabel'] ?? null,
            'capacity' => isset($data['capacity']) ? max(0, (int) $data['capacity']) : null,
            'capacity_label' => $data['capacityLabel'] ?? null,
            'eligibility' => $data['eligibility'] ?? null,
            'source_url' => $data['sourceUrl'] ?? null,
            'created_by' => $data['createdByUserId'] ?? null,
        ]);
        return (int) $this->db->lastInsertId();
    }

    /** ظرفیت فعلی (خالی) یک منبع اسکان — null یعنی ظرفیت ثبت نشده. */
    public function currentCapacity(int $id): ?int
    {
        $stmt = $this->db->prepare('SELECT capacity FROM support_resources WHERE id = :id LIMIT 1');
        $stmt->execute(['id' => $id]);
        $value = $stmt->fetchColumn();
        return $value === false || $value === null ? null : (int) $value;
    }

    /**
     * کاهش ظرفیت خالی — فقط وقتی ظرفیت کافی باشد انجام می‌شود (نگهبان شرطی).
     * @return bool true اگر ظرفیت کم شد؛ false اگر ظرفیت کافی نبود.
     */
    public function decrementCapacity(int $id, int $amount): bool
    {
        if ($amount < 1) {
            return true;
        }
        $stmt = $this->db->prepare(
            'UPDATE support_resources
                SET capacity = GREATEST(0, capacity - :amount)
              WHERE id = :id AND capacity >= :amount_needed'
        );
        $stmt->execute(['amount' => $amount, 'amount_needed' => $amount, 'id' => $id]);
        return $stmt->rowCount() > 0;
    }
}
