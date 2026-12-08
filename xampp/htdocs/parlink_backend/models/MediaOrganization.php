<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

/**
 * سازمان رسانه‌ای ثبت‌نام‌شده در پارلینک (حساب رسانه + وضعیت تأیید).
 */
final class MediaOrganization
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function create(array $data): int
    {
        $stmt = $this->db->prepare(
            'INSERT INTO media_organizations
                (user_id, name, media_type, responsible_name, province, city,
                 license_number, license_issuer, license_expiry,
                 license_path, logo_path, description, verification_status, status_note)
             VALUES
                (:user_id, :name, :media_type, :responsible_name, :province, :city,
                 :license_number, :license_issuer, :license_expiry,
                 :license_path, :logo_path, :description, :verification_status, :status_note)'
        );
        $stmt->execute([
            'user_id' => $data['userId'],
            'name' => $data['name'],
            'media_type' => $data['mediaType'],
            'responsible_name' => $data['responsibleName'] ?? '',
            'province' => $data['province'] ?? '',
            'city' => $data['city'] ?? '',
            'license_number' => $data['licenseNumber'] ?? '',
            'license_issuer' => $data['licenseIssuer'] ?? '',
            'license_expiry' => $data['licenseExpiry'] ?? '',
            'license_path' => $data['licensePath'] ?? null,
            'logo_path' => $data['logoPath'] ?? null,
            'description' => $data['description'] ?? null,
            'verification_status' => $data['verificationStatus'] ?? 'pending',
            'status_note' => $data['statusNote'] ?? null,
        ]);
        return (int) $this->db->lastInsertId();
    }

    public function findById(int $id): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT m.*, u.first_name AS owner_first_name, u.last_name AS owner_last_name
             FROM media_organizations m
             INNER JOIN users u ON u.id = m.user_id
             WHERE m.id = :id
             LIMIT 1'
        );
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch();
        return $row === false ? null : $row;
    }

    public function findByOwnerLatest(int $userId): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT m.*, u.first_name AS owner_first_name, u.last_name AS owner_last_name
             FROM media_organizations m
             INNER JOIN users u ON u.id = m.user_id
             WHERE m.user_id = :user_id
             ORDER BY m.id DESC
             LIMIT 1'
        );
        $stmt->execute(['user_id' => $userId]);
        $row = $stmt->fetch();
        return $row === false ? null : $row;
    }

    /** رسانه‌های تأییدشده برای نمایش عمومی — همراه با شمار محتوا. */
    public function listVerified(int $limit = 60): array
    {
        $stmt = $this->db->prepare(
            'SELECT m.*,
                    (SELECT COUNT(*) FROM media_posts mp WHERE mp.media_id = m.id) AS posts_count
             FROM media_organizations m
             WHERE m.verification_status = :status
             ORDER BY m.id DESC
             LIMIT :limit'
        );
        $stmt->bindValue('status', 'approved', PDO::PARAM_STR);
        $stmt->bindValue('limit', $limit, PDO::PARAM_INT);
        $stmt->execute();
        return $stmt->fetchAll();
    }

    public function updateStatus(int $id, string $status, ?string $note = null): void
    {
        $stmt = $this->db->prepare(
            'UPDATE media_organizations
             SET verification_status = :status, status_note = :note
             WHERE id = :id'
        );
        $stmt->execute([
            'status' => $status,
            'note' => $note,
            'id' => $id,
        ]);
    }
}
