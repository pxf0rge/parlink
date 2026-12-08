<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

final class RepPromise
{
    public function __construct(private readonly PDO $db)
    {
    }

    /** @param array<string, mixed> $data */
    public function create(array $data): int
    {
        $stmt = $this->db->prepare(
            'INSERT INTO rep_promises
                (rep_user_id, title, description, category, made_label, due_label,
                 progress, status, updates_json, related_json)
             VALUES
                (:rep_user_id, :title, :description, :category, :made_label, :due_label,
                 :progress, :status, :updates_json, :related_json)'
        );
        $stmt->execute([
            'rep_user_id' => $data['repUserId'],
            'title' => $data['title'],
            'description' => $data['description'],
            'category' => $data['category'] ?? 'عمومی',
            'made_label' => $data['madeLabel'] ?? null,
            'due_label' => $data['dueLabel'] ?? null,
            'progress' => (int) ($data['progress'] ?? 0),
            'status' => $data['status'] ?? 'planned',
            'updates_json' => $data['updatesJson'] ?? null,
            'related_json' => $data['relatedJson'] ?? null,
        ]);
        return (int) $this->db->lastInsertId();
    }

    public function findById(int $id): ?array
    {
        $stmt = $this->db->prepare('SELECT * FROM rep_promises WHERE id = :id LIMIT 1');
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch();
        return $row === false ? null : $row;
    }

    /** @return list<array<string, mixed>> */
    public function listForRep(int $repUserId, int $limit = 100): array
    {
        $stmt = $this->db->prepare(
            'SELECT * FROM rep_promises
             WHERE rep_user_id = :rid
             ORDER BY FIELD(status, "inProgress", "delayed", "planned", "done"), id DESC
             LIMIT :limit'
        );
        $stmt->bindValue('rid', $repUserId, PDO::PARAM_INT);
        $stmt->bindValue('limit', $limit, PDO::PARAM_INT);
        $stmt->execute();
        return $stmt->fetchAll() ?: [];
    }

    /** @param array<string, mixed> $fields */
    public function update(int $id, array $fields): void
    {
        $allowed = [
            'title', 'description', 'category', 'made_label', 'due_label',
            'progress', 'status', 'updates_json', 'related_json',
        ];
        $sets = [];
        $params = ['id' => $id];
        foreach ($allowed as $col) {
            if (array_key_exists($col, $fields)) {
                $sets[] = "$col = :$col";
                $params[$col] = $fields[$col];
            }
        }
        if ($sets === []) {
            return;
        }
        $sql = 'UPDATE rep_promises SET ' . implode(', ', $sets) . ' WHERE id = :id';
        $this->db->prepare($sql)->execute($params);
    }
}
