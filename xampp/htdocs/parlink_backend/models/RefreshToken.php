<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

final class RefreshToken
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function store(int $userId, string $tokenHash, int $ttlSeconds): void
    {
        $stmt = $this->db->prepare(
            'INSERT INTO refresh_tokens (user_id, token_hash, expires_at)
             VALUES (:user_id, :token_hash, DATE_ADD(NOW(), INTERVAL :ttl SECOND))'
        );
        $stmt->execute([
            'user_id' => $userId,
            'token_hash' => $tokenHash,
            'ttl' => $ttlSeconds,
        ]);
    }

    public function findValid(string $tokenHash): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT * FROM refresh_tokens
             WHERE token_hash = :hash AND revoked_at IS NULL AND expires_at > NOW() LIMIT 1'
        );
        $stmt->execute(['hash' => $tokenHash]);
        $row = $stmt->fetch();
        return $row ?: null;
    }

    public function revoke(string $tokenHash): void
    {
        $stmt = $this->db->prepare(
            'UPDATE refresh_tokens SET revoked_at = NOW() WHERE token_hash = :hash AND revoked_at IS NULL'
        );
        $stmt->execute(['hash' => $tokenHash]);
    }
}
