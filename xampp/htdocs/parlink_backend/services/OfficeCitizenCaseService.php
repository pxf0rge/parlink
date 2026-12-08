<?php

declare(strict_types=1);

namespace Parlink\Services;

use Parlink\Models\OfficeCitizenCase;
use PDO;
use RuntimeException;

/**
 * پرونده‌های درخواست مردمی دفتر نماینده
 * (جدا از «درخواست ارتباط» / contact_requests).
 */
final class OfficeCitizenCaseService
{
    private const STATUSES = ['pending', 'reviewing', 'following', 'responded', 'closed'];

    public function __construct(
        private readonly OfficeCitizenCase $cases,
        private readonly PDO $db,
        private readonly ?NotificationService $notifications = null,
    ) {
    }

    /** @return list<array<string, mixed>> */
    public function inbox(array $user): array
    {
        $repId = $this->resolveOfficeRepId($user);
        return array_map([$this, 'serialize'], $this->cases->listForRepresentative($repId));
    }

    public function detail(array $user, int $id): array
    {
        $row = $this->cases->findById($id);
        if ($row === null) {
            throw new RuntimeException('CASE_NOT_FOUND');
        }
        $this->assertCanManage($user, $row);
        return $this->serialize($row);
    }

    /** ثبت پرونده توسط دفتر یا شهروند. */
    public function create(array $user, array $body): array
    {
        $role = (string) ($user['role'] ?? '');
        $uid = (int) ($user['id'] ?? 0);

        if (in_array($role, ['representative', 'office_chief', 'admin'], true)) {
            $repId = $this->resolveOfficeRepId($user);
            $citizenName = trim((string) ($body['citizenName'] ?? ''));
            $citizenUserId = isset($body['citizenUserId']) ? (int) $body['citizenUserId'] : null;
        } else {
            $repId = (int) ($body['representativeId'] ?? $body['repUserId'] ?? 0);
            if ($repId <= 0 || !$this->isActiveRepresentative($repId)) {
                throw new RuntimeException('REP_NOT_FOUND');
            }
            $citizenUserId = $uid;
            $citizenName = trim(
                ((string) ($user['first_name'] ?? '')) . ' ' . ((string) ($user['last_name'] ?? ''))
            );
            if ($citizenName === '') {
                $citizenName = 'شهروند';
            }
            if (!empty($body['citizenName'])) {
                $citizenName = trim((string) $body['citizenName']);
            }
        }

        if ($citizenName === '') {
            throw new RuntimeException('CITIZEN_NAME_REQUIRED');
        }

        $title = trim((string) ($body['title'] ?? ''));
        $description = trim((string) ($body['description'] ?? ''));
        if ($title === '' || $description === '') {
            throw new RuntimeException('VALIDATION_EMPTY');
        }

        $now = date('Y-m-d H:i:s');
        $timeline = [
            ['title' => 'ثبت درخواست', 'at' => $now, 'kind' => 'status'],
        ];
        $seq = $this->cases->nextTrackingSequence();
        $jy = (int) date('Y') - 621;
        $tracking = sprintf('OC-%d-%05d', $jy, $seq);

        $id = $this->cases->create([
            'trackingCode' => $tracking,
            'repUserId' => $repId,
            'citizenUserId' => $citizenUserId,
            'citizenName' => mb_substr($citizenName, 0, 120),
            'citizenPhone' => $this->nullableTrim($body['citizenPhone'] ?? $user['phone'] ?? null, 32),
            'citizenCity' => $this->nullableTrim($body['citizenCity'] ?? $body['city'] ?? null, 120),
            'title' => mb_substr($title, 0, 200),
            'description' => $description,
            'category' => mb_substr(trim((string) ($body['category'] ?? 'عمومی')) ?: 'عمومی', 0, 80),
            'location' => $this->nullableTrim($body['location'] ?? null, 200),
            'status' => 'pending',
            'timelineJson' => json_encode($timeline, JSON_UNESCAPED_UNICODE),
        ]);

        $row = $this->cases->findById($id);
        if ($row === null) {
            throw new RuntimeException('CASE_NOT_FOUND');
        }
        // وقتی شهروند ثبت می‌کند، دفتر را خبر کن؛ وقتی دفتر ثبت می‌کند نیازی نیست.
        if (!in_array($role, ['representative', 'office_chief', 'admin'], true)) {
            $this->notifications?->notifyOfficeStaff(
                $repId,
                'citizens',
                'درخواست مردمی جدید',
                $title,
                'request',
                (string) $id,
                'case:' . $id,
                'notifyOnRequests',
            );
        }
        return $this->serialize($row);
    }

