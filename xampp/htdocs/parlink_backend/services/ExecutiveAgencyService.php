<?php

declare(strict_types=1);

namespace Parlink\Services;

use PDO;
use RuntimeException;

final class ExecutiveAgencyService
{
    public function __construct(private readonly PDO $db)
    {
    }

    /** @return list<array<string, mixed>> */
    public function list(array $q = []): array
    {
        $search = trim((string) ($q['q'] ?? ''));
        $category = trim((string) ($q['category'] ?? ''));
        $where = ['is_active = 1'];
        $params = [];
        if ($search !== '') {
            $where[] = '(name LIKE :s OR short_name LIKE :s2 OR description LIKE :s3 OR address LIKE :s4)';
            $like = '%' . $search . '%';
            $params['s'] = $like;
            $params['s2'] = $like;
            $params['s3'] = $like;
            $params['s4'] = $like;
        }
        if ($category !== '') {
            $where[] = 'category = :category';
            $params['category'] = $category;
        }
        $sqlWhere = implode(' AND ', $where);
        $stmt = $this->db->prepare(
            "SELECT * FROM executive_agencies
             WHERE {$sqlWhere}
             ORDER BY sort_order ASC, name ASC"
        );
        $stmt->execute($params);
        return array_map([$this, 'serializeAgency'], $stmt->fetchAll() ?: []);
    }

    /** @return array<string, mixed> */
    public function get(int $id, ?int $viewerUserId = null): array
    {
        $stmt = $this->db->prepare(
            'SELECT * FROM executive_agencies WHERE id = :id AND is_active = 1 LIMIT 1'
        );
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch();
        if (!$row) {
            throw new RuntimeException('AGENCY_NOT_FOUND');
        }
        $agency = $this->serializeAgency($row);
        $agency['messages'] = $this->messagesForAgency($id, $viewerUserId);
        return $agency;
    }

    /**
     * @return list<array<string, mixed>>
     */
    public function messagesForAgency(int $agencyId, ?int $viewerUserId = null): array
    {
        $stmt = $this->db->prepare(
            'SELECT m.id, m.body, m.created_at, m.sender_user_id,
                    u.first_name, u.last_name, u.role
             FROM executive_agency_messages m
             INNER JOIN users u ON u.id = m.sender_user_id
             WHERE m.agency_id = :aid
             ORDER BY m.id ASC
             LIMIT 200'
        );
        $stmt->execute(['aid' => $agencyId]);
        $out = [];
        foreach ($stmt->fetchAll() ?: [] as $row) {
            $out[] = [
                'id' => (int) $row['id'],
                'body' => (string) $row['body'],
                'createdAt' => (string) $row['created_at'],
                'fromMe' => $viewerUserId !== null && (int) $row['sender_user_id'] === $viewerUserId,
                'senderName' => trim(($row['first_name'] ?? '') . ' ' . ($row['last_name'] ?? '')),
                'senderRole' => (string) ($row['role'] ?? ''),
            ];
        }
        return $out;
    }

    /** @return array<string, mixed> */
    public function postMessage(int $userId, int $agencyId, array $input): array
    {
        $this->ensureRepRole($userId);
        $agency = $this->get($agencyId, $userId);
        $body = trim((string) ($input['body'] ?? $input['text'] ?? ''));
        if ($body === '' || mb_strlen($body) > 4000) {
            throw new RuntimeException('VALIDATION');
        }
        $stmt = $this->db->prepare(
            'INSERT INTO executive_agency_messages (agency_id, sender_user_id, body)
             VALUES (:agency_id, :sender_user_id, :body)'
        );
        $stmt->execute([
            'agency_id' => $agencyId,
            'sender_user_id' => $userId,
            'body' => $body,
        ]);
        $msgId = (int) $this->db->lastInsertId();
        return [
            'message' => [
                'id' => $msgId,
                'body' => $body,
                'createdAt' => date('Y-m-d H:i:s'),
                'fromMe' => true,
                'senderName' => '',
                'senderRole' => '',
            ],
            'agency' => $this->get($agencyId, $userId),
        ];
    }

    private function ensureRepRole(int $userId): void
    {
        $stmt = $this->db->prepare(
            'SELECT role FROM users WHERE id = :id AND deleted_at IS NULL AND is_active = 1 LIMIT 1'
        );
        $stmt->execute(['id' => $userId]);
        $role = (string) ($stmt->fetchColumn() ?: '');
        if (!in_array($role, ['representative', 'office_chief', 'admin'], true)) {
            throw new RuntimeException('FORBIDDEN');
        }
    }

    /** @param array<string, mixed> $row */
    private function serializeAgency(array $row): array
    {
        return [
            'id' => (int) $row['id'],
            'name' => (string) $row['name'],
            'shortName' => $row['short_name'] ?? null,
            'category' => (string) ($row['category'] ?? 'ministry'),
            'description' => $row['description'] ?? null,
            'phone' => $row['phone'] ?? null,
            'email' => $row['email'] ?? null,
            'website' => $row['website'] ?? null,
            'address' => $row['address'] ?? null,
            'province' => $row['province'] ?? null,
            'contactPerson' => $row['contact_person'] ?? null,
        ];
    }
}
