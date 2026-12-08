<?php

declare(strict_types=1);

namespace Parlink\Services;

use Parlink\Models\Representative;
use PDO;

final class RepresentativeService
{
    public function __construct(
        private readonly array $config,
        private readonly Representative $representatives,
        private readonly MajlisRepresentativeScraper $scraper,
        private readonly PDO $db,
    ) {
    }

    public function list(int $page = 1, int $perPage = 24, ?string $query = null, ?string $province = null): array
    {
        $page = max(1, $page);
        $perPage = min(100, max(1, $perPage));
        $periodNo = (int) ($this->config['representatives']['period_no'] ?? 36);
        $result = $this->representatives->paginate($periodNo, $page, $perPage, $query, $province);
        $result['items'] = array_map([$this, 'present'], $result['items']);
        $result['periodNo'] = $periodNo;
        return $result;
    }

    /**
     * نمایندگانی که در پارلینک اکانت فعال دارند (users.role = representative).
     * برای صفحه «نماینده ام» شهروندان — نه کاتالوگ اسکرپ‌شده مجلس.
     */
    public function listOnParlink(
        int $page = 1,
        int $perPage = 50,
        ?string $query = null,
        ?string $province = null,
        ?int $viewerUserId = null,
    ): array {
        $page = max(1, $page);
        $perPage = min(100, max(1, $perPage));
        $offset = ($page - 1) * $perPage;

        $where = [
            "u.deleted_at IS NULL",
            "u.is_active = 1",
            "u.role = 'representative'",
        ];
        $params = [];

        $q = $query !== null ? trim($query) : '';
        if ($q !== '') {
            $where[] = '(u.first_name LIKE :q OR u.last_name LIKE :q2 OR u.electoral_district LIKE :q3 OR CONCAT(u.first_name, \' \', u.last_name) LIKE :q4)';
            $like = '%' . $q . '%';
            $params['q'] = $like;
            $params['q2'] = $like;
            $params['q3'] = $like;
            $params['q4'] = $like;
        }

        $prov = $province !== null ? trim($province) : '';
        if ($prov !== '') {
            $where[] = 'p.name LIKE :province';
            $params['province'] = '%' . $prov . '%';
        }

        $sqlWhere = implode(' AND ', $where);

        $countStmt = $this->db->prepare(
            "SELECT COUNT(*) FROM users u
             LEFT JOIN cities c ON c.id = u.city_id
             LEFT JOIN provinces p ON p.id = c.province_id
             WHERE {$sqlWhere}"
        );
        $countStmt->execute($params);
        $total = (int) $countStmt->fetchColumn();

        $stmt = $this->db->prepare(
            "SELECT u.id, u.first_name, u.last_name, u.electoral_district, u.avatar_url,
                    c.id AS city_id, c.name AS city_name, p.name AS province_name, c.province_id
             FROM users u
             LEFT JOIN cities c ON c.id = u.city_id
             LEFT JOIN provinces p ON p.id = c.province_id
             WHERE {$sqlWhere}
             ORDER BY u.last_name ASC, u.first_name ASC, u.id ASC
             LIMIT {$perPage} OFFSET {$offset}"
        );
        $stmt->execute($params);
        $rows = $stmt->fetchAll() ?: [];

        $followingMap = [];
        if ($viewerUserId !== null && $viewerUserId > 0 && $rows !== []) {
            $followingMap = $this->followingMapForViewer(
                $viewerUserId,
                array_map(static fn (array $r): int => (int) $r['id'], $rows),
            );
        }

        $items = array_map(
            function (array $row) use ($followingMap): array {
                $item = $this->presentUser($row);
                $uid = (int) ($item['userId'] ?? 0);
                $item['isFollowing'] = $uid > 0 && isset($followingMap[$uid]);
                return $item;
            },
            $rows,
        );

        return [
            'items' => $items,
            'total' => $total,
            'page' => $page,
            'perPage' => $perPage,
            'periodNo' => (int) ($this->config['representatives']['period_no'] ?? 36),
        ];
    }