    public function setStatus(array $user, int $id, array $body): array
    {
        $row = $this->requireManaged($user, $id);
        $status = (string) ($body['status'] ?? '');
        if (!in_array($status, self::STATUSES, true)) {
            throw new RuntimeException('INVALID_STATUS');
        }
        $timeline = $this->decodeList($row['timeline_json'] ?? null);
        $timeline[] = [
            'title' => 'تغییر وضعیت به «' . $this->statusLabel($status) . '»',
            'at' => date('Y-m-d H:i:s'),
            'kind' => 'status',
        ];
        $this->cases->update($id, [
            'status' => $status,
            'timeline_json' => json_encode($timeline, JSON_UNESCAPED_UNICODE),
        ]);
        $fresh = $this->cases->findById($id) ?? $row;
        $citizenId = (int) ($fresh['citizen_user_id'] ?? 0);
        if ($citizenId > 0) {
            $this->notifications?->notifyUser(
                $citizenId,
                'citizens',
                'به‌روزرسانی درخواست مردمی',
                'وضعیت «' . $this->statusLabel($status) . '» — ' . (string) ($fresh['title'] ?? ''),
                'request',
                (string) $id,
                'case:' . $id . ':' . $status,
                'notifyOnRequests',
            );
        }
        return $this->serialize($fresh);
    }

    public function respond(array $user, int $id, array $body): array
    {
        $row = $this->requireManaged($user, $id);
        $text = trim((string) ($body['text'] ?? $body['body'] ?? ''));
        if ($text === '') {
            throw new RuntimeException('VALIDATION_EMPTY');
        }
        $now = date('Y-m-d H:i:s');
        $author = trim(
            ((string) ($user['first_name'] ?? '')) . ' ' . ((string) ($user['last_name'] ?? ''))
        );
        if ($author === '') {
            $author = 'دفتر نماینده';
        }
        $responses = $this->decodeList($row['responses_json'] ?? null);
        $responses[] = ['text' => $text, 'at' => $now, 'author' => $author];
        $timeline = $this->decodeList($row['timeline_json'] ?? null);
        $timeline[] = [
            'title' => 'ارسال پاسخ به شهروند',
            'at' => $now,
            'kind' => 'response',
            'description' => mb_substr($text, 0, 200),
        ];
        $this->cases->update($id, [
            'status' => 'responded',
            'responses_json' => json_encode($responses, JSON_UNESCAPED_UNICODE),
            'timeline_json' => json_encode($timeline, JSON_UNESCAPED_UNICODE),
        ]);
        $fresh = $this->cases->findById($id) ?? $row;
        $citizenId = (int) ($fresh['citizen_user_id'] ?? 0);
        if ($citizenId > 0) {
            $this->notifications?->notifyUser(
                $citizenId,
                'citizens',
                'پاسخ دفتر نماینده',
                mb_substr($text, 0, 160),
                'request',
                (string) $id,
                'case-response:' . $id . ':' . time(),
                'notifyOnRequests',
            );
        }
        return $this->serialize($fresh);
    }

    public function addNote(array $user, int $id, array $body): array
    {
        $row = $this->requireManaged($user, $id);
        $text = trim((string) ($body['text'] ?? $body['body'] ?? ''));
        if ($text === '') {
            throw new RuntimeException('VALIDATION_EMPTY');
        }
        $now = date('Y-m-d H:i:s');
        $notes = $this->decodeList($row['notes_json'] ?? null);
        $notes[] = ['text' => $text, 'at' => $now];
        $timeline = $this->decodeList($row['timeline_json'] ?? null);
        $timeline[] = [
            'title' => 'ثبت یادداشت داخلی',
            'at' => $now,
            'kind' => 'note',
            'description' => mb_substr($text, 0, 200),
        ];
        $this->cases->update($id, [
            'notes_json' => json_encode($notes, JSON_UNESCAPED_UNICODE),
            'timeline_json' => json_encode($timeline, JSON_UNESCAPED_UNICODE),
        ]);
        return $this->serialize($this->cases->findById($id) ?? $row);
    }

