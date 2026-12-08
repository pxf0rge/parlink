<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

/**
 * موضوعات پرتکرار بین نمایندگان — چالش‌هایی که مردم زیاد با آن‌ها مراجعه می‌کنند.
 */
final class RepHotTopic
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function create(array $data): int
    {
        $stmt = $this->db->prepare(
            'INSERT INTO rep_hot_topics
                (raised_by_rep_id, title, description, domain, citizen_inquiries)
             VALUES
                (:raised_by_rep_id, :title, :description, :domain, :citizen_inquiries)'
        );
        $stmt->execute([
            'raised_by_rep_id' => $data['raisedByRepId'] ?? null,
            'title' => $data['title'],
            'description' => $data['description'] ?? null,
            'domain' => $data['domain'] ?? null,
            'citizen_inquiries' => (int) ($data['citizenInquiries'] ?? 0),
        ]);
        return (int) $this->db->lastInsertId();
    }

    public function listAll(int $limit = 60): array
    {
        $stmt = $this->db->prepare(
            'SELECT t.*, u.first_name AS rep_first_name, u.last_name AS rep_last_name
             FROM rep_hot_topics t
             LEFT JOIN users u ON u.id = t.raised_by_rep_id
             ORDER BY t.confirm_count DESC, t.citizen_inquiries DESC, t.id DESC
             LIMIT :limit'
        );
        $stmt->bindValue('limit', $limit, PDO::PARAM_INT);
        $stmt->execute();
        return $stmt->fetchAll();
    }

    public function findById(int $id): ?array
    {
        $stmt = $this->db->prepare('SELECT * FROM rep_hot_topics WHERE id = :id LIMIT 1');
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch();
        return $row === false ? null : $row;
    }

    /** تأیید موضوع توسط نماینده دیگر — هر نماینده فقط یک‌بار. */
    public function confirm(int $topicId, int $repUserId): bool
    {
        $stmt = $this->db->prepare(
            'SELECT id FROM rep_hot_topic_confirmations WHERE topic_id = :topic_id AND rep_user_id = :rep_user_id LIMIT 1'
        );
        $stmt->execute(['topic_id' => $topicId, 'rep_user_id' => $repUserId]);
        if ($stmt->fetch() !== false) {
            return false;
        }

        $insert = $this->db->prepare(
            'INSERT INTO rep_hot_topic_confirmations (topic_id, rep_user_id) VALUES (:topic_id, :rep_user_id)'
        );
        $insert->execute(['topic_id' => $topicId, 'rep_user_id' => $repUserId]);

        $this->db->prepare(
            'UPDATE rep_hot_topics SET confirm_count = confirm_count + 1 WHERE id = :id'
        )->execute(['id' => $topicId]);
        return true;
    }

    public function updateStatus(int $id, string $status): void
    {
        $stmt = $this->db->prepare('UPDATE rep_hot_topics SET status = :status WHERE id = :id');
        $stmt->execute(['status' => $status, 'id' => $id]);
    }
}
