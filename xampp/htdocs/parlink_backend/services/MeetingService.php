<?php

declare(strict_types=1);

namespace Parlink\Services;

use Parlink\Models\Meeting;
use Parlink\Models\User;
use Parlink\Utils\Jalali;
use RuntimeException;

final class MeetingService
{
    public function __construct(
        private readonly Meeting $meetingModel,
        private readonly NotificationService $notificationService,
    ) {
    }

    public function createRequest(array $user, array $body): array
    {
        $citizenId = (int) $user['id'];
        $repUserId = (int) ($body['rep_user_id'] ?? $body['repUserId'] ?? 0);
        if ($repUserId <= 0) {
            // Default to representative user if not provided
            $repUserId = 1;
        }

        if ($this->meetingModel->hasPendingRequest($citizenId, $repUserId)) {
            throw new RuntimeException('شما در حال حاضر یک درخواست ملاقات در انتظار بررسی با این نماینده دارید. ثبت درخواست جدید تنها پس از تعیین تکلیف (تأیید یا رد) درخواست قبلی امکان‌پذیر است.', 400);
        }

        $method = $body['method'] ?? 'in_person';
        if (!in_array($method, ['in_person', 'phone', 'online'], true)) {
            $method = 'in_person';
        }

        $subject = trim((string) ($body['subject'] ?? 'درخواست ملاقات با نماینده'));
        $note = isset($body['note']) ? trim((string) $body['note']) : null;
        $attachmentUrl = isset($body['attachment_url']) ? trim((string) $body['attachment_url']) : null;
        $meetingDay = $this->normalizeDateToSql($body['meeting_day'] ?? null);
        $meetingSlot = isset($body['meeting_slot']) ? trim((string) $body['meeting_slot']) : '10:00 - 11:00';

        // Generate friendly request number like 2481..2999
        $randSeq = random_int(2400, 9999);
        $requestNumber = (string) $randSeq;

        $deadlineAt = date('Y-m-d H:i:s', strtotime('+48 hours'));

        $meetingId = $this->meetingModel->create([
            'request_number' => $requestNumber,
            'citizen_user_id' => $citizenId,
            'rep_user_id' => $repUserId,
            'method' => $method,
            'subject' => $subject,
            'note' => $note,
            'attachment_url' => $attachmentUrl,
            'status' => 'pending',
            'meeting_day' => $meetingDay,
            'meeting_slot' => $meetingSlot,
            'deadline_at' => $deadlineAt,
            'coordinator_name' => 'دفتر ارتباطات مردمی',
            'coordinator_phone' => '021-39931',
            'location_address' => 'تهران، بهارستان، ساختمان مراجعات مردمی مجلس شورای اسلامی',
            'online_lobby_room' => 'lobby-' . $requestNumber,
            'reminder_enabled' => 1,
        ]);

        $this->meetingModel->log($meetingId, $citizenId, 'created', 'درخواست ملاقات ثبت شد');

        // Notify representative
        try {
            $this->notificationService->sendNotification(
                $repUserId,
                'درخواست ملاقات جدید',
                "درخواست ملاقات جدید به شماره {$requestNumber} ثبت شد.",
                'meeting',
                (string) $meetingId
            );
        } catch (\Throwable $e) {
            // Ignore notification failure
        }

        return $this->getMeetingDetail($meetingId, $citizenId);
    }

    public function listCitizenMeetings(int $citizenUserId): array
    {
        return $this->meetingModel->listByCitizen($citizenUserId);
    }

    public function hasPendingRequest(int $citizenUserId, ?int $repUserId = null): bool
    {
        return $this->meetingModel->hasPendingRequest($citizenUserId, $repUserId);
    }

    public function getPendingMeeting(int $citizenUserId, ?int $repUserId = null): ?array
    {
        return $this->meetingModel->findPendingByCitizen($citizenUserId, $repUserId);
    }

    public function listRepMeetings(int $repUserId): array
    {
        return $this->meetingModel->listByRep($repUserId);
    }

    public function getMeetingDetail(int $meetingId, int $userId): array
    {
        $meeting = $this->meetingModel->findById($meetingId);
        if (!$meeting) {
            throw new RuntimeException('ملاقات مورد نظر یافت نشد.', 404);
        }
        $meeting['logs'] = $this->meetingModel->logs($meetingId);
        return $meeting;
    }

