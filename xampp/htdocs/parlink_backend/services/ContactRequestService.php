<?php

declare(strict_types=1);

namespace Parlink\Services;

use Parlink\Models\ContactRequest;
use Parlink\Utils\Jalali;
use PDO;
use RuntimeException;

final class ContactRequestService
{
    private const SUBJECTS = [
        'meeting' => 'درخواست ملاقات',
        'issue' => 'پیگیری یک مسئله',
        'consultation' => 'درخواست مشاوره',
        'report' => 'ارائه گزارش',
        'other' => 'سایر',
    ];

    private const PRIORITIES = ['normal', 'important', 'urgent'];

    private const STATUSES = [
        'pending_review',
        'under_review',
        'accepted',
        'needs_info',
        'rejected',
        'done',
    ];

    public function __construct(
        private readonly ContactRequest $requests,
        private readonly PDO $db,
        private readonly ?NotificationService $notifications = null,
        private readonly array $config = [],
    ) {
    }

    /** @param array<string, mixed> $body */
    public function create(int $userId, array $body): array
    {
        $repId = (int) ($body['representativeId'] ?? 0);
        if ($repId <= 0 || !$this->isActiveRepresentative($repId)) {
            throw new RuntimeException('REP_NOT_FOUND');
        }

        $repStmt = $this->db->prepare('SELECT id, role, city_id, electoral_district FROM users WHERE id = ? LIMIT 1');
        $repStmt->execute([$repId]);
        $repUser = $repStmt->fetch(\PDO::FETCH_ASSOC);
        $isCouncil = ($repUser && ($repUser['role'] ?? '') === 'council_member') || (($body['scope'] ?? '') === 'council');
        $scope = $isCouncil ? 'council' : 'parliament';

        $councilMemberId = isset($body['councilMemberId']) && is_numeric($body['councilMemberId'])
            ? (int) $body['councilMemberId']
            : null;
        if ($isCouncil && $councilMemberId === null) {
            $cmStmt = $this->db->prepare('SELECT id FROM council_members WHERE user_id = ? LIMIT 1');
            $cmStmt->execute([$repId]);
            $councilMemberId = (int) ($cmStmt->fetchColumn() ?: 0) ?: null;
        }

        $subject = strtolower(trim((string) ($body['subject'] ?? 'other')));
        if (!isset(self::SUBJECTS[$subject])) {
            throw new RuntimeException('INVALID_SUBJECT');
        }

        $priority = strtolower(trim((string) ($body['priority'] ?? 'normal')));
        if (!in_array($priority, self::PRIORITIES, true)) {
            throw new RuntimeException('INVALID_PRIORITY');
        }

        $description = trim((string) ($body['description'] ?? ''));
        if ($description === '' || mb_strlen($description) > 4000) {
            throw new RuntimeException('INVALID_DESCRIPTION');
        }

        $city = trim((string) ($body['city'] ?? ''));
        $district = trim((string) ($body['district'] ?? ''));
        $attachments = $this->normalizeAttachments($body['attachments'] ?? []);

        $now = date('Y-m-d H:i:s');
        $timeline = [
            ['title' => 'درخواست ثبت شد', 'at' => $now],
            ['title' => $isCouncil ? 'در انتظار بررسی توسط دفتر شورا' : 'در انتظار بررسی توسط دفتر نماینده', 'at' => $now],
        ];

        $prefix = $isCouncil ? 'CS' : 'PR';
        $seq = $this->requests->nextTrackingSequence($prefix);
        $jy = $this->currentJalaliYear();
        $tracking = sprintf('%s-%d-%05d', $prefix, $jy, $seq);

        $id = $this->requests->create([
            'trackingCode' => $tracking,
            'scope' => $scope,
            'userId' => $userId,
            'representativeId' => $repId,
            'councilMemberId' => $councilMemberId,
            'subject' => $subject,
            'description' => $description,
            'priority' => $priority,
            'city' => $city !== '' ? $city : null,
            'district' => $district !== '' ? $district : null,
            'attachments' => $attachments,
            'status' => 'pending_review',
            'timeline' => $timeline,
        ]);

        $row = $this->requests->findById($id);
        if ($row === null) {
            throw new RuntimeException('REQUEST_NOT_FOUND');
        }
        $this->notifications?->notifyOfficeStaff(
            $repId,
            'citizens',
            $isCouncil ? 'درخواست ارتباط جدید شورای شهر' : 'درخواست ارتباط جدید',
            'پیگیری ' . $tracking . ' — ' . (self::SUBJECTS[$subject] ?? $subject),
            'contact',
            (string) $id,
            'contact:' . $id,
            'notifyOnRequests',
        );
        return $this->serialize($row);
    }

