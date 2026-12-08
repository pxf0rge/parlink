<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

final class RepAppSettings
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function findByUserId(int $userId): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT * FROM rep_app_settings WHERE user_id = :uid LIMIT 1'
        );
        $stmt->execute(['uid' => $userId]);
        $row = $stmt->fetch();
        return $row === false ? null : $row;
    }

    public function getOrCreate(int $userId): array
    {
        $existing = $this->findByUserId($userId);
        if ($existing !== null) {
            return $existing;
        }
        $this->db->prepare(
            'INSERT INTO rep_app_settings (user_id) VALUES (:uid)'
        )->execute(['uid' => $userId]);
        return $this->findByUserId($userId) ?? [
            'user_id' => $userId,
            'notify_on_requests' => 1,
            'notify_on_messages' => 1,
            'notify_on_sessions' => 1,
            'notify_on_digest' => 0,
            'private_mode' => 0,
        ];
    }

    /** @param array<string, mixed> $fields */
    public function update(int $userId, array $fields): array
    {
        $this->getOrCreate($userId);
        $allowed = [
            'notify_on_requests',
            'notify_on_messages',
            'notify_on_sessions',
            'notify_on_digest',
            'private_mode',
        ];
        $sets = [];
        $params = ['uid' => $userId];
        foreach ($allowed as $col) {
            if (array_key_exists($col, $fields)) {
                $sets[] = "$col = :$col";
                $params[$col] = !empty($fields[$col]) ? 1 : 0;
            }
        }
        if ($sets !== []) {
            $sql = 'UPDATE rep_app_settings SET ' . implode(', ', $sets) . ' WHERE user_id = :uid';
            $this->db->prepare($sql)->execute($params);
        }
        return $this->getOrCreate($userId);
    }
}
