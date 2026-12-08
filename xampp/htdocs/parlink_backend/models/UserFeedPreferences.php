<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

final class UserFeedPreferences
{
    public function __construct(private readonly PDO $db)
    {
    }

    /** @return list<array{key:string,label:string}> */
    public function listActiveCivicTopics(): array
    {
        try {
            $stmt = $this->db->query(
                'SELECT topic_key AS `key`, label FROM civic_topics WHERE is_active = 1 ORDER BY sort_order ASC, id ASC'
            );
            $rows = $stmt ? ($stmt->fetchAll(PDO::FETCH_ASSOC) ?: []) : [];
            return array_map(static fn (array $r): array => [
                'key' => (string) $r['key'],
                'label' => (string) $r['label'],
            ], $rows);
        } catch (\Throwable) {
            return [];
        }
    }

    public function findByUserId(int $userId): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT * FROM user_feed_preferences WHERE user_id = :user_id LIMIT 1'
        );
        $stmt->execute(['user_id' => $userId]);
        $row = $stmt->fetch();
        if ($row === false) {
            return null;
        }
        return [
            'userId' => (int) $row['user_id'],
            'showSessions' => $row['show_sessions'] ?? 1,
            'showLaws' => $row['show_laws'] ?? 1,
            'showRepActivity' => $row['show_rep_activity'] ?? 1,
            'showHotSuggestions' => $row['show_hot_suggestions'] ?? 1,
            'interestTopicsJson' => $row['interest_topics_json'] ?? null,
        ];
    }

    public function getOrCreate(int $userId): array
    {
        $existing = $this->findByUserId($userId);
        if ($existing !== null) {
            return $this->toPublic($existing);
        }

        $stmt = $this->db->prepare(
            'INSERT INTO user_feed_preferences (user_id) VALUES (:user_id)'
        );
        $stmt->execute(['user_id' => $userId]);

        $created = $this->findByUserId($userId);
        return $this->toPublic($created ?? [
            'userId' => $userId,
            'showSessions' => 1,
            'showLaws' => 1,
            'showRepActivity' => 1,
            'showHotSuggestions' => 1,
            'interestTopicsJson' => null,
        ]);
    }

    public function update(int $userId, array $input): array
    {
        $this->getOrCreate($userId);

        $stmt = $this->db->prepare(
            'UPDATE user_feed_preferences SET
                show_sessions = :show_sessions,
                show_laws = :show_laws,
                show_rep_activity = :show_rep_activity,
                show_hot_suggestions = :show_hot_suggestions
             WHERE user_id = :user_id'
        );
        $stmt->execute([
            'user_id' => $userId,
            'show_sessions' => (int) ($input['showSessions'] ?? true),
            'show_laws' => (int) ($input['showLaws'] ?? true),
            'show_rep_activity' => (int) ($input['showRepActivity'] ?? true),
            'show_hot_suggestions' => (int) ($input['showHotSuggestions'] ?? true),
        ]);

        return $this->getOrCreate($userId);
    }

    /** @param list<string> $topicKeys */
    public function setInterestTopics(int $userId, array $topicKeys): array
    {
        $this->getOrCreate($userId);
        $json = json_encode(array_values($topicKeys), JSON_UNESCAPED_UNICODE);
        // ستون ممکن است هنوز migrate نشده باشد
        try {
            $stmt = $this->db->prepare(
                'UPDATE user_feed_preferences SET interest_topics_json = :topics WHERE user_id = :user_id'
            );
            $stmt->execute(['user_id' => $userId, 'topics' => $json]);
        } catch (\Throwable $e) {
            throw new \RuntimeException('INTERESTS_UNAVAILABLE');
        }
        return $this->getInterestTopics($userId);
    }

    /** @return list<string> */
    public function getInterestTopics(int $userId): array
    {
        $this->getOrCreate($userId);
        $row = $this->findByUserId($userId);
        if ($row === null || empty($row['interestTopicsJson'])) {
            return [];
        }
        $decoded = json_decode((string) $row['interestTopicsJson'], true);
        if (!is_array($decoded)) {
            return [];
        }
        $out = [];
        foreach ($decoded as $item) {
            $key = trim((string) $item);
            if ($key !== '') {
                $out[] = $key;
            }
        }
        return array_values(array_unique($out));
    }

    public function toPublic(array $row): array
    {
        return [
            'showSessions' => (bool) $row['showSessions'],
            'showLaws' => (bool) $row['showLaws'],
            'showRepActivity' => (bool) $row['showRepActivity'],
            'showHotSuggestions' => (bool) $row['showHotSuggestions'],
        ];
    }
}