    public function acceptOffer(int $meetingId, array $user): array
    {
        $userId = (int) $user['id'];
        $meeting = $this->meetingModel->findById($meetingId);
        if (!$meeting) {
            throw new RuntimeException('ملاقات یافت نشد.', 404);
        }

        $fields = ['status' => 'confirmed'];
        if (!empty($meeting['offered_day'])) {
            $fields['meeting_day'] = $meeting['offered_day'];
        }
        if (!empty($meeting['offered_slot'])) {
            $fields['meeting_slot'] = $meeting['offered_slot'];
        }

        $this->meetingModel->update($meetingId, $fields);
        $this->meetingModel->log($meetingId, $userId, 'offer_accepted', 'شهروند زمان پیشنهادی را پذیرفت و ملاقات قطعی شد.');

        return $this->getMeetingDetail($meetingId, $userId);
    }

    public function reschedule(int $meetingId, array $user, array $body): array
    {
        $userId = (int) $user['id'];
        $meeting = $this->meetingModel->findById($meetingId);
        if (!$meeting) {
            throw new RuntimeException('ملاقات یافت نشد.', 404);
        }

        $reason = trim((string) ($body['reason'] ?? 'درخواست تغییر زمان توسط شهروند'));
        $preferredDay = isset($body['meeting_day']) ? $this->normalizeDateToSql((string) $body['meeting_day']) : null;
        $preferredSlot = isset($body['meeting_slot']) ? trim((string) $body['meeting_slot']) : null;

        $fields = [
            'status' => 'pending',
            'reschedule_reason' => $reason,
        ];
        if ($preferredDay) {
            $fields['meeting_day'] = $preferredDay;
        }
        if ($preferredSlot) {
            $fields['meeting_slot'] = $preferredSlot;
        }

        $this->meetingModel->update($meetingId, $fields);
        $this->meetingModel->log($meetingId, $userId, 'reschedule_requested', "درخواست تغییر زمان: $reason");

        return $this->getMeetingDetail($meetingId, $userId);
    }

    public function cancel(int $meetingId, array $user, array $body): array
    {
        $userId = (int) $user['id'];
        $meeting = $this->meetingModel->findById($meetingId);
        if (!$meeting) {
            throw new RuntimeException('ملاقات یافت نشد.', 404);
        }

        $reason = trim((string) ($body['reason'] ?? 'لغو توسط کاربر'));
        $fields = [
            'status' => 'cancelled',
            'cancel_reason' => $reason,
        ];

        $this->meetingModel->update($meetingId, $fields);
        $this->meetingModel->log($meetingId, $userId, 'cancelled', "ملاقات لغو شد: $reason");

        return $this->getMeetingDetail($meetingId, $userId);
    }

    public function repOfferSlot(int $meetingId, array $repUser, array $body): array
    {
        $repUserId = (int) $repUser['id'];
        $meeting = $this->meetingModel->findById($meetingId);
        if (!$meeting) {
            throw new RuntimeException('ملاقات یافت نشد.', 404);
        }

        $offeredDay = $this->normalizeDateToSql($body['offered_day'] ?? $body['day'] ?? null);
        $offeredSlot = trim((string) ($body['offered_slot'] ?? $body['slot'] ?? '11:00 - 12:00'));
        $deadlineAt = isset($body['deadline_at']) ? trim((string) $body['deadline_at']) : date('Y-m-d H:i:s', strtotime('+48 hours'));

        $fields = [
            'status' => 'awaiting_user',
            'offered_day' => $offeredDay,
            'offered_slot' => $offeredSlot,
            'deadline_at' => $deadlineAt,
        ];

        $this->meetingModel->update($meetingId, $fields);
        $this->meetingModel->log($meetingId, $repUserId, 'slot_offered', "دفتر نماینده زمان جدید پیشنهاد داد: $offeredDay ساعت $offeredSlot");

        // Notify citizen
        try {
            $this->notificationService->sendNotification(
                (int) $meeting['citizen_user_id'],
                'پیشنهاد زمان ملاقات',
                "دفتر نماینده زمان {$offeredSlot} روز {$offeredDay} را برای ملاقات پیشنهاد داد.",
                'meeting',
                (string) $meetingId
            );
        } catch (\Throwable $e) {
        }

        return $this->getMeetingDetail($meetingId, $repUserId);
    }

    public function repConfirm(int $meetingId, array $repUser, array $body): array
    {
        $repUserId = (int) $repUser['id'];
        $meeting = $this->meetingModel->findById($meetingId);
        if (!$meeting) {
            throw new RuntimeException('ملاقات یافت نشد.', 404);
        }

        $fields = ['status' => 'confirmed'];
        if (!empty($body['location_address'])) {
            $fields['location_address'] = trim((string) $body['location_address']);
        }
        if (!empty($body['online_lobby_room'])) {
            $fields['online_lobby_room'] = trim((string) $body['online_lobby_room']);
        }
        if (!empty($body['coordinator_name'])) {
            $fields['coordinator_name'] = trim((string) $body['coordinator_name']);
        }
        if (!empty($body['coordinator_phone'])) {
            $fields['coordinator_phone'] = trim((string) $body['coordinator_phone']);
        }

        $this->meetingModel->update($meetingId, $fields);
        $this->meetingModel->log($meetingId, $repUserId, 'confirmed_by_office', 'دفتر نماینده جلسه را تأیید کرد.');

        return $this->getMeetingDetail($meetingId, $repUserId);
    }

