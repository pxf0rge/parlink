<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

/** آرا و مواضع ثبت‌شده روی صفحه عمومی نماینده. */
final class RepVoteStance
{
    public function __construct(private readonly PDO $db)
    {
    }

    /** @param array<string, mixed> $data */
    public function create(array $data): int
    {
        $stmt = $this->db->prepare(
            'INSERT INTO rep_votes_stances
                (rep_user_id, entry_type, title, body, vote_result, stage_label,
                 source_label, source_url, action_label, published_at)
             VALUES
                (:rep_user_id, :entry_type, :title, :body, :vote_result, :stage_label,
                 :source_label, :source_url, :action_label, :published_at)'
        );
        $stmt->execute([
            'rep_user_id' => $data['repUserId'],
            'entry_type' => $data['entryType'] ?? 'vote',
            'title' => $data['title'],
            'body' => $data['body'] ?? null,
            'vote_result' => $data['voteResult'] ?? null,
            'stage_label' => $data['stageLabel'] ?? null,
            'source_label' => $data['sourceLabel'] ?? null,
            'source_url' => $data['sourceUrl'] ?? null,
            'action_label' => $data['actionLabel'] ?? null,
            'published_at' => $data['publishedAt'] ?? date('Y-m-d H:i:s'),
        ]);
        return (int) $this->db->lastInsertId();
    }

    public function findById(int $id): ?array
    {
        $stmt = $this->db->prepare('SELECT * FROM rep_votes_stances WHERE id = :id LIMIT 1');
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch();
        return $row === false ? null : $row;
    }

    /**
     * @return list<array<string, mixed>>
     */
    public function listForRep(
        int $repUserId,
        ?string $type = null,
        ?string $query = null,
        int $limit = 80,
    ): array {
        $sql = 'SELECT * FROM rep_votes_stances WHERE rep_user_id = :rid';
        $params = ['rid' => $repUserId];
        if ($type !== null && in_array($type, ['vote', 'stance'], true)) {
            $sql .= ' AND entry_type = :etype';
            $params['etype'] = $type;
        }
        if ($query !== null && trim($query) !== '') {
            $sql .= ' AND (title LIKE :q OR body LIKE :q OR source_label LIKE :q)';
            $params['q'] = '%' . trim($query) . '%';
        }
        $sql .= ' ORDER BY COALESCE(published_at, created_at) DESC, id DESC LIMIT :limit';
        $stmt = $this->db->prepare($sql);
        foreach ($params as $k => $v) {
            $stmt->bindValue($k, $v);
        }
        $stmt->bindValue('limit', $limit, PDO::PARAM_INT);
        $stmt->execute();
        return $stmt->fetchAll() ?: [];
    }

    /** @param array<string, mixed> $fields */
    public function update(int $id, array $fields): void
    {
        $allowed = [
            'entry_type', 'title', 'body', 'vote_result', 'stage_label',
            'source_label', 'source_url', 'action_label', 'published_at',
        ];
        $sets = [];
        $params = ['id' => $id];
        foreach ($allowed as $col) {
            if (array_key_exists($col, $fields)) {
                $sets[] = "{$col} = :{$col}";
                $params[$col] = $fields[$col];
            }
        }
        if ($sets === []) {
            return;
        }
        $sql = 'UPDATE rep_votes_stances SET ' . implode(', ', $sets) . ' WHERE id = :id';
        $this->db->prepare($sql)->execute($params);
    }

    public function delete(int $id): void
    {
        $this->db->prepare('DELETE FROM rep_votes_stances WHERE id = :id')->execute(['id' => $id]);
    }
}