    /** @return list<array<string, mixed>> */
    public function mine(int $userId): array
    {
        return array_map([$this, 'serialize'], $this->requests->listForUser($userId));
    }

    public function detail(array $user, int $id): array
    {
        $row = $this->requests->findById($id);
        if ($row === null) {
            throw new RuntimeException('REQUEST_NOT_FOUND');
        }
        $this->assertCanView($user, $row);
        return $this->serialize($row);
    }

    /** @return list<array<string, mixed>> */
    public function inbox(array $user): array
    {
        $repId = $this->resolveOfficeRepId($user);
        return array_map([$this, 'serialize'], $this->requests->listForRepresentative($repId));
    }

    /** @param array<string, mixed> $body */
    public function review(array $user, int $id, array $body): array
    {
        $repId = $this->resolveOfficeRepId($user);
        $row = $this->requests->findById($id);
        if ($row === null) {
            throw new RuntimeException('REQUEST_NOT_FOUND');
        }
        if ((int) $row['representative_id'] !== $repId && ($user['role'] ?? '') !== 'admin') {
            throw new RuntimeException('FORBIDDEN');
        }

        $status = strtolower(trim((string) ($body['status'] ?? '')));
        if (!in_array($status, self::STATUSES, true) || $status === 'pending_review') {
            throw new RuntimeException('INVALID_STATUS');
        }

        $note = trim((string) ($body['note'] ?? $body['response'] ?? ''));
        if ($status === 'rejected' && $note === '') {
            throw new RuntimeException('REJECT_REASON_REQUIRED');
        }
        if ($status === 'needs_info' && $note === '') {
            throw new RuntimeException('INFO_NOTE_REQUIRED');
        }

        $scheduled = trim((string) ($body['scheduledLabel'] ?? $body['scheduledTimeLabel'] ?? ''));
        $now = date('Y-m-d H:i:s');
        $timeline = $this->decodeTimeline($row['timeline_json'] ?? null);
        $timeline[] = [
            'title' => $this->statusTimelineTitle($status),
            'at' => $now,
        ];
        if ($scheduled !== '') {
            $timeline[] = [
                'title' => 'زمان ارتباط: ' . $scheduled,
                'at' => $now,
            ];
        }

        $response = $note !== '' ? $note : ($row['representative_response'] ?? null);
        $this->requests->updateReview(
            $id,
            $status,
            is_string($response) ? $response : null,
            $scheduled !== '' ? $scheduled : ($row['scheduled_label'] ?? null),
            $timeline,
        );

        $fresh = $this->requests->findById($id);
        if ($fresh === null) {
            throw new RuntimeException('REQUEST_NOT_FOUND');
        }
        $citizenId = (int) ($fresh['user_id'] ?? 0);
        $statusFa = $this->statusTimelineTitle($status);
        $this->notifications?->notifyUser(
            $citizenId,
            'citizens',
            'به‌روزرسانی درخواست ارتباط',
            $statusFa . ' — ' . (string) ($fresh['tracking_code'] ?? $id),
            'contact',
            (string) $id,
            'contact:' . $id . ':' . $status,
            'notifyOnRequests',
        );
        return $this->serialize($fresh);
    }

