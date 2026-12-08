<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

/**
 * حوزه‌های تخصصی نمایندگان + فضای کار هر نماینده.
 */
final class RepDomain
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function listAll(): array
    {
        return $this->db
            ->query('SELECT * FROM rep_domains ORDER BY sort_order, id')
            ->fetchAll();
    }

    public function findByKey(string $key): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT * FROM rep_domains WHERE domain_key = :key LIMIT 1'
        );
        $stmt->execute(['key' => $key]);
        $row = $stmt->fetch();
        return $row === false ? null : $row;
    }

    public function findById(int $id): ?array
    {
        $stmt = $this->db->prepare('SELECT * FROM rep_domains WHERE id = :id LIMIT 1');
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch();
        return $row === false ? null : $row;
    }

    /** فضای کار نماینده را می‌سازد (اگر وجود نداشته باشد) و برمی‌گرداند. */
    public function ensureWorkspace(int $userId): array
    {
        $stmt = $this->db->prepare(
            'SELECT w.*, d.label AS domain_label, d.domain_key
             FROM representative_workspace w
             LEFT JOIN rep_domains d ON d.id = w.domain_id
             WHERE w.user_id = :user_id LIMIT 1'
        );
        $stmt->execute(['user_id' => $userId]);
        $row = $stmt->fetch();
        if ($row !== false) {
            return $row;
        }
        $this->db->prepare(
            'INSERT INTO representative_workspace (user_id) VALUES (:user_id)'
        )->execute(['user_id' => $userId]);
        $stmt->execute(['user_id' => $userId]);
        $row = $stmt->fetch();
        return $row === false ? [] : $row;
    }

    public function setDomain(int $userId, ?int $domainId): void
    {
        $this->ensureWorkspace($userId);
        $stmt = $this->db->prepare(
            'UPDATE representative_workspace SET domain_id = :domain_id WHERE user_id = :user_id'
        );
        $stmt->execute(['domain_id' => $domainId, 'user_id' => $userId]);
    }

    public function setPublicIntro(int $userId, string $intro): void
    {
        $this->ensureWorkspace($userId);
        $stmt = $this->db->prepare(
            'UPDATE representative_workspace SET public_intro = :intro WHERE user_id = :user_id'
        );
        $stmt->execute(['intro' => $intro, 'user_id' => $userId]);
    }

    /**
     * به‌روزرسانی فیلدهای پروفایل صفحه عمومی.
     * @param array<string, mixed> $fields keys: office_hours, commission_label, interest_tags, cover_url, public_intro
     */
    public function updateWorkspaceProfile(int $userId, array $fields): void
    {
        $this->ensureWorkspace($userId);
        $allowed = [
            'office_hours',
            'commission_label',
            'interest_tags',
            'cover_url',
            'public_intro',
        ];
        $sets = [];
        $params = ['user_id' => $userId];
        foreach ($allowed as $col) {
            if (array_key_exists($col, $fields)) {
                $sets[] = "{$col} = :{$col}";
                $params[$col] = $fields[$col];
            }
        }
        if ($sets === []) {
            return;
        }
        $sql = 'UPDATE representative_workspace SET ' . implode(', ', $sets) . ' WHERE user_id = :user_id';
        $this->db->prepare($sql)->execute($params);
    }
}
