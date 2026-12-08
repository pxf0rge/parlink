<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

final class NetworkPoll
{
    public function __construct(private readonly PDO $db)
    {
    }

    /** @param list<string> $options */
    public function create(string $question, array $options): int
    {
        $this->db->beginTransaction();
        try {
            $stmt = $this->db->prepare('INSERT INTO network_polls (question) VALUES (:question)');
            $stmt->execute(['question' => $question]);
            $pollId = (int) $this->db->lastInsertId();

            $opt = $this->db->prepare(
                'INSERT INTO network_poll_options (poll_id, label, sort_order)
                 VALUES (:poll_id, :label, :sort_order)'
            );
            foreach (array_values($options) as $index => $label) {
                $opt->execute([
                    'poll_id' => $pollId,
                    'label' => $label,
                    'sort_order' => $index,
                ]);
            }
            $this->db->commit();
            return $pollId;
        } catch (\Throwable $e) {
            $this->db->rollBack();
            throw $e;
        }
    }

    public function findById(int $pollId): ?array
    {
        $stmt = $this->db->prepare('SELECT id, question FROM network_polls WHERE id = :id LIMIT 1');
        $stmt->execute(['id' => $pollId]);
        $row = $stmt->fetch();
        return $row === false ? null : $row;
    }

    /** @return list<array<string, mixed>> */
    public function options(int $pollId): array
    {
        $stmt = $this->db->prepare(
            'SELECT id, label, sort_order AS sortOrder
             FROM network_poll_options
             WHERE poll_id = :poll_id
             ORDER BY sort_order ASC, id ASC'
        );
        $stmt->execute(['poll_id' => $pollId]);
        return $stmt->fetchAll() ?: [];
    }

    public function vote(int $pollId, int $optionId, int $userId): void
    {
        $check = $this->db->prepare(
            'SELECT id FROM network_poll_options WHERE id = :id AND poll_id = :poll_id LIMIT 1'
        );
        $check->execute(['id' => $optionId, 'poll_id' => $pollId]);
        if ($check->fetch() === false) {
            throw new \RuntimeException('POLL_OPTION_NOT_FOUND');
        }

        $stmt = $this->db->prepare(
            'INSERT INTO network_poll_votes (poll_id, option_id, user_id)
             VALUES (:poll_id, :option_id, :user_id)
             ON DUPLICATE KEY UPDATE option_id = VALUES(option_id)'
        );
        $stmt->execute([
            'poll_id' => $pollId,
            'option_id' => $optionId,
            'user_id' => $userId,
        ]);
    }

    /** @return array{options:list<array{id:int,label:string,voteCount:int}>,totalVotes:int,myOptionId:?int} */
    public function summary(int $pollId, int $viewerId): array
    {
        $options = $this->options($pollId);
        $countsStmt = $this->db->prepare(
            'SELECT option_id, COUNT(*) AS cnt
             FROM network_poll_votes
             WHERE poll_id = :poll_id
             GROUP BY option_id'
        );
        $countsStmt->execute(['poll_id' => $pollId]);
        $countMap = [];
        foreach ($countsStmt->fetchAll() ?: [] as $row) {
            $countMap[(int) $row['option_id']] = (int) $row['cnt'];
        }

        $mine = $this->db->prepare(
            'SELECT option_id FROM network_poll_votes
             WHERE poll_id = :poll_id AND user_id = :user_id LIMIT 1'
        );
        $mine->execute(['poll_id' => $pollId, 'user_id' => $viewerId]);
        $myOption = $mine->fetchColumn();

        $presented = [];
        $total = 0;
        foreach ($options as $option) {
            $votes = $countMap[(int) $option['id']] ?? 0;
            $total += $votes;
            $presented[] = [
                'id' => (int) $option['id'],
                'label' => (string) $option['label'],
                'voteCount' => $votes,
            ];
        }

        return [
            'options' => $presented,
            'totalVotes' => $total,
            'myOptionId' => $myOption === false || $myOption === null ? null : (int) $myOption,
        ];
    }
}