    /**
     * آپلود یک فایل پیوست — قبل از ثبت درخواست.
     *
     * @return array{name:string,url:string,mime:string,size:int}
     */
    public function uploadAttachment(int $userId, array $file): array
    {
        $this->requireUserExists($userId);

        if (($file['error'] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_OK) {
            throw new RuntimeException('ATTACHMENT_UPLOAD_FAILED');
        }
        $tmpPath = (string) ($file['tmp_name'] ?? '');
        if ($tmpPath === '' || !is_uploaded_file($tmpPath)) {
            throw new RuntimeException('ATTACHMENT_UPLOAD_FAILED');
        }

        $maxBytes = 8 * 1024 * 1024;
        $size = (int) ($file['size'] ?? 0);
        if ($size <= 0 || $size > $maxBytes) {
            throw new RuntimeException('ATTACHMENT_TOO_LARGE');
        }

        $finfo = new \finfo(FILEINFO_MIME_TYPE);
        $mime = $finfo->file($tmpPath) ?: '';
        $ext = match ($mime) {
            'image/jpeg' => 'jpg',
            'image/png' => 'png',
            'image/webp' => 'webp',
            'application/pdf' => 'pdf',
            'application/msword' => 'doc',
            'application/vnd.openxmlformats-officedocument.wordprocessingml.document' => 'docx',
            default => throw new RuntimeException('ATTACHMENT_INVALID_TYPE'),
        };

        $uploadDir = dirname(__DIR__) . '/uploads/contact-attachments';
        if (!is_dir($uploadDir) && !mkdir($uploadDir, 0775, true) && !is_dir($uploadDir)) {
            throw new RuntimeException('ATTACHMENT_UPLOAD_FAILED');
        }

        $original = basename((string) ($file['name'] ?? ('file.' . $ext)));
        $safeName = preg_replace('/[^\p{L}\p{N}\.\-_]+/u', '_', $original) ?: ('file.' . $ext);
        $safeName = mb_substr($safeName, 0, 80);
        $filename = 'u' . $userId . '_' . time() . '_' . bin2hex(random_bytes(3)) . '.' . $ext;
        $target = $uploadDir . DIRECTORY_SEPARATOR . $filename;
        if (!move_uploaded_file($tmpPath, $target)) {
            throw new RuntimeException('ATTACHMENT_UPLOAD_FAILED');
        }

        $baseUrl = rtrim((string) ($this->config['public']['base_url'] ?? 'https://parlinkapp.ir'), '/');
        $url = $baseUrl . '/uploads/contact-attachments/' . $filename;

        return [
            'name' => $safeName,
            'url' => $url,
            'mime' => $mime,
            'size' => $size,
        ];
    }

    private function requireUserExists(int $userId): void
    {
        $stmt = $this->db->prepare('SELECT id FROM users WHERE id = :id AND deleted_at IS NULL LIMIT 1');
        $stmt->execute(['id' => $userId]);
        if (!(bool) $stmt->fetchColumn()) {
            throw new RuntimeException('USER_NOT_FOUND');
        }
    }

    /** @return list<array{name:string,url:?string,mime:?string,size:?int}> */
    private function normalizeAttachments(mixed $raw): array
    {
        if (!is_array($raw)) {
            return [];
        }
        $out = [];
        foreach ($raw as $item) {
            if (is_string($item)) {
                $label = trim($item);
                if ($label !== '') {
                    $out[] = ['name' => mb_substr($label, 0, 120), 'url' => null, 'mime' => null, 'size' => null];
                }
            } elseif (is_array($item)) {
                $name = trim((string) ($item['name'] ?? ''));
                $url = trim((string) ($item['url'] ?? ''));
                if ($name === '' && $url === '') {
                    continue;
                }
                if ($name === '') {
                    $name = basename(parse_url($url, PHP_URL_PATH) ?: 'پیوست');
                }
                $out[] = [
                    'name' => mb_substr($name, 0, 120),
                    'url' => $url !== '' ? $url : null,
                    'mime' => isset($item['mime']) ? (string) $item['mime'] : null,
                    'size' => isset($item['size']) ? (int) $item['size'] : null,
                ];
            }
            if (count($out) >= 5) {
                break;
            }
        }
        return $out;
    }

    private function assertCanView(array $user, array $row): void
    {
        $uid = (int) ($user['id'] ?? 0);
        $role = (string) ($user['role'] ?? '');
        if ((int) $row['user_id'] === $uid) {
            return;
        }
        if ($role === 'admin') {
            return;
        }
        try {
            $repId = $this->resolveOfficeRepId($user);
            if ((int) $row['representative_id'] === $repId) {
                return;
            }
        } catch (RuntimeException) {
            // fall through
        }
        throw new RuntimeException('FORBIDDEN');
    }

    private function resolveOfficeRepId(array $user): int
    {
        $role = (string) ($user['role'] ?? '');
        $uid = (int) ($user['id'] ?? 0);
        if ($role === 'representative' || $role === 'council_member') {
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
             WHERE id = :id AND role IN ('representative', 'council_member') AND is_active = 1 AND deleted_at IS NULL
             LIMIT 1"
        );
        $stmt->execute(['id' => $userId]);
        return (bool) $stmt->fetchColumn();
    }

    /** @param array<string, mixed> $row */
    private function serialize(array $row): array
    {
        $subject = (string) ($row['subject'] ?? 'other');
        $attachments = [];
        if (!empty($row['attachments_json'])) {
            $decoded = json_decode((string) $row['attachments_json'], true);
            if (is_array($decoded)) {
                foreach ($decoded as $item) {
                    if (is_string($item)) {
                        $attachments[] = [
                            'name' => $item,
                            'url' => null,
                            'mime' => null,
                            'size' => null,
                        ];
                    } elseif (is_array($item)) {
                        $attachments[] = [
                            'name' => (string) ($item['name'] ?? 'پیوست'),
                            'url' => isset($item['url']) ? (string) $item['url'] : null,
                            'mime' => isset($item['mime']) ? (string) $item['mime'] : null,
                            'size' => isset($item['size']) ? (int) $item['size'] : null,
                        ];
                    }
                }
            }
        }

        $repName = trim(
            ((string) ($row['rep_first_name'] ?? '')) . ' ' . ((string) ($row['rep_last_name'] ?? ''))
        );
        $citizenName = trim(
            ((string) ($row['citizen_first_name'] ?? '')) . ' ' . ((string) ($row['citizen_last_name'] ?? ''))
        );

        $createdAt = (string) ($row['created_at'] ?? '');
        $timeline = [];
        foreach ($this->decodeTimeline($row['timeline_json'] ?? null) as $event) {
            $at = (string) ($event['at'] ?? '');
            $timeline[] = [
                'title' => (string) ($event['title'] ?? ''),
                'at' => $at,
                'dateLabel' => $this->formatDateLabel($at),
            ];
        }

        $scope = (string) ($row['scope'] ?? (($row['rep_role'] ?? '') === 'council_member' ? 'council' : 'parliament'));
        $isCouncil = $scope === 'council';

        return [
            'id' => (int) $row['id'],
            'scope' => $scope,
            'isCouncil' => $isCouncil,
            'trackingCode' => (string) $row['tracking_code'],
            'trackingNumber' => (string) $row['tracking_code'],
            'channelLabel' => $isCouncil ? ('شورای اسلامی شهر ' . ($row['council_city_name'] ?? '')) : 'مجلس شورای اسلامی',
            'userId' => (int) $row['user_id'],
            'representativeId' => (int) $row['representative_id'],
            'councilMemberId' => isset($row['council_member_id']) && $row['council_member_id'] !== null ? (int)$row['council_member_id'] : null,
            'representativeName' => $repName !== '' ? $repName : ($isCouncil ? 'عضو شورا' : 'نماینده'),
            'representativeRole' => $isCouncil ? ((string)($row['council_member_role'] ?? 'عضو شورای اسلامی شهر')) : 'نماینده مجلس شورای اسلامی',
            'councilCommission' => $row['council_commission'] ?? null,
            'district' => (string) ($row['district'] ?: ($row['rep_district'] ?? '')),
            'subject' => $subject,
            'subjectLabel' => self::SUBJECTS[$subject] ?? $subject,
            'description' => (string) $row['description'],
            'priority' => (string) $row['priority'],
            'city' => (string) ($row['city'] ?? ''),
            'status' => (string) $row['status'],
            'attachments' => $attachments,
            'timeline' => $timeline,
            'representativeResponse' => $row['representative_response'] !== null
                ? (string) $row['representative_response']
                : null,
            'scheduledLabel' => $row['scheduled_label'] !== null
                ? (string) $row['scheduled_label']
                : null,
            'citizenName' => $citizenName !== '' ? $citizenName : null,
            'citizenPhone' => isset($row['citizen_phone']) ? (string) $row['citizen_phone'] : null,
            'createdAt' => $createdAt,
            'createdAtLabel' => $this->formatDateLabel($createdAt),
        ];
    }

    /** @return list<array{title?:string,at?:string}> */
    private function decodeTimeline(mixed $raw): array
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

    private function statusTimelineTitle(string $status): string
    {
        return match ($status) {
            'under_review' => 'در حال بررسی توسط دفتر نماینده',
            'accepted' => 'پذیرفته شد',
            'needs_info' => 'نیازمند اطلاعات بیشتر',
            'rejected' => 'رد شد',
            'done' => 'انجام شد',
            default => 'وضعیت به‌روز شد',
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
        // Approximate Jalali from Gregorian using existing util when possible.
        $g = date('Y-m-d', $ts);
        // Fallback: Gregorian digits converted for display consistency.
        return Jalali::toEnglishDigits($g);
    }

    private function currentJalaliYear(): int
    {
        // Rough Jalali year from Gregorian (good enough for tracking prefix).
        $gy = (int) date('Y');
        $gm = (int) date('n');
        $gd = (int) date('j');
        $g_d_m = [0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334];
        $gy2 = $gy - 1600;
        $gd2 = $g_d_m[$gm - 1] + $gd;
        if ($gm > 2 && (($gy % 4 === 0 && $gy % 100 !== 0) || $gy % 400 === 0)) {
            $gd2++;
        }
        $gDayNo = 365 * $gy2 + intdiv($gy2 + 3, 4) - intdiv($gy2 + 99, 100) + intdiv($gy2 + 399, 400) - 80 + $gd2;
        $jy = 979 + 33 * intdiv($gDayNo, 12053);
        $gDayNo %= 12053;
        $jy += 4 * intdiv($gDayNo, 1461);
        $gDayNo %= 1461;
        if ($gDayNo >= 366) {
            $jy += intdiv($gDayNo - 1, 365);
        }
        return $jy;
    }
}
