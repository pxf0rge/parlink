<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

final class Representative
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function upsert(array $row): int
    {
        $sql = 'INSERT INTO representatives (
                    source_id, period_no, full_name, first_name, last_name,
                    province_name, province_id, electoral_district, constituency_label,
                    photo_url, photo_source_url, source_url, scraped_at
                ) VALUES (
                    :source_id, :period_no, :full_name, :first_name, :last_name,
                    :province_name, :province_id, :electoral_district, :constituency_label,
                    :photo_url, :photo_source_url, :source_url, :scraped_at
                )
                ON DUPLICATE KEY UPDATE
                    full_name = VALUES(full_name),
                    first_name = VALUES(first_name),
                    last_name = VALUES(last_name),
                    province_name = VALUES(province_name),
                    province_id = VALUES(province_id),
                    electoral_district = VALUES(electoral_district),
                    constituency_label = VALUES(constituency_label),
                    photo_url = COALESCE(VALUES(photo_url), photo_url),
                    photo_source_url = VALUES(photo_source_url),
                    source_url = VALUES(source_url),
                    scraped_at = VALUES(scraped_at)';

        $stmt = $this->db->prepare($sql);
        $stmt->execute([
            'source_id' => $row['sourceId'],
            'period_no' => $row['periodNo'],
            'full_name' => $row['fullName'],
            'first_name' => $row['firstName'],
            'last_name' => $row['lastName'],
            'province_name' => $row['provinceName'],
            'province_id' => $row['provinceId'],
            'electoral_district' => $row['electoralDistrict'],
            'constituency_label' => $row['constituencyLabel'],
            'photo_url' => $row['photoUrl'],
            'photo_source_url' => $row['photoSourceUrl'],
            'source_url' => $row['sourceUrl'],
            'scraped_at' => $row['scrapedAt'],
        ]);

        $existing = $this->findBySourceId((string) $row['sourceId'], (int) $row['periodNo']);
        return (int) ($existing['id'] ?? $this->db->lastInsertId());
    }

    public function findBySourceId(string $sourceId, int $periodNo): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT * FROM representatives WHERE source_id = :source_id AND period_no = :period_no LIMIT 1'
        );
        $stmt->execute(['source_id' => $sourceId, 'period_no' => $periodNo]);
        $row = $stmt->fetch();
        return $row ? $this->map($row) : null;
    }

    public function findById(int $id): ?array
    {
        $stmt = $this->db->prepare('SELECT * FROM representatives WHERE id = :id LIMIT 1');
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch();
        return $row ? $this->map($row) : null;
    }

    public function paginate(int $periodNo, int $page, int $perPage, ?string $query = null, ?string $province = null): array
    {
        $where = ['period_no = :period_no'];
        $params = ['period_no' => $periodNo];

        if ($query !== null && trim($query) !== '') {
            $where[] = '(full_name LIKE :q OR electoral_district LIKE :q OR province_name LIKE :q)';
            $params['q'] = '%' . trim($query) . '%';
        }
        if ($province !== null && trim($province) !== '') {
            $where[] = 'province_name = :province';
            $params['province'] = trim($province);
        }

        $whereSql = implode(' AND ', $where);
        $countStmt = $this->db->prepare("SELECT COUNT(*) FROM representatives WHERE {$whereSql}");
        $countStmt->execute($params);
        $total = (int) $countStmt->fetchColumn();

        $offset = max(0, ($page - 1) * $perPage);
        $stmt = $this->db->prepare(
            "SELECT * FROM representatives
             WHERE {$whereSql}
             ORDER BY province_name ASC, full_name ASC
             LIMIT {$perPage} OFFSET {$offset}"
        );
        $stmt->execute($params);
        $items = array_map([$this, 'map'], $stmt->fetchAll());

        return [
            'items' => $items,
            'page' => $page,
            'perPage' => $perPage,
            'total' => $total,
            'totalPages' => $perPage > 0 ? (int) ceil($total / $perPage) : 0,
        ];
    }

    public function findProvinceIdByName(?string $name): ?int
    {
        if ($name === null || trim($name) === '') {
            return null;
        }
        $normalized = $this->normalizeProvinceName(trim($name));
        if ($normalized === null) {
            return null;
        }
        $stmt = $this->db->prepare(
            'SELECT id FROM provinces WHERE name = :name AND is_active = 1 LIMIT 1'
        );
        $stmt->execute(['name' => $normalized]);
        $id = $stmt->fetchColumn();
        return $id !== false ? (int) $id : null;
    }

    private function normalizeProvinceName(string $name): ?string
    {
        $aliases = [
            'چهار محال بختیاری' => 'چهارمحال و بختیاری',
            'چهار محال و بختیاری' => 'چهارمحال و بختیاری',
            'کهگیلویه و بویر احمد' => 'کهگیلویه و بویراحمد',
            'کهگیلویه وبویراحمد' => 'کهگیلویه و بویراحمد',
        ];
        if (isset($aliases[$name])) {
            return $aliases[$name];
        }
        // Religious minority seats are not a geographic province.
        if (str_contains($name, 'اقلیت')) {
            return null;
        }
        return $name;
    }

    private function map(array $row): array
    {
        return [
            'id' => (int) $row['id'],
            'sourceId' => (string) $row['source_id'],
            'periodNo' => (int) $row['period_no'],
            'fullName' => (string) $row['full_name'],
            'firstName' => $row['first_name'] ?? null,
            'lastName' => $row['last_name'] ?? null,
            'provinceName' => $row['province_name'] ?? null,
            'provinceId' => isset($row['province_id']) ? (int) $row['province_id'] : null,
            'electoralDistrict' => $row['electoral_district'] ?? null,
            'constituencyLabel' => $row['constituency_label'] ?? null,
            'photoUrl' => $row['photo_url'] ?? null,
            'photoSourceUrl' => $row['photo_source_url'] ?? null,
            'sourceUrl' => (string) $row['source_url'],
            'scrapedAt' => $row['scraped_at'] ?? null,
        ];
    }
}
