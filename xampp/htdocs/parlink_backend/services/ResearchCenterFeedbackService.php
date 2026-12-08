<?php

declare(strict_types=1);

namespace Parlink\Services;

use PDO;
use RuntimeException;

final class ResearchCenterFeedbackService
{
    public function __construct(private readonly PDO $db)
    {
    }

    /** @param array<string, mixed> $input */
    public function create(int $userId, array $input): array
    {
        $this->ensureRepRole($userId);

        $kind = trim((string) ($input['kind'] ?? 'suggestion'));
        if (!in_array($kind, ['suggestion', 'criticism'], true)) {
            throw new RuntimeException('VALIDATION');
        }

        $domain = trim((string) ($input['domainKey'] ?? $input['domain_key'] ?? 'general'));
        if ($domain === '' || mb_strlen($domain) > 40) {
            $domain = 'general';
        }

        $subject = trim((string) ($input['subject'] ?? $input['title'] ?? ''));
        $body = trim((string) ($input['body'] ?? $input['message'] ?? ''));
        if ($subject === '' || mb_strlen($subject) > 200) {
            throw new RuntimeException('VALIDATION');
        }
        if ($body === '' || mb_strlen($body) < 10 || mb_strlen($body) > 5000) {
            throw new RuntimeException('VALIDATION');
        }

        $stmt = $this->db->prepare(
            'INSERT INTO research_center_feedback (user_id, domain_key, kind, subject, body, status)
             VALUES (:uid, :domain, :kind, :subject, :body, \'new\')'
        );
        $stmt->execute([
            'uid' => $userId,
            'domain' => $domain,
            'kind' => $kind,
            'subject' => $subject,
            'body' => $body,
        ]);

        return $this->getById((int) $this->db->lastInsertId());
    }

    /** @return list<array<string, mixed>> */
    public function listMine(int $userId): array
    {
        $stmt = $this->db->prepare(
            'SELECT f.*, u.first_name, u.last_name, u.phone_number
             FROM research_center_feedback f
             INNER JOIN users u ON u.id = f.user_id
             WHERE f.user_id = :uid
             ORDER BY f.id DESC
             LIMIT 100'
        );
        $stmt->execute(['uid' => $userId]);
        return array_map([$this, 'serialize'], $stmt->fetchAll() ?: []);
    }

    /**
     * @param array<string, mixed> $q
     * @return array{items: list<array<string, mixed>>, page: int, perPage: int, total: int, totalPages: int}
     */
    public function listAdmin(array $q = []): array
    {
        $page = max(1, (int) ($q['page'] ?? 1));
        $perPage = min(50, max(1, (int) ($q['perPage'] ?? 20)));
        $status = trim((string) ($q['status'] ?? ''));
        $kind = trim((string) ($q['kind'] ?? ''));
        $search = trim((string) ($q['q'] ?? ''));

        $where = ['1=1'];
        $params = [];
        if ($status !== '' && in_array($status, ['new', 'seen', 'archived'], true)) {
            $where[] = 'f.status = :status';
            $params['status'] = $status;
        }
        if ($kind !== '' && in_array($kind, ['suggestion', 'criticism'], true)) {
            $where[] = 'f.kind = :kind';
            $params['kind'] = $kind;
        }
        if ($search !== '') {
            $where[] = '(f.subject LIKE :s OR f.body LIKE :s2 OR u.first_name LIKE :s3 OR u.last_name LIKE :s4 OR u.phone_number LIKE :s5)';
            $like = '%' . $search . '%';
            $params['s'] = $like;
            $params['s2'] = $like;
            $params['s3'] = $like;
            $params['s4'] = $like;
            $params['s5'] = $like;
        }
        $sqlWhere = implode(' AND ', $where);

        $countStmt = $this->db->prepare(
            "SELECT COUNT(*) FROM research_center_feedback f
             INNER JOIN users u ON u.id = f.user_id
             WHERE {$sqlWhere}"
        );
        $countStmt->execute($params);
        $total = (int) $countStmt->fetchColumn();
        $totalPages = max(1, (int) ceil($total / $perPage));
        $offset = ($page - 1) * $perPage;

        $stmt = $this->db->prepare(
            "SELECT f.*, u.first_name, u.last_name, u.phone_number, u.role
             FROM research_center_feedback f
             INNER JOIN users u ON u.id = f.user_id
             WHERE {$sqlWhere}
             ORDER BY FIELD(f.status, 'new', 'seen', 'archived'), f.id DESC
             LIMIT {$perPage} OFFSET {$offset}"
        );
        $stmt->execute($params);

        return [
            'items' => array_map([$this, 'serialize'], $stmt->fetchAll() ?: []),
            'page' => $page,
            'perPage' => $perPage,
            'total' => $total,
            'totalPages' => $totalPages,
        ];
    }

    /** @param array<string, mixed> $input */
    public function updateStatus(int $id, array $input): array
    {
        $row = $this->getById($id);
        $status = trim((string) ($input['status'] ?? ''));
        if (!in_array($status, ['new', 'seen', 'archived'], true)) {
            throw new RuntimeException('VALIDATION');
        }
        $note = trim((string) ($input['adminNote'] ?? $input['admin_note'] ?? ''));
        if (mb_strlen($note) > 500) {
            throw new RuntimeException('VALIDATION');
        }

        $stmt = $this->db->prepare(
            'UPDATE research_center_feedback
             SET status = :status, admin_note = :note
             WHERE id = :id'
        );
        $stmt->execute([
            'status' => $status,
            'note' => $note !== '' ? $note : ($row['adminNote'] ?? null),
            'id' => $id,
        ]);

        return $this->getById($id);
    }

    /** @return array<string, mixed> */
    public function getById(int $id): array
    {
        $stmt = $this->db->prepare(
            'SELECT f.*, u.first_name, u.last_name, u.phone_number, u.role
             FROM research_center_feedback f
             INNER JOIN users u ON u.id = f.user_id
             WHERE f.id = :id LIMIT 1'
        );
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch();
        if (!$row) {
            throw new RuntimeException('NOT_FOUND');
        }
        return $this->serialize($row);
    }

    private function ensureRepRole(int $userId): void
    {
        $stmt = $this->db->prepare('SELECT role FROM users WHERE id = :id AND deleted_at IS NULL LIMIT 1');
        $stmt->execute(['id' => $userId]);
        $role = (string) ($stmt->fetchColumn() ?: '');
        if (!in_array($role, ['representative', 'office_chief', 'admin'], true)) {
            throw new RuntimeException('FORBIDDEN');
        }
    }

    /** @param array<string, mixed> $row */
    private function serialize(array $row): array
    {
        $kind = (string) $row['kind'];
        $status = (string) $row['status'];
        return [
            'id' => (int) $row['id'],
            'userId' => (int) $row['user_id'],
            'domainKey' => (string) $row['domain_key'],
            'kind' => $kind,
            'kindLabel' => $kind === 'criticism' ? 'انتقاد' : 'پیشنهاد',
            'subject' => (string) $row['subject'],
            'body' => (string) $row['body'],
            'status' => $status,
            'statusLabel' => match ($status) {
                'seen' => 'دیده‌شده',
                'archived' => 'بایگانی',
                default => 'جدید',
            },
            'adminNote' => $row['admin_note'] !== null ? (string) $row['admin_note'] : null,
            'createdAt' => (string) $row['created_at'],
            'authorName' => trim(($row['first_name'] ?? '') . ' ' . ($row['last_name'] ?? '')),
            'authorPhone' => (string) ($row['phone_number'] ?? ''),
            'authorRole' => (string) ($row['role'] ?? ''),
        ];
    }
}
