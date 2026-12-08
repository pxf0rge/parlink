<?php

declare(strict_types=1);

namespace Parlink\Services;

use Parlink\Models\MediaInterviewRequest;
use Parlink\Models\MediaOrganization;
use Parlink\Models\MediaPost;
use PDO;
use RuntimeException;

/**
 * ارتباط نماینده با رسانه‌ها:
 *  - رسانه تأییدشده درخواست مصاحبه می‌دهد
 *  - پس از تأیید/زمان‌بندی نماینده، رسانه می‌تواند مصاحبه را به‌عنوان پست رسانه منتشر کند
 */
final class MediaInterviewService
{
    private const MEDIA_TYPE_LABELS = [
        'news_agency' => 'خبرگزاری',
        'newspaper' => 'روزنامه',
        'web_news' => 'پایگاه خبری',
        'publication' => 'نشریه',
        'magazine' => 'مجله',
        'radio' => 'رادیو',
        'tv' => 'تلویزیون',
        'local' => 'رسانه محلی',
        'other' => 'سایر',
    ];

    public function __construct(
        private readonly MediaInterviewRequest $interviews,
        private readonly MediaOrganization $media,
        private readonly MediaPost $posts,
        private readonly PDO $db,
        private readonly ?NotificationService $notifications = null,
        private readonly ?NetworkService $network = null,
    ) {
    }

    public function createRequest(int $userId, array $body): array
    {
        $media = $this->media->findByOwnerLatest($userId);
        if ($media === null) {
            throw new RuntimeException('MEDIA_NOT_FOUND');
        }
        if (($media['verification_status'] ?? '') !== 'approved') {
            throw new RuntimeException('MEDIA_NOT_VERIFIED');
        }

        $repUserId = (int) ($body['repUserId'] ?? 0);
        if ($repUserId <= 0) {
            throw new RuntimeException('REP_NOT_SELECTED');
        }

        $activeStmt = $this->db->prepare(
            "SELECT COUNT(*) FROM media_interviews
             WHERE media_id = :mid AND rep_user_id = :rid
               AND status IN ('pending', 'approved', 'scheduled')"
        );
        $activeStmt->execute(['mid' => (int) $media['id'], 'rid' => $repUserId]);
        if ((int) $activeStmt->fetchColumn() > 0) {
            throw new RuntimeException('INTERVIEW_ACTIVE_EXISTS');
        }

        $type = (string) ($body['interviewType'] ?? 'in_person');
        if (!in_array($type, ['in_person', 'phone', 'online', 'written'], true)) {
            throw new RuntimeException('INTERVIEW_INVALID_TYPE');
        }

        $subject = trim((string) ($body['subject'] ?? ''));
        if ($subject === '') {
            throw new RuntimeException('VALIDATION_EMPTY');
        }

        $id = $this->interviews->create([
            'mediaId' => (int) $media['id'],
            'repUserId' => $repUserId,
            'interviewType' => $type,
            'subject' => $subject,
            'questions' => trim((string) ($body['questions'] ?? '')),
            'preferredLabel' => trim((string) ($body['preferredLabel'] ?? '')),
        ]);
        $this->notifications?->notifyOfficeStaff(
            $repUserId,
            'citizens',
            'درخواست مصاحبه رسانه',
            ((string) ($media['name'] ?? 'رسانه')) . ' — ' . $subject,
            'media',
            (string) $id,
            'media:' . $id,
            'notifyOnRequests',
        );
        return $this->present($this->interviews->findById($id) ?? []);
    }

    public function myRequests(int $userId): array
    {
        $media = $this->media->findByOwnerLatest($userId);
        if ($media === null) {
            return [];
        }
        return array_map([$this, 'present'], $this->interviews->listForMedia((int) $media['id']));
    }

    /** صف رسانه‌ها برای دفتر نماینده (نماینده یا مسئول دفتر). */
    public function officeInbox(array $user): array
    {
        $repId = $this->resolveOfficeRepId($user);
        return array_map(
            [$this, 'present'],
            $this->interviews->listForRepresentative($repId)
        );
    }

    /** @deprecated use officeInbox */
    public function requestsForRepresentative(int $repUserId): array
    {
        return array_map(
            [$this, 'present'],
            $this->interviews->listForRepresentative($repUserId)
        );
    }

    public function publishedInterviews(): array
    {
        return array_map([$this, 'present'], $this->interviews->listPublished());
    }

