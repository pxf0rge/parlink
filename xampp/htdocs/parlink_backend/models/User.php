<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

final class User
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function findById(int $id): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT u.*, c.name AS city_name, p.name AS city_province, c.province_id AS city_province_id,
                    TRIM(CONCAT(COALESCE(s.first_name, \'\'), \' \', COALESCE(s.last_name, \'\'))) AS supervisor_full_name,
                    s.electoral_district AS supervisor_electoral_district,
                    s.role AS supervisor_role
             FROM users u
             LEFT JOIN cities c ON c.id = u.city_id
             LEFT JOIN provinces p ON p.id = c.province_id
             LEFT JOIN users s ON s.id = u.supervisor_user_id AND s.deleted_at IS NULL
             WHERE u.id = :id AND u.deleted_at IS NULL LIMIT 1'
        );
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch();
        return $row ?: null;
    }

    public function findByPhone(string $phone): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT * FROM users WHERE phone_number = :phone AND deleted_at IS NULL LIMIT 1'
        );
        $stmt->execute(['phone' => $phone]);
        $row = $stmt->fetch();
        return $row ?: null;
    }

    public function findByUsername(string $username): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT * FROM users WHERE username = :username AND deleted_at IS NULL LIMIT 1'
        );
        $stmt->execute(['username' => $username]);
        $row = $stmt->fetch();
        return $row ?: null;
    }

    public function findByGoogleSub(string $sub): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT * FROM users WHERE google_sub = :sub AND deleted_at IS NULL LIMIT 1'
        );
        $stmt->execute(['sub' => $sub]);
        $row = $stmt->fetch();
        return $row ?: null;
    }

    public function emailExistsForOtherUser(string $email, int $excludeUserId): bool
    {
        $stmt = $this->db->prepare(
            'SELECT 1 FROM users WHERE email = :email AND id <> :id LIMIT 1'
        );
        $stmt->execute([
            'email' => $email,
            'id' => $excludeUserId,
        ]);
        return $stmt->fetchColumn() !== false;
    }

    public function create(array $data): int
    {
        $stmt = $this->db->prepare(
            'INSERT INTO users
            (first_name, last_name, phone_number, username, password_hash, email, google_sub,
             city_id, electoral_district, role, avatar_url, profile_completed, is_active)
            VALUES
            (:first_name, :last_name, :phone_number, :username, :password_hash, :email, :google_sub,
             :city_id, :electoral_district, :role, :avatar_url, :profile_completed, :is_active)'
        );
        $stmt->execute([
            'first_name' => $data['first_name'],
            'last_name' => $data['last_name'],
            'phone_number' => $data['phone_number'] ?? null,
            'username' => $data['username'] ?? null,
            'password_hash' => $data['password_hash'] ?? null,
            'email' => $data['email'] ?? null,
            'google_sub' => $data['google_sub'] ?? null,
            'city_id' => $data['city_id'] ?? null,
            'electoral_district' => $data['electoral_district'] ?? null,
            'role' => $data['role'] ?? 'citizen',
            'avatar_url' => $data['avatar_url'] ?? null,
            'profile_completed' => (int) ($data['profile_completed'] ?? 0),
            'is_active' => (int) ($data['is_active'] ?? 1),
        ]);
        return (int) $this->db->lastInsertId();
    }

    public function updateProfile(int $id, array $data): void
    {
        $stmt = $this->db->prepare(
            'UPDATE users SET
                first_name = :first_name,
                last_name = :last_name,
                phone_number = COALESCE(:phone_number, phone_number),
                city_id = :city_id,
                electoral_district = :electoral_district,
                profile_completed = :profile_completed
             WHERE id = :id'
        );
        $stmt->execute([
            'id' => $id,
            'first_name' => $data['first_name'],
            'last_name' => $data['last_name'],
            'phone_number' => $data['phone_number'] ?? null,
            'city_id' => $data['city_id'],
            'electoral_district' => $data['electoral_district'],
            'profile_completed' => (int) ($data['profile_completed'] ?? 1),
        ]);
    }

    public function updateExtendedProfile(int $id, array $data): void
    {
        $stmt = $this->db->prepare(
            'UPDATE users SET
                first_name = :first_name,
                last_name = :last_name,
                city_id = :city_id,
                electoral_district = :electoral_district,
                email = :email,
                gender = :gender,
                birth_date = :birth_date,
                bio = :bio
             WHERE id = :id'
        );
        $stmt->execute([
            'id' => $id,
            'first_name' => $data['first_name'],
            'last_name' => $data['last_name'],
            'city_id' => $data['city_id'],
            'electoral_district' => $data['electoral_district'],
            'email' => $data['email'],
            'gender' => $data['gender'],
            'birth_date' => $data['birth_date'],
            'bio' => $data['bio'],
        ]);
    }

    public function updateAvatar(int $id, string $avatarUrl): void
    {
        $stmt = $this->db->prepare('UPDATE users SET avatar_url = :avatar_url WHERE id = :id');
        $stmt->execute(['id' => $id, 'avatar_url' => $avatarUrl]);
    }

    public function setUsernamePassword(int $id, string $username, string $passwordHash): void
    {
        $stmt = $this->db->prepare(
            'UPDATE users SET username = :username, password_hash = :password_hash WHERE id = :id'
        );
        $stmt->execute([
            'id' => $id,
            'username' => $username,
            'password_hash' => $passwordHash,
        ]);
    }

    public function setPasswordHash(int $id, string $passwordHash): void
    {
        $stmt = $this->db->prepare(
            'UPDATE users SET password_hash = :password_hash WHERE id = :id'
        );
        $stmt->execute([
            'id' => $id,
            'password_hash' => $passwordHash,
        ]);
    }

    /** Attach a verified phone to a user who does not yet have one. */
    public function setPhoneNumber(int $id, string $phone): bool
    {
        $stmt = $this->db->prepare(
            'UPDATE users SET phone_number = :phone
             WHERE id = :id AND (phone_number IS NULL OR phone_number = \'\')'
        );
        $stmt->execute(['id' => $id, 'phone' => $phone]);
        return $stmt->rowCount() > 0;
    }

    /** جایگزینی شماره حتی اگر قبلاً تنظیم شده باشد (پس از تأیید OTP). */
    public function replacePhoneNumber(int $id, string $phone): bool
    {
        $stmt = $this->db->prepare(
            'UPDATE users SET phone_number = :phone WHERE id = :id AND deleted_at IS NULL'
        );
        $stmt->execute(['id' => $id, 'phone' => $phone]);
        return $stmt->rowCount() > 0;
    }

    public function setProfileCompleted(int $id, bool $completed): void
    {
        $stmt = $this->db->prepare('UPDATE users SET profile_completed = :completed WHERE id = :id');
        $stmt->execute(['id' => $id, 'completed' => $completed ? 1 : 0]);
    }

    public function softDelete(int $id): void
    {
        $stmt = $this->db->prepare(
            'UPDATE users SET deleted_at = NOW(), is_active = 0, phone_number = NULL, google_sub = NULL, email = NULL, username = NULL WHERE id = :id'
        );
        $stmt->execute(['id' => $id]);
    }

    public function toPublic(array $user): array
    {
        $supervisorId = isset($user['supervisor_user_id']) && $user['supervisor_user_id'] !== null
            ? (int) $user['supervisor_user_id']
            : null;
        $supervisorName = trim((string) ($user['supervisor_full_name'] ?? ''));
        $district = $user['electoral_district'] ?? null;
        if (($district === null || $district === '') && !empty($user['supervisor_electoral_district'])) {
            $district = $user['supervisor_electoral_district'];
        }

        $councilData = null;
        if (($user['role'] ?? '') === 'council_member') {
            try {
                $cmStmt = $this->db->prepare(
                    'SELECT cm.id AS council_member_id, cm.council_id, cm.role AS council_role, cm.commission, cm.district AS council_district,
                            c.city_name, c.term_label, ci.province_id, p.name AS province_name
                     FROM council_members cm
                     JOIN councils c ON c.id = cm.council_id
                     LEFT JOIN cities ci ON ci.id = c.city_id
                     LEFT JOIN provinces p ON p.id = ci.province_id
                     WHERE cm.user_id = ? AND cm.is_active = 1
                     LIMIT 1'
                );
                $cmStmt->execute([$user['id']]);
                $councilData = $cmStmt->fetch(\PDO::FETCH_ASSOC) ?: null;
            } catch (\Throwable) {}
            if (($district === null || $district === '') && !empty($councilData['city_name'])) {
                $district = 'شورای اسلامی شهر ' . $councilData['city_name'];
            }
        }

        $sharafRoleId = null;
        $sharafRoleTitle = null;
        try {
            $shStmt = $this->db->prepare('SELECT u.role_id, r.title_fa FROM sharaf_users u JOIN sharaf_roles r ON r.id = u.role_id WHERE u.phone = :p OR u.user_id = :uid LIMIT 1');
            $shStmt->execute(['p' => (string)($user['phone_number'] ?? ''), 'uid' => (int)$user['id']]);
            $shData = $shStmt->fetch(\PDO::FETCH_ASSOC);
            if ($shData) {
                $sharafRoleId = $shData['role_id'];
                $sharafRoleTitle = $shData['title_fa'];
            }
        } catch (\Throwable) {}

        return [
            'id' => (int) $user['id'],
            'firstName' => (string) $user['first_name'],
            'lastName' => (string) $user['last_name'],
            'fullName' => trim($user['first_name'] . ' ' . $user['last_name']),
            'phoneNumber' => $user['phone_number'],
            'username' => $user['username'] ?? null,
            'email' => $user['email'],
            'cityId' => $user['city_id'] !== null ? (int) $user['city_id'] : ($councilData['city_id'] ?? null),
            'cityName' => $user['city_name'] ?? ($councilData['city_name'] ?? null),
            'provinceId' => isset($user['city_province_id']) ? (int) $user['city_province_id'] : (isset($councilData['province_id']) ? (int)$councilData['province_id'] : null),
            'province' => $user['city_province'] ?? ($councilData['province_name'] ?? null),
            'electoralDistrict' => $district,
            'representationPeriod' => $user['representation_period'] ?? ($councilData['term_label'] ?? null),
            'avatarUrl' => $user['avatar_url'] ?? null,
            'gender' => $user['gender'] ?? null,
            'birthDate' => $user['birth_date'] ?? null,
            'bio' => $user['bio'] ?? null,
            'role' => $user['role'],
            'councilId' => $councilData ? (int) $councilData['council_id'] : null,
            'councilMemberId' => $councilData ? (int) $councilData['council_member_id'] : null,
            'councilRole' => $councilData['council_role'] ?? null,
            'commission' => $councilData['commission'] ?? null,
            'supervisorUserId' => $supervisorId,
            'supervisorFullName' => $supervisorName !== '' ? $supervisorName : null,
            'profileCompleted' => (bool) $user['profile_completed'],
            'hasPassword' => !empty($user['password_hash']),
            'hasGoogle' => !empty($user['google_sub']),
            'sharafRoleId' => $sharafRoleId,
            'sharafRoleTitle' => $sharafRoleTitle,
        ];
    }
}
