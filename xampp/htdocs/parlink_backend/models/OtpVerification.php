<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

final class OtpVerification
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function create(string $phone, string $purpose, string $codeHash, int $ttlSeconds): void
    {
        $stmt = $this->db->prepare(
            'INSERT INTO otp_verifications (phone_number, purpose, code_hash, expires_at)
             VALUES (:phone, :purpose, :code_hash, DATE_ADD(NOW(), INTERVAL :ttl SECOND))'
        );
        $stmt->execute([
            'phone' => $phone,
            'purpose' => $purpose,
            'code_hash' => $codeHash,
            'ttl' => $ttlSeconds,
        ]);
    }

    public function findActive(string $phone, string $purpose): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT * FROM otp_verifications
             WHERE phone_number = :phone AND purpose = :purpose AND verified_at IS NULL AND expires_at > NOW()
             ORDER BY id DESC LIMIT 1'
        );
        $stmt->execute(['phone' => $phone, 'purpose' => $purpose]);
        $row = $stmt->fetch();
        return $row ?: null;
    }

    public function incrementAttempts(int $id): void
    {
        $stmt = $this->db->prepare('UPDATE otp_verifications SET attempts = attempts + 1 WHERE id = :id');
        $stmt->execute(['id' => $id]);
    }

    public function markVerified(int $id): void
    {
        $stmt = $this->db->prepare('UPDATE otp_verifications SET verified_at = NOW() WHERE id = :id');
        $stmt->execute(['id' => $id]);
    }

    public function secondsSinceLastSend(string $phone, string $purpose): ?int
    {
        $stmt = $this->db->prepare(
            'SELECT TIMESTAMPDIFF(SECOND, created_at, NOW()) AS elapsed
             FROM otp_verifications WHERE phone_number = :phone AND purpose = :purpose
             ORDER BY id DESC LIMIT 1'
        );
        $stmt->execute(['phone' => $phone, 'purpose' => $purpose]);
        $row = $stmt->fetch();
        return $row ? (int) $row['elapsed'] : null;
    }

    public function wasRecentlyVerified(string $phone, string $purpose, int $withinSeconds = 900): bool
    {
        $stmt = $this->db->prepare(
            'SELECT id FROM otp_verifications
             WHERE phone_number = :phone AND purpose = :purpose AND verified_at IS NOT NULL
               AND verified_at > DATE_SUB(NOW(), INTERVAL :seconds SECOND)
             ORDER BY id DESC LIMIT 1'
        );
        $stmt->execute(['phone' => $phone, 'purpose' => $purpose, 'seconds' => $withinSeconds]);
        return (bool) $stmt->fetch();
    }
}