    public function officeReview(array $user, int $requestId, array $body): array
    {
        $repUserId = $this->resolveOfficeRepId($user);
        $request = $this->interviews->findById($requestId);
        if ($request === null || (int) $request['rep_user_id'] !== $repUserId) {
            throw new RuntimeException('INTERVIEW_NOT_FOUND');
        }
        $status = (string) ($body['status'] ?? '');
        if (!in_array($status, ['approved', 'scheduled', 'rejected'], true)) {
            throw new RuntimeException('INTERVIEW_INVALID_STATUS');
        }

        $note = isset($body['note']) ? trim((string) $body['note']) : '';
        if ($status === 'rejected' && $note === '') {
            throw new RuntimeException('REJECT_REASON_REQUIRED');
        }

        $this->interviews->update($requestId, [
            'status' => $status,
            'appointment_label' => isset($body['appointmentLabel'])
                ? trim((string) $body['appointmentLabel'])
                : null,
            'rep_note' => $note !== '' ? $note : null,
        ]);
        $fresh = $this->interviews->findById($requestId) ?? [];
        $mediaId = (int) ($fresh['media_id'] ?? 0);
        $ownerId = 0;
        if ($mediaId > 0) {
            $mediaRow = $this->media->findById($mediaId);
            $ownerId = (int) ($mediaRow['user_id'] ?? 0);
        }
        $statusFa = match ($status) {
            'approved' => 'تأیید شد',
            'scheduled' => 'زمان‌بندی شد',
            'rejected' => 'رد شد',
            default => $status,
        };
        if ($ownerId > 0) {
            $this->notifications?->notifyUser(
                $ownerId,
                'citizens',
                'پاسخ به درخواست مصاحبه',
                $statusFa . ' — ' . (string) ($fresh['subject'] ?? ''),
                'media',
                (string) $requestId,
                'media:' . $requestId . ':' . $status,
                'notifyOnRequests',
            );
        }
        return $this->present($fresh);
    }

    /** @deprecated use officeReview */
    public function reviewByRep(int $repUserId, int $requestId, array $body): array
    {
        return $this->officeReview(
            ['id' => $repUserId, 'role' => 'representative'],
            $requestId,
            $body
        );
    }

    /** انتشار مصاحبه توسط رسانه — به‌عنوان پست رسانه (نه پست نماینده). */
    public function publishByMedia(int $userId, int $requestId, array $body): array
    {
        $media = $this->media->findByOwnerLatest($userId);
        if ($media === null) {
            throw new RuntimeException('MEDIA_NOT_FOUND');
        }
        $request = $this->interviews->findById($requestId);
        if ($request === null || (int) $request['media_id'] !== (int) $media['id']) {
            throw new RuntimeException('INTERVIEW_NOT_FOUND');
        }
        if (!in_array($request['status'], ['approved', 'scheduled'], true)) {
            throw new RuntimeException('INTERVIEW_NOT_APPROVED');
        }

        $repName = trim(($request['rep_first_name'] ?? '') . ' ' . ($request['rep_last_name'] ?? ''));
        $repTag = $repName !== '' ? " ($repName)" : '';
        $postBody = "🎙️ مصاحبه با نماینده{$repTag} — " . (string) $request['subject'] . "\n\n" . $text;
        $postId = $this->posts->create((int) $media['id'], $postBody, null);

        $this->interviews->update($requestId, [
            'status' => 'published',
            'published_post_id' => $postId,
        ]);

        if ($this->network !== null) {
            try {
                $this->network->publishInterviewMessage(
                    $userId,
                    (int) $media['id'],
                    (string) ($media['name'] ?? 'رسانه'),
                    $repName,
                    (string) $request['subject'],
                    $text,
                    (string) ($media['province'] ?? '')
                );
            } catch (\Throwable $e) {
                error_log('Failed to broadcast interview to people network: ' . $e->getMessage());
            }
        }

        return $this->present($this->interviews->findById($requestId) ?? []);
    }

    private function resolveOfficeRepId(array $user): int
    {
        $role = (string) ($user['role'] ?? '');
        $uid = (int) ($user['id'] ?? 0);
        if ($role === 'representative' || $role === 'admin') {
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
        throw new RuntimeException('FORBIDDEN');
    }

    /** @param array<string, mixed> $row */
    private function present(array $row): array
    {
        if ($row === []) {
            return [];
        }
        $mediaType = (string) ($row['media_type'] ?? '');
        $createdAt = (string) ($row['created_at'] ?? '');
        $ts = $createdAt !== '' ? strtotime($createdAt) : false;

        return [
            'id' => (int) $row['id'],
            'mediaId' => (int) ($row['media_id'] ?? 0),
            'mediaName' => (string) ($row['media_name'] ?? ''),
            'mediaType' => $mediaType,
            'mediaTypeLabel' => self::MEDIA_TYPE_LABELS[$mediaType] ?? ($mediaType !== '' ? $mediaType : 'رسانه'),
            'repUserId' => (int) ($row['rep_user_id'] ?? 0),
            'interviewType' => (string) ($row['interview_type'] ?? 'in_person'),
            'subject' => (string) ($row['subject'] ?? ''),
            'questions' => (string) ($row['questions'] ?? ''),
            'preferredLabel' => (string) ($row['preferred_label'] ?? ''),
            'status' => (string) ($row['status'] ?? 'pending'),
            'appointmentLabel' => (string) ($row['appointment_label'] ?? ''),
            'note' => (string) ($row['rep_note'] ?? ''),
            'publishedPostId' => isset($row['published_post_id']) && $row['published_post_id'] !== null
                ? (int) $row['published_post_id']
                : null,
            'createdAt' => $createdAt,
            'createdAtLabel' => $ts === false ? $createdAt : date('Y-m-d', $ts),
        ];
    }
}
