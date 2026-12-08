<?php

declare(strict_types=1);

namespace Parlink\Services;

use Parlink\Models\OfficeChatMessage;
use PDO;
use RuntimeException;

final class OfficeChatService
{
    public function __construct(
        private readonly OfficeChatMessage $messages,
        private readonly PDO $db,
        private readonly ?NotificationService $notifications = null,
    ) {
    }

    /**
     * پیام‌های گفتگو با یک نماینده (از دید شهروند) یا با یک شهروند (از دید دفتر).
     *
     * @return list<array<string, mixed>>
     */
    public function messages(array $user, int $peerUserId, ?int $beforeId = null, ?int $afterId = null): array
    {
        [$citizenId, $repId] = $this->resolveThreadPair($user, $peerUserId);
        $viewerId = (int) ($user['id'] ?? 0);
        // مشاهده پیام‌های طرف مقابل = علامت‌گذاری به عنوان سین شده
        $this->messages->markSeen($citizenId, $repId, $viewerId);

        $rows = $this->messages->listThread($citizenId, $repId, $beforeId, $afterId);
        return array_map(fn (array $row) => $this->serializeMessage($row, $viewerId), $rows);
    }

    /**
     * علامت‌گذاری پیام‌های یک گفتگو به عنوان دیده‌شده (سین شدن).
     *
     * @return array<string, mixed>
     */
    public function markRead(array $user, int $peerUserId): array
    {
        [$citizenId, $repId] = $this->resolveThreadPair($user, $peerUserId);
        $viewerId = (int) ($user['id'] ?? 0);
        $affected = $this->messages->markSeen($citizenId, $repId, $viewerId);
        return [
            'success' => true,
            'markedCount' => $affected,
        ];
    }

    /** @param array<string, mixed> $body */
    public function post(array $user, int $peerUserId, array $body): array
    {
        $text = trim((string) ($body['body'] ?? $body['text'] ?? ''));
        if ($text === '' || mb_strlen($text) > 4000) {
            throw new RuntimeException('INVALID_BODY');
        }

        [$citizenId, $repId] = $this->resolveThreadPair($user, $peerUserId, forPost: true);
        $senderId = (int) ($user['id'] ?? 0);
        $id = $this->messages->create($citizenId, $repId, $senderId, $text);
        $row = $this->messages->findById($id);
        if ($row === null) {
            throw new RuntimeException('MESSAGE_NOT_FOUND');
        }
        $preview = mb_substr($text, 0, 160);
        $role = (string) ($user['role'] ?? '');
        if ($role === 'citizen' || $role === '') {
            $this->notifications?->notifyOfficeStaff(
                $repId,
                'messages',
                'پیام جدید از شهروند',
                $preview,
                'conversation',
                (string) $citizenId,
                'chat:' . $citizenId . ':' . $id,
                'notifyOnMessages',
            );
        } else {
            $this->notifications?->notifyUser(
                $citizenId,
                'messages',
                'پیام جدید از دفتر نماینده',
                $preview,
                'conversation',
                (string) $repId,
                'chat-office:' . $repId . ':' . $id,
                'notifyOnMessages',
            );
        }
        return $this->serializeMessage($row, $senderId);
    }

    /**
     * صف گفتگوهای دفتر نماینده.
     *
     * @return list<array<string, mixed>>
     */
    public function inbox(array $user): array
    {
        $repId = $this->resolveOfficeRepId($user);
        $out = [];
        foreach ($this->messages->inboxForRepresentative($repId) as $row) {
            $citizenId = (int) $row['citizen_user_id'];
            $name = trim(
                ((string) ($row['citizen_first_name'] ?? '')) . ' ' . ((string) ($row['citizen_last_name'] ?? ''))
            );
            $lastSenderId = (int) ($row['sender_user_id'] ?? 0);
            $lastFromRep = $lastSenderId !== $citizenId;
            $seenAt = isset($row['seen_at']) && $row['seen_at'] ? (string) $row['seen_at'] : null;
            $cityName = trim((string) ($row['citizen_city_name'] ?? ''));
            $district = trim((string) ($row['citizen_district'] ?? ''));
            $provinceName = trim((string) ($row['citizen_province_name'] ?? ''));
            $cityLabel = $cityName !== '' ? $cityName : ($district !== '' ? $district : ($provinceName !== '' ? $provinceName : 'حوزه انتخابیه'));
            $out[] = [
                'id' => 'oc-' . $citizenId,
                'citizenUserId' => $citizenId,
                'citizenName' => $name !== '' ? $name : 'شهروند',
                'citizenPhone' => isset($row['citizen_phone']) ? (string) $row['citizen_phone'] : null,
                'citizenCity' => $cityLabel,
                'city' => $cityLabel,
                'citizenDistrict' => $district !== '' ? $district : null,
                'citizenProvince' => $provinceName !== '' ? $provinceName : null,
                'lastMessage' => (string) ($row['body'] ?? ''),
                'lastMessageFromRep' => $lastFromRep,
                'lastMessageSeen' => $seenAt !== null,
                'createdAt' => (string) ($row['created_at'] ?? ''),
                'unread' => (int) ($row['unread_from_citizen'] ?? 0),
            ];
        }
        return $out;
    }

