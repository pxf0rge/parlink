<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

final class SharafPortfolioWork
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function getByUser(int $userId, string $viewer = 'owner'): array
    {
        $sql = 'SELECT * FROM sharaf_portfolio_works WHERE user_id = :user_id';
        if ($viewer === 'rep') {
            $sql .= ' AND audience IN ("all", "rep")';
        } elseif ($viewer === 'peer') {
            $sql .= ' AND audience IN ("all", "peer")';
        }
        $sql .= ' ORDER BY created_at DESC';

        $stmt = $this->db->prepare($sql);
        $stmt->execute(['user_id' => $userId]);
        return $stmt->fetchAll(PDO::FETCH_ASSOC);
    }

    public function create(int $userId, array $data): int
    {
        $stmt = $this->db->prepare(
            'INSERT INTO sharaf_portfolio_works (
                user_id, title, work_type, summary, result, role_contribution, url, audience
            ) VALUES (
                :user_id, :title, :work_type, :summary, :result, :role_contribution, :url, :audience
            )'
        );
        $stmt->execute([
            'user_id' => $userId,
            'title' => (string) $data['title'],
            'work_type' => (string) ($data['work_type'] ?? 'پروژه'),
            'summary' => (string) ($data['summary'] ?? ''),
            'result' => (string) ($data['result'] ?? ''),
            'role_contribution' => (string) ($data['role_contribution'] ?? ''),
            'url' => $data['url'] ?? null,
            'audience' => $data['audience'] ?? 'all',
        ]);
        return (int) $this->db->lastInsertId();
    }

    public function delete(int $id, int $userId): bool
    {
        $stmt = $this->db->prepare('DELETE FROM sharaf_portfolio_works WHERE id = :id AND user_id = :user_id');
        return $stmt->execute(['id' => $id, 'user_id' => $userId]);
    }
}