    public function show(int $id): array
    {
        $row = $this->representatives->findById($id);
        if ($row === null) {
            throw new \RuntimeException('REPRESENTATIVE_NOT_FOUND');
        }
        return ['representative' => $this->present($row)];
    }

    public function sync(): array
    {
        return $this->scraper->sync();
    }

    /** @param array<string,mixed> $row از جدول users */
    private function presentUser(array $row): array
    {
        $first = trim((string) ($row['first_name'] ?? ''));
        $last = trim((string) ($row['last_name'] ?? ''));
        $full = trim($first . ' ' . $last);
        $district = trim((string) ($row['electoral_district'] ?? ''));
        $avatar = $row['avatar_url'] ?? null;

        return [
            'id' => (int) $row['id'],
            'userId' => (int) $row['id'],
            'sourceId' => 'parlink-' . (int) $row['id'],
            'periodNo' => (int) ($this->config['representatives']['period_no'] ?? 36),
            'fullName' => $full !== '' ? $full : 'نماینده پارلینک',
            'firstName' => $first !== '' ? $first : null,
            'lastName' => $last !== '' ? $last : null,
            'provinceName' => $row['province_name'] ?? null,
            'provinceId' => isset($row['province_id']) && $row['province_id'] !== null
                ? (int) $row['province_id']
                : null,
            'cityName' => $row['city_name'] ?? null,
            'cityId' => isset($row['city_id']) && $row['city_id'] !== null
                ? (int) $row['city_id']
                : null,
            'electoralDistrict' => $district !== '' ? $district : null,
            'constituencyLabel' => $district !== '' ? $district : null,
            'photoUrl' => is_string($avatar) && trim($avatar) !== '' ? trim($avatar) : null,
            'sourceUrl' => null,
            'onParlink' => true,
            'isFollowing' => false,
        ];
    }

    /**
     * @param list<int> $repUserIds
     * @return array<int, true>
     */
    private function followingMapForViewer(int $viewerUserId, array $repUserIds): array
    {
        $repUserIds = array_values(array_unique(array_filter(
            $repUserIds,
            static fn (int $id): bool => $id > 0,
        )));
        if ($repUserIds === []) {
            return [];
        }

        $placeholders = implode(',', array_fill(0, count($repUserIds), '?'));
        $stmt = $this->db->prepare(
            "SELECT rep_user_id FROM rep_page_followers
             WHERE user_id = ? AND rep_user_id IN ($placeholders)"
        );
        $stmt->execute([$viewerUserId, ...$repUserIds]);
        $map = [];
        foreach ($stmt->fetchAll(PDO::FETCH_COLUMN) ?: [] as $id) {
            $map[(int) $id] = true;
        }
        return $map;
    }

    private function present(array $row): array
    {
        return [
            'id' => (int) $row['id'],
            'sourceId' => (string) $row['sourceId'],
            'periodNo' => (int) $row['periodNo'],
            'fullName' => (string) $row['fullName'],
            'firstName' => $row['firstName'],
            'lastName' => $row['lastName'],
            'provinceName' => $row['provinceName'],
            'provinceId' => $row['provinceId'],
            'electoralDistrict' => $row['electoralDistrict'],
            'constituencyLabel' => $row['constituencyLabel'],
            'photoUrl' => $this->publicPhotoUrl($row['photoUrl'] ?? null),
            'sourceUrl' => $row['sourceUrl'],
            'onParlink' => false,
        ];
    }

    private function publicPhotoUrl(mixed $stored): ?string
    {
        if (!is_string($stored) || trim($stored) === '') {
            return null;
        }
        $baseUrl = rtrim((string) ($this->config['public']['base_url'] ?? ''), '/');
        if (preg_match('~/uploads/representatives/([^/?#]+)$~', $stored, $m) === 1) {
            // Cache-bust after Cloudflare HTML files were replaced with real images.
            return $baseUrl . '/uploads/representatives/' . $m[1] . '?v=3';
        }
        return $stored;
    }
}