    public function refer(array $user, int $id, array $body): array
    {
        $row = $this->requireManaged($user, $id);
        $org = trim((string) ($body['organization'] ?? $body['referredTo'] ?? ''));
        if ($org === '') {
            throw new RuntimeException('ORG_REQUIRED');
        }
        $now = date('Y-m-d H:i:s');
        $timeline = $this->decodeList($row['timeline_json'] ?? null);
        $timeline[] = [
            'title' => 'ارجاع به ' . $org,
            'at' => $now,
            'kind' => 'referral',
        ];
        $this->cases->update($id, [
            'status' => 'following',
            'referred_to' => mb_substr($org, 0, 200),
            'timeline_json' => json_encode($timeline, JSON_UNESCAPED_UNICODE),
        ]);
        return $this->serialize($this->cases->findById($id) ?? $row);
    }

    private function requireManaged(array $user, int $id): array
    {
        $row = $this->cases->findById($id);
        if ($row === null) {
            throw new RuntimeException('CASE_NOT_FOUND');
        }
        $this->assertCanManage($user, $row);
        return $row;
    }

    private function assertCanManage(array $user, array $row): void
    {
        $role = (string) ($user['role'] ?? '');
        if ($role === 'admin') {
            return;
        }
        $repId = $this->resolveOfficeRepId($user);
        if ((int) $row['rep_user_id'] !== $repId) {
            throw new RuntimeException('FORBIDDEN');
        }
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

    /** @param array<string, mixed> $row */
    private function serialize(array $row): array
    {
        $createdAt = (string) ($row['created_at'] ?? '');
        $timeline = [];
        foreach ($this->decodeList($row['timeline_json'] ?? null) as $event) {
            $at = (string) ($event['at'] ?? '');
            $timeline[] = [
                'title' => (string) ($event['title'] ?? ''),
                'at' => $at,
                'dateLabel' => $this->formatDateLabel($at),
                'description' => (string) ($event['description'] ?? ''),
                'kind' => (string) ($event['kind'] ?? 'status'),
            ];
        }
        $responses = [];
        foreach ($this->decodeList($row['responses_json'] ?? null) as $item) {
            $at = (string) ($item['at'] ?? '');
            $responses[] = [
                'text' => (string) ($item['text'] ?? ''),
                'at' => $at,
                'dateLabel' => $this->formatDateLabel($at),
                'author' => (string) ($item['author'] ?? 'دفتر نماینده'),
            ];
        }
        $notes = [];
        foreach ($this->decodeList($row['notes_json'] ?? null) as $item) {
            $at = (string) ($item['at'] ?? '');
            $notes[] = [
                'text' => (string) ($item['text'] ?? ''),
                'at' => $at,
                'dateLabel' => $this->formatDateLabel($at),
            ];
        }

        return [
            'id' => (int) $row['id'],
            'trackingCode' => (string) $row['tracking_code'],
            'repUserId' => (int) $row['rep_user_id'],
            'citizenUserId' => $row['citizen_user_id'] !== null ? (int) $row['citizen_user_id'] : null,
            'citizenName' => (string) $row['citizen_name'],
            'citizenPhone' => (string) ($row['citizen_phone'] ?? ''),
            'citizenCity' => (string) ($row['citizen_city'] ?? ''),
            'title' => (string) $row['title'],
            'description' => (string) $row['description'],
            'category' => (string) ($row['category'] ?? 'عمومی'),
            'location' => (string) ($row['location'] ?? ''),
            'status' => (string) $row['status'],
            'referredTo' => (string) ($row['referred_to'] ?? ''),
            'responses' => $responses,
            'notes' => $notes,
            'timeline' => $timeline,
            'createdAt' => $createdAt,
            'createdAtLabel' => $this->formatDateLabel($createdAt),
        ];
    }

    /** @return list<array<string, mixed>> */
    private function decodeList(mixed $raw): array
    {
        if ($raw === null || $raw === '') {
            return [];
        }
        if (is_array($raw)) {
            return $raw;
        }
        $decoded = json_decode((string) $raw, true);
        return is_array($decoded) ? $decoded : [];
    }

    private function statusLabel(string $status): string
    {
        return match ($status) {
            'pending' => 'جدید',
            'reviewing' => 'در حال بررسی',
            'following' => 'در حال پیگیری',
            'responded' => 'پاسخ داده شده',
            'closed' => 'بسته شده',
            default => $status,
        };
    }

    private function formatDateLabel(string $datetime): string
    {
        if ($datetime === '') {
            return '';
        }
        $ts = strtotime($datetime);
        if ($ts === false) {
            return $datetime;
        }
        return date('Y-m-d H:i', $ts);
    }

    private function nullableTrim(mixed $value, int $max): ?string
    {
        if ($value === null) {
            return null;
        }
        $text = trim((string) $value);
        if ($text === '') {
            return null;
        }
        return mb_substr($text, 0, $max);
    }
}