    public function findById(int $id): ?array
    {
        return $this->meetingModel->findById($id);
    }

    public function listAllForAdmin(?string $status = null, int $limit = 100): array
    {
        return $this->meetingModel->listAllForAdmin($status, $limit);
    }

    public function adminUpdate(int $id, array $input, int $adminUserId): array
    {
        $fields = [];
        if (!empty($input['status'])) {
            $fields['status'] = $input['status'];
        }
        if (isset($input['meeting_day'])) {
            $fields['meeting_day'] = $this->normalizeDateToSql((string) $input['meeting_day']);
        }
        if (isset($input['meeting_slot'])) {
            $fields['meeting_slot'] = $input['meeting_slot'];
        }
        if (isset($input['location_address'])) {
            $fields['location_address'] = $input['location_address'];
        }
        if (isset($input['online_lobby_room'])) {
            $fields['online_lobby_room'] = $input['online_lobby_room'];
        }

        if (!empty($fields)) {
            $this->meetingModel->update($id, $fields);
            $this->meetingModel->log($id, $adminUserId, 'admin_update', 'مدیر سامانه وضعیت جلسه را به‌روزرسانی کرد.');
        }

        $row = $this->meetingModel->findById($id);
        return $row ?: [];
    }

    public function normalizeDateToSql(?string $input): string
    {
        if ($input === null || trim($input) === '') {
            return date('Y-m-d', strtotime('+3 days'));
        }

        $input = trim($input);

        // 1. If already standard YYYY-MM-DD (e.g. 2026-10-26)
        if (preg_match('/^(\d{4})-(\d{1,2})-(\d{1,2})$/', $input, $m)) {
            $year = (int) $m[1];
            $month = (int) $m[2];
            $day = (int) $m[3];
            if ($year >= 1970 && $year <= 2100 && checkdate($month, $day, $year)) {
                return sprintf('%04d-%02d-%02d', $year, $month, $day);
            }
        }

        // Convert Persian / Arabic digits to English
        $digits = Jalali::toEnglishDigits($input);

        // 2. If Jalali numeric YYYY/MM/DD or YYYY-MM-DD (e.g. 1405/08/04 or 1405-08-04)
        if (preg_match('/(\d{4})[\/\-](\d{1,2})[\/\-](\d{1,2})/', $digits, $m)) {
            $jy = (int) $m[1];
            $jm = (int) $m[2];
            $jd = (int) $m[3];
            if ($jy >= 1300 && $jy <= 1500) {
                $gregorian = Jalali::toGregorianDate(sprintf('%04d/%02d/%02d', $jy, $jm, $jd));
                if ($gregorian !== null) {
                    return $gregorian;
                }
            }
        }

        // 3. Persian textual date (e.g. 'دوشنبه، ۴ آبان ۱۴۰۵' or '۴ آبان ۱۴۰۵')
        $monthMap = [
            'فروردین' => 1, 'اردیبهشت' => 2, 'خرداد' => 3,
            'تیر' => 4, 'مرداد' => 5, 'شهریور' => 6,
            'مهر' => 7, 'آبان' => 8, 'آذر' => 9,
            'دی' => 10, 'بهمن' => 11, 'اسفند' => 12,
        ];

        foreach ($monthMap as $monthName => $monthNum) {
            if (mb_strpos($input, $monthName) !== false) {
                if (preg_match_all('/\d+/', $digits, $numMatches)) {
                    $nums = array_map('intval', $numMatches[0]);
                    $year = null;
                    $day = null;
                    foreach ($nums as $n) {
                        if ($n >= 1300 && $n <= 1500) {
                            $year = $n;
                        } elseif ($n >= 1 && $n <= 31 && $day === null) {
                            $day = $n;
                        }
                    }
                    if ($year !== null && $day !== null) {
                        $gregorian = Jalali::toGregorianDate(sprintf('%04d/%02d/%02d', $year, $monthNum, $day));
                        if ($gregorian !== null) {
                            return $gregorian;
                        }
                    }
                }
                break;
            }
        }

        // Fallback
        return date('Y-m-d', strtotime('+3 days'));
    }
}