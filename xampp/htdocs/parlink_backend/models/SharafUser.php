<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;
use JsonException;

final class SharafUser
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function findById(int $id): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT u.*, main_u.avatar_url, r.title_fa AS role_title, r.default_kind, r.icon AS role_icon
             FROM sharaf_users u
             LEFT JOIN sharaf_roles r ON r.id = u.role_id
             LEFT JOIN users main_u ON (main_u.id = u.user_id OR main_u.phone_number = u.phone)
             WHERE u.id = :id LIMIT 1'
        );
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!$row) {
            return null;
        }
        $row['privacy_settings'] = $this->decodeJson($row['privacy_settings'] ?? null, [
            'about' => true,
            'skills' => true,
            'posts' => true,
            'works' => true,
            'available' => $row['role_id'] !== 'school',
        ]);
        return $row;
    }

    /**
     * یافتن نمایه شرف بر اساس شناسه کاربر اصلی پارلینک (users.id)
     */
    public function findByMainUserId(int $mainUserId): ?array
    {
        if ($mainUserId <= 0) {
            return null;
        }

        $stmt = $this->db->prepare(
            'SELECT u.*, main_u.avatar_url, r.title_fa AS role_title, r.default_kind, r.icon AS role_icon
             FROM sharaf_users u
             LEFT JOIN sharaf_roles r ON r.id = u.role_id
             LEFT JOIN users main_u ON main_u.id = u.user_id
             WHERE u.user_id = :user_id
             ORDER BY u.id ASC LIMIT 1'
        );
        $stmt->execute(['user_id' => $mainUserId]);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!$row) {
            return null;
        }
        $row['privacy_settings'] = $this->decodeJson($row['privacy_settings'] ?? null, [
            'about' => true,
            'skills' => true,
            'posts' => true,
            'works' => true,
            'available' => $row['role_id'] !== 'school',
        ]);
        return $row;
    }

    /**
     * شناسه ممکن است شناسه نمایه شرف (sharaf_users.id) یا شناسه کاربر اصلی (users.id) باشد.
     */
    public function findByPhone(string $phone): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT u.*, main_u.avatar_url, r.title_fa AS role_title, r.default_kind, r.icon AS role_icon
             FROM sharaf_users u
             JOIN sharaf_roles r ON r.id = u.role_id
             LEFT JOIN users main_u ON (main_u.id = u.user_id OR main_u.phone_number = u.phone)
             WHERE u.phone = :phone LIMIT 1'
        );
        $stmt->execute(['phone' => $phone]);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!$row) {
            return null;
        }
        $row['privacy_settings'] = $this->decodeJson($row['privacy_settings'] ?? null, [
            'about' => true,
            'skills' => true,
            'posts' => true,
            'works' => true,
            'available' => $row['role_id'] !== 'school',
        ]);
        return $row;
    }

    public function create(array $data): int
    {
        $sql = 'INSERT INTO sharaf_users (
                    user_id, phone, role_id, full_name, organization, job_title, focus_area, headline, bio, location, impact_score, is_available_for_collaboration, privacy_settings
                ) VALUES (
                    :user_id, :phone, :role_id, :full_name, :organization, :job_title, :focus_area, :headline, :bio, :location, :impact_score, :is_available_for_collaboration, :privacy_settings
                )';

        $privacy = json_encode($data['privacy_settings'] ?? [
            'about' => true,
            'skills' => true,
            'posts' => true,
            'works' => true,
            'available' => ($data['role_id'] ?? '') !== 'school',
        ], JSON_UNESCAPED_UNICODE);

        $stmt = $this->db->prepare($sql);
        $stmt->execute([
            'user_id' => $data['user_id'] ?? null,
            'phone' => (string) $data['phone'],
            'role_id' => (string) $data['role_id'],
            'full_name' => (string) ($data['full_name'] ?? ''),
            'organization' => (string) ($data['organization'] ?? ''),
            'job_title' => (string) ($data['job_title'] ?? ''),
            'focus_area' => (string) ($data['focus_area'] ?? ''),
            'headline' => (string) ($data['headline'] ?? ''),
            'bio' => $data['bio'] ?? null,
            'location' => $data['location'] ?? null,
            'impact_score' => (int) ($data['impact_score'] ?? 0),
            'is_available_for_collaboration' => (int) ($data['is_available_for_collaboration'] ?? 1),
            'privacy_settings' => $privacy,
        ]);

        return (int) $this->db->lastInsertId();
    }

    public function updateProfile(int $id, array $data): bool
    {
        $fields = [];
        $params = ['id' => $id];

        $allowed = ['full_name', 'organization', 'job_title', 'focus_area', 'headline', 'bio', 'location', 'is_available_for_collaboration'];
        foreach ($allowed as $f) {
            if (array_key_exists($f, $data)) {
                $fields[] = "`{$f}` = :{$f}";
                $params[$f] = $data[$f];
            }
        }

        if (empty($fields)) {
            return false;
        }

        $sql = 'UPDATE sharaf_users SET ' . implode(', ', $fields) . ' WHERE id = :id';
        $stmt = $this->db->prepare($sql);
        return $stmt->execute($params);
    }

    public function updateRole(int $id, string $newRoleId): bool
    {
        $stmt = $this->db->prepare('UPDATE sharaf_users SET role_id = :r WHERE id = :id');
        return $stmt->execute(['r' => $newRoleId, 'id' => $id]);
    }

    public function searchUsers(?string $search = null, int $limit = 30): array
    {
        $sql = 'SELECT u.id, u.phone, u.full_name, u.role_id, r.title_fa AS role_title, u.organization, u.job_title, u.impact_score
                FROM sharaf_users u
                JOIN sharaf_roles r ON r.id = u.role_id';
        $params = [];
        if ($search !== null && trim($search) !== '') {
            $sql .= ' WHERE u.full_name LIKE :s OR u.phone LIKE :s2 OR u.organization LIKE :s3';
            $params['s'] = '%' . trim($search) . '%';
            $params['s2'] = '%' . trim($search) . '%';
            $params['s3'] = '%' . trim($search) . '%';
        }
        $sql .= ' ORDER BY u.impact_score DESC, u.id DESC LIMIT ' . (int) $limit;
        $stmt = $this->db->prepare($sql);
        $stmt->execute($params);
        return $stmt->fetchAll(PDO::FETCH_ASSOC);
    }

    public function updatePrivacy(int $id, array $settings): bool
    {
        $stmt = $this->db->prepare('UPDATE sharaf_users SET privacy_settings = :p WHERE id = :id');
        return $stmt->execute([
            'id' => $id,
            'p' => json_encode($settings, JSON_UNESCAPED_UNICODE),
        ]);
    }

    public function addImpactPoints(int $id, int $points): int
    {
        $stmt = $this->db->prepare('UPDATE sharaf_users SET impact_score = impact_score + :pts WHERE id = :id');
        $stmt->execute(['id' => $id, 'pts' => $points]);

        $check = $this->db->prepare('SELECT impact_score FROM sharaf_users WHERE id = :id');
        $check->execute(['id' => $id]);
        return (int) $check->fetchColumn();
    }

    public function awardBadge(int $userId, string $badgeId): bool
    {
        $stmt = $this->db->prepare(
            'INSERT IGNORE INTO sharaf_user_badges (user_id, badge_id, awarded_at) VALUES (:u, :b, CURRENT_TIMESTAMP)'
        );
        $res = $stmt->execute(['u' => $userId, 'b' => $badgeId]);
        if ($res && $stmt->rowCount() > 0) {
            $ptsStmt = $this->db->prepare('SELECT points FROM sharaf_badges WHERE id = :b');
            $ptsStmt->execute(['b' => $badgeId]);
            $pts = (int) $ptsStmt->fetchColumn();
            if ($pts > 0) {
                $this->addImpactPoints($userId, $pts);
            }
            return true;
        }
        return false;
    }

    public function getBadges(int $userId): array
    {
        $stmt = $this->db->prepare(
            'SELECT b.*, ub.awarded_at
             FROM sharaf_user_badges ub
             JOIN sharaf_badges b ON b.id = ub.badge_id
             WHERE ub.user_id = :u
             ORDER BY ub.awarded_at DESC'
        );
        $stmt->execute(['u' => $userId]);
        return $stmt->fetchAll(PDO::FETCH_ASSOC);
    }

    /**
     * Format user presentation matching perspective rules:
     * - owner: sees all personal fields, contact, private notes
     * - rep: sees verified professional bio and policy work, but hides phone if not agreed
     * - peer: sees network profile, student anonymity rules applied
     */
    public function formatForViewer(array $user, string $viewer = 'owner'): array
    {
        $isSchool = ($user['role_id'] ?? '') === 'school';

        if ($viewer !== 'owner') {
            unset($user['phone']); // Hide direct phone from public viewers

            if ($isSchool) {
                // School child privacy enforcement: mask to first name only
                $parts = explode(' ', trim((string) ($user['full_name'] ?? '')));
                $firstName = $parts[0] ?: 'دانش‌آموز';
                $user['full_name'] = $firstName . ' (دانش‌آموز دوره متوسطه)';
                $user['organization'] = 'مدرسه';
            }
        }

        return $user;
    }

    private function decodeJson(?string $json, array $default): array
    {
        if (!$json) {
            return $default;
        }
        try {
            $data = json_decode($json, true, 512, JSON_THROW_ON_ERROR);
            return is_array($data) ? array_merge($default, $data) : $default;
        } catch (JsonException) {
            return $default;
        }
    }
}
