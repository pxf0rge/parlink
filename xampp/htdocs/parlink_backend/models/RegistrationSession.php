<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

final class RegistrationSession
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function create(array $data, int $ttlSeconds): string
    {
        $token = bin2hex(random_bytes(32));
        $stmt = $this->db->prepare(
            'INSERT INTO registration_sessions
            (token_hash, phone_number, google_sub, email, first_name, last_name, expires_at)
            VALUES (:token_hash, :phone, :google_sub, :email, :first_name, :last_name, DATE_ADD(NOW(), INTERVAL :ttl SECOND))'
        );
        $stmt->execute([
            'token_hash' => hash('sha256', $token),
            'phone' => $data['phone_number'] ?? null,
            'google_sub' => $data['google_sub'] ?? null,
            'email' => $data['email'] ?? null,
            'first_name' => $data['first_name'] ?? null,
            'last_name' => $data['last_name'] ?? null,
            'ttl' => $ttlSeconds,
        ]);
        return $token;
    }

    public function consume(string $token): ?array
    {
        $hash = hash('sha256', $token);
        $stmt = $this->db->prepare(
            'SELECT * FROM registration_sessions
             WHERE token_hash = :hash AND consumed_at IS NULL AND expires_at > NOW() LIMIT 1'
        );
        $stmt->execute(['hash' => $hash]);
        $row = $stmt->fetch();
        if (!$row) {
            return null;
        }
        $update = $this->db->prepare('UPDATE registration_sessions SET consumed_at = NOW() WHERE id = :id');
        $update->execute(['id' => $row['id']]);
        return $row;
    }
}
