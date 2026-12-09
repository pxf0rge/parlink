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
     * آپلود و ارسال پیوست (تصویر یا فایل) در گفتگوی دفتر نماینده.
     *
     * @param array<string, mixed> $file
     * @return array<string, mixed>
     */
    public function uploadAttachment(array $user, int $peerUserId, array $file, ?string $note = null): array
    {
        $tmpPath = (string) ($file['tmp_name'] ?? '');
        $err = (int) ($file['error'] ?? UPLOAD_ERR_NO_FILE);
        if ($err === UPLOAD_ERR_NO_FILE || $tmpPath === '') {
            throw new RuntimeException('ATTACHMENT_MISSING');
        }
        if ($err !== UPLOAD_ERR_OK || !is_uploaded_file($tmpPath)) {
            throw new RuntimeException('ATTACHMENT_UPLOAD_FAILED');
        }
        $size = (int) ($file['size'] ?? 0);
        if ($size <= 0 || $size > 15 * 1024 * 1024) {
            throw new RuntimeException('ATTACHMENT_TOO_LARGE');
        }

        $finfo = new \finfo(FILEINFO_MIME_TYPE);
        $mime = (string) $finfo->file($tmpPath);
        $allowedMimes = [
            'image/jpeg' => 'jpg',
            'image/jpg' => 'jpg',
            'image/png' => 'png',
            'image/webp' => 'webp',
            'image/gif' => 'gif',
            'application/pdf' => 'pdf',
            'application/msword' => 'doc',
            'application/vnd.openxmlformats-officedocument.wordprocessingml.document' => 'docx',
            'text/plain' => 'txt',
            'application/zip' => 'zip',
            'application/x-zip-compressed' => 'zip',
        ];
        $originalName = basename((string) ($file['name'] ?? 'attachment'));
        $extFromName = strtolower(pathinfo($originalName, PATHINFO_EXTENSION));
        $ext = $allowedMimes[$mime] ?? null;
        if ($ext === null && in_array($extFromName, ['jpg', 'jpeg', 'png', 'webp', 'gif', 'pdf', 'doc', 'docx', 'txt', 'zip'], true)) {
            $ext = $extFromName === 'jpeg' ? 'jpg' : $extFromName;
            if ($mime === '' || $mime === 'application/octet-stream') {
                $mime = match ($ext) {
                    'jpg' => 'image/jpeg',
                    'png' => 'image/png',
                    'webp' => 'image/webp',
                    'gif' => 'image/gif',
                    'pdf' => 'application/pdf',
                    'doc' => 'application/msword',
                    'docx' => 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
                    'txt' => 'text/plain',
                    'zip' => 'application/zip',
                    default => 'application/octet-stream',
                };
            }
        }
        if ($ext === null) {
            throw new RuntimeException('ATTACHMENT_INVALID_TYPE');
        }

        [$citizenId, $repId] = $this->resolveThreadPair($user, $peerUserId, forPost: true);
        $senderId = (int) ($user['id'] ?? 0);

        $uploadDir = dirname(__DIR__) . '/uploads/office-chat';
        if (!is_dir($uploadDir) && !mkdir($uploadDir, 0775, true) && !is_dir($uploadDir)) {
            throw new RuntimeException('ATTACHMENT_UPLOAD_FAILED');
        }

        $safeName = preg_replace('/[^\p{L}\p{N}\.\-_]+/u', '_', $originalName) ?: ('file.' . $ext);
        $safeName = mb_substr($safeName, 0, 120);
        $filename = 'ochat_u' . $senderId . '_' . time() . '_' . bin2hex(random_bytes(3)) . '.' . $ext;
        $target = $uploadDir . DIRECTORY_SEPARATOR . $filename;
        if (!move_uploaded_file($tmpPath, $target)) {
            throw new RuntimeException('ATTACHMENT_UPLOAD_FAILED');
        }

        $scheme = (!empty($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off') ? 'https' : 'http';
        $host = trim((string) ($_SERVER['HTTP_HOST'] ?? 'parlinkapp.ir'));
        $url = $scheme . '://' . $host . '/parlink_backend/uploads/office-chat/' . $filename;

        $body = trim((string) ($note ?? ''));
        $id = $this->messages->create($citizenId, $repId, $senderId, $body, [
            'url' => $url,
            'name' => $safeName,
            'mime' => $mime,
            'size' => $size,
        ]);
        $row = $this->messages->findById($id);
        if ($row === null) {
            throw new RuntimeException('MESSAGE_NOT_FOUND');
        }

        $preview = $body !== '' ? mb_substr($body, 0, 140) : ('پیوست: ' . $safeName);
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
            $lastBody = trim((string) ($row['body'] ?? ''));
            if ($lastBody === '' && !empty($row['attachment_url'])) {
                $mime = strtolower((string) ($row['attachment_mime'] ?? ''));
                $attUrl = strtolower((string) ($row['attachment_url'] ?? ''));
                $isImg = str_starts_with($mime, 'image/')
                    || str_ends_with($attUrl, '.jpg')
                    || str_ends_with($attUrl, '.jpeg')
                    || str_ends_with($attUrl, '.png')
                    || str_ends_with($attUrl, '.webp')
                    || str_ends_with($attUrl, '.gif');
                $lastBody = $isImg
                    ? 'عکس'
                    : ('فایل: ' . ((string) ($row['attachment_name'] ?? '') ?: 'پیوست'));
            }
            $out[] = [
                'id' => 'oc-' . $citizenId,
                'citizenUserId' => $citizenId,
                'citizenName' => $name !== '' ? $name : 'شهروند',
                'citizenPhone' => isset($row['citizen_phone']) ? (string) $row['citizen_phone'] : null,
                'citizenCity' => $cityLabel,
                'city' => $cityLabel,
                'citizenDistrict' => $district !== '' ? $district : null,
                'citizenProvince' => $provinceName !== '' ? $provinceName : null,
                'lastMessage' => $lastBody,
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
            'attachmentUrl' => isset($row['attachment_url']) && $row['attachment_url'] ? (string) $row['attachment_url'] : null,
            'attachmentName' => isset($row['attachment_name']) && $row['attachment_name'] ? (string) $row['attachment_name'] : null,
            'attachmentMime' => isset($row['attachment_mime']) && $row['attachment_mime'] ? (string) $row['attachment_mime'] : null,
            'attachmentSize' => isset($row['attachment_size']) && $row['attachment_size'] !== null ? (int) $row['attachment_size'] : null,
        ];
    }
}