    /**
     * @return array{0:int,1:int} [citizenUserId, representativeUserId]
     */
    private function resolveThreadPair(array $user, int $peerUserId, bool $forPost = false): array
    {
        $role = (string) ($user['role'] ?? '');
        $uid = (int) ($user['id'] ?? 0);

        if ($role === 'citizen' || $role === '') {
            if ($peerUserId <= 0 || !$this->isActiveRepresentative($peerUserId)) {
                throw new RuntimeException('REP_NOT_FOUND');
            }
            return [$uid, $peerUserId];
        }

        if (in_array($role, ['representative', 'office_chief', 'admin'], true)) {
            $repId = $this->resolveOfficeRepId($user);
            if ($peerUserId <= 0 || !$this->isActiveCitizen($peerUserId)) {
                throw new RuntimeException('CITIZEN_NOT_FOUND');
            }
            return [$peerUserId, $repId];
        }

        throw new RuntimeException('FORBIDDEN');
    }

    private function resolveOfficeRepId(array $user): int
    {
        $role = (string) ($user['role'] ?? '');
        $uid = (int) ($user['id'] ?? 0);
        if ($role === 'representative') {
            return $uid;
        }
        if ($role === 'office_chief') {
            $supervisor = isset($user['supervisor_user_id']) && $user['supervisor_user_id'] !== null
                ? (int) $user['supervisor_user_id']
                : 0;
            if ($supervisor <= 0) {
                $stmt = $this->db->prepare(
                    'SELECT supervisor_user_id FROM users WHERE id = :id LIMIT 1'
                );
                $stmt->execute(['id' => $uid]);
                $supervisor = (int) ($stmt->fetchColumn() ?: 0);
            }
            if ($supervisor <= 0) {
                throw new RuntimeException('FORBIDDEN');
            }
            return $supervisor;
        }
        if ($role === 'admin') {
            return $uid;
        }
        throw new RuntimeException('FORBIDDEN');
    }

    private function isActiveRepresentative(int $userId): bool
    {
        $stmt = $this->db->prepare(
            "SELECT id FROM users
             WHERE id = :id AND role = 'representative' AND is_active = 1 AND deleted_at IS NULL
             LIMIT 1"
        );
        $stmt->execute(['id' => $userId]);
        return (bool) $stmt->fetchColumn();
    }

    private function isActiveCitizen(int $userId): bool
    {
        $stmt = $this->db->prepare(
            "SELECT id FROM users
             WHERE id = :id AND role = 'citizen' AND is_active = 1 AND deleted_at IS NULL
             LIMIT 1"
        );
        $stmt->execute(['id' => $userId]);
        return (bool) $stmt->fetchColumn();
    }

    /** @param array<string, mixed> $row */
    private function serializeMessage(array $row, int $viewerUserId): array
    {
        $senderId = (int) $row['sender_user_id'];
        $name = trim(
            ((string) ($row['sender_first_name'] ?? '')) . ' ' . ((string) ($row['sender_last_name'] ?? ''))
        );
        $seenAt = isset($row['seen_at']) && $row['seen_at'] ? (string) $row['seen_at'] : null;
        return [
            'id' => (int) $row['id'],
            'body' => (string) $row['body'],
            'createdAt' => (string) ($row['created_at'] ?? ''),
            'seenAt' => $seenAt,
            'isSeen' => $seenAt !== null,
            'fromMe' => $senderId === $viewerUserId,
            'senderUserId' => $senderId,
            'senderName' => $name !== '' ? $name : 'کاربر',
            'senderRole' => (string) ($row['sender_role'] ?? ''),
            'citizenUserId' => (int) $row['citizen_user_id'],
            'representativeUserId' => (int) $row['representative_user_id'],
        ];
    }
}
