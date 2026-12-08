<?php

declare(strict_types=1);

namespace Parlink\Services;

use Parlink\Models\Suggestion;
use Parlink\Models\SuggestionSupport;
use Parlink\Models\User;
use Parlink\Models\City;
use RuntimeException;

final class SuggestionService
{
    public function __construct(
        private readonly User $users,
        private readonly Suggestion $suggestions,
        private readonly NetworkService $network,
        private readonly SuggestionSupport $supports,
        private readonly ?PointsService $points = null,
        private readonly ?City $cities = null,
        private readonly ?NotificationService $notifications = null,
        private readonly ?array $config = null,
    ) {
    }

    public function uploadAttachment(int $userId, array $file): array
    {
        $user = $this->users->findById($userId);
        if ($user === null) {
            throw new RuntimeException('USER_NOT_FOUND');
        }

        $error = (int) ($file['error'] ?? UPLOAD_ERR_NO_FILE);
        if ($error !== UPLOAD_ERR_OK) {
            throw new RuntimeException('ATTACHMENT_UPLOAD_FAILED');
        }

        $tmpPath = (string) ($file['tmp_name'] ?? '');
        if ($tmpPath === '' || !is_uploaded_file($tmpPath)) {
            throw new RuntimeException('ATTACHMENT_INVALID_FILE');
        }

        $size = (int) ($file['size'] ?? 0);
        $maxBytes = 25 * 1024 * 1024; // 25 MB
        if ($size <= 0 || $size > $maxBytes) {
            throw new RuntimeException('ATTACHMENT_FILE_TOO_LARGE');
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

        $uploadDir = dirname(__DIR__) . '/uploads/suggestion-attachments';
        if (!is_dir($uploadDir) && !mkdir($uploadDir, 0775, true) && !is_dir($uploadDir)) {
            throw new RuntimeException('ATTACHMENT_UPLOAD_FAILED');
        }

        $original = basename((string) ($file['name'] ?? ('file.' . $ext)));
        $safeName = preg_replace('/[^\p{L}\p{N}\.\-_]+/u', '_', $original) ?: ('file.' . $ext);
        $safeName = mb_substr($safeName, 0, 80);
        $filename = 'sug_u' . $userId . '_' . time() . '_' . bin2hex(random_bytes(3)) . '.' . $ext;
        $target = $uploadDir . DIRECTORY_SEPARATOR . $filename;
        if (!move_uploaded_file($tmpPath, $target)) {
            throw new RuntimeException('ATTACHMENT_UPLOAD_FAILED');
        }

        $baseUrl = rtrim((string) ($this->config['public']['base_url'] ?? 'https://parlinkapp.ir'), '/');
        $prefix = str_ends_with($baseUrl, '/parlink_backend') ? '' : '/parlink_backend';
        $url = $baseUrl . $prefix . '/uploads/suggestion-attachments/' . $filename;

        return [
            'name' => $safeName,
            'url' => $url,
            'mime' => $mime,
            'size' => $size,
        ];
    }

    public function create(int $userId, array $input): array
    {
        $user = $this->users->findById($userId);
        if ($user === null) {
            throw new RuntimeException('USER_NOT_FOUND');
        }

        $title = trim((string) ($input['title'] ?? ''));
        $description = trim((string) ($input['description'] ?? ''));
        $type = trim((string) ($input['suggestionType'] ?? ''));
        $scope = trim((string) ($input['locationScope'] ?? 'city'));
        $publish = (bool) ($input['publishToPeopleNetwork'] ?? false);

        $errors = [];
        if ($title === '') {
            $errors['title'] = ['عنوان الزامی است.'];
        }
        if ($description === '') {
            $errors['description'] = ['توضیحات الزامی است.'];
        }
        if ($type === '') {
            $errors['suggestionType'] = ['نوع پیشنهاد الزامی است.'];
        }
        $targetRepresentativeId = isset($input['targetRepresentativeId']) && is_numeric($input['targetRepresentativeId']) ? (int) $input['targetRepresentativeId'] : null;
        $targetOfficeName = isset($input['targetOfficeName']) ? trim((string) $input['targetOfficeName']) : null;

        if ($targetRepresentativeId === null || $targetRepresentativeId <= 0) {
            $errors['targetRepresentativeId'] = ['انتخاب نماینده یا دفتر هدف الزامی است.'];
        }
        if ($errors !== []) {
            throw new ValidationException('VALIDATION_FAILED', $errors);
        }

        $related = $input['relatedDomains'] ?? [];
        if (!is_array($related)) {
            $related = [];
        }

        $cityId = null;
        if (isset($input['cityId']) && is_numeric($input['cityId'])) {
            $requestedCityId = (int) $input['cityId'];
            if ($requestedCityId > 0 && $this->cityExists($requestedCityId)) {
                $cityId = $requestedCityId;
            }
        }
        if ($cityId === null && !empty($user['city_id'])) {
            $cityId = (int) $user['city_id'];
        }

        $attachmentUrl = isset($input['attachmentUrl']) ? trim((string) $input['attachmentUrl']) : null;
        $attachmentName = isset($input['attachmentName']) ? trim((string) $input['attachmentName']) : null;
        $attachmentSize = isset($input['attachmentSize']) && is_numeric($input['attachmentSize']) ? (int) $input['attachmentSize'] : null;
        $attachmentMime = isset($input['attachmentMime']) ? trim((string) $input['attachmentMime']) : null;
        $attachments = isset($input['attachments']) && is_array($input['attachments']) ? $input['attachments'] : null;

        $provinceId = isset($input['provinceId']) && is_numeric($input['provinceId']) ? (int) $input['provinceId'] : null;
        $provinceName = isset($input['provinceName']) ? trim((string) $input['provinceName']) : null;
        $cityName = isset($input['cityName']) ? trim((string) $input['cityName']) : null;
        $neighborhoodName = isset($input['neighborhoodName']) ? trim((string) $input['neighborhoodName']) : null;

        $id = $this->suggestions->create([
            'authorId' => $userId,
            'suggestionType' => $type,
            'locationScope' => $scope,
            'title' => $title,
            'description' => $description,
            'publishToPeopleNetwork' => $publish,
            'relatedDomains' => array_values($related),
            'cityId' => $cityId,
            'provinceId' => $provinceId,
            'provinceName' => $provinceName,
            'cityName' => $cityName,
            'neighborhoodName' => $neighborhoodName,
            'targetRepresentativeId' => $targetRepresentativeId,
            'targetOfficeName' => $targetOfficeName,
            'attachmentUrl' => $attachmentUrl,
            'attachmentName' => $attachmentName,
            'attachmentSize' => $attachmentSize,
            'attachmentMime' => $attachmentMime,
            'attachments' => $attachments,
            'status' => 'pending',
            'repStatus' => 'fresh',
        ]);

        $row = $this->suggestions->findById($id);
        if ($row === null) {
            throw new RuntimeException('SERVER_ERROR');
        }

        if ($targetRepresentativeId !== null && $targetRepresentativeId > 0) {
            $this->notifications?->notifyOfficeStaff(
                $targetRepresentativeId,
                'citizens',
                'پیشنهاد جدید از شهروند',
                mb_substr($title, 0, 160),
                'suggestion',
                (string) $id,
                'suggestion:' . $id,
            );
        }

        if ($publish) {
            $districtLabel = match ($scope) {
                'country' => 'سراسر کشور (ملی)',
                'region' => $provinceName !== null && $provinceName !== '' ? 'استانی (' . $provinceName . ')' : 'استانی',
                'neighborhood' => $neighborhoodName !== null && $neighborhoodName !== '' ? 'محله‌ای (' . $neighborhoodName . ')' : 'محله‌ای',
                default => $cityName !== null && $cityName !== '' ? 'شهری (' . $cityName . ')' : 'شهری',
            };
            $postStmt = $this->suggestions->getDb()->prepare(
                "INSERT INTO people_posts
                 (author_id, title, body, district_label, status, visibility,
                  linked_suggestion_id, published_at, scope, city_id)
                 VALUES
                 (:author_id, :title, :body, :district_label, 'published', 'public',
                  :linked_suggestion_id, NOW(), 'parliament', :city_id)"
            );
            $postStmt->execute([
                'author_id' => $userId,
                'title' => $title,
                'body' => $description,
                'district_label' => $districtLabel,
                'linked_suggestion_id' => $id,
                'city_id' => $cityId,
            ]);
        }

        return [
            'suggestion' => $this->present($row),
            'networkMessage' => null,
            'message' => $publish
                ? 'پیشنهاد ثبت شد و در بخش پیشنهادهای شبکه افراد منتشر گردید.'
                : 'پیشنهاد ثبت شد و پس از تأیید ادمین برای نمایندگان ارسال می‌شود.',
        ];
    }

    public function list(?int $viewerId = null, bool $popularFirst = true, int $limit = 60, ?int $repViewerId = null): array
    {
        $rows = $this->suggestions->listPublished([
            'viewerId' => $viewerId,
            'popularFirst' => $popularFirst,
            'limit' => $limit,
            'repViewerId' => $repViewerId,
        ]);
        return array_map(fn (array $row) => $this->present($row), $rows);
    }

    public function listMine(int $userId, int $limit = 50): array
    {
        $rows = $this->suggestions->listByAuthor($userId, $limit);
        return array_map(fn (array $row) => $this->present($row), $rows);
    }

    public function listSupported(int $userId, int $limit = 50): array
    {
        $rows = $this->suggestions->listSupportedByUser($userId, $limit);
        return array_map(fn (array $row) => $this->present($row), $rows);
    }

    public function listSaved(int $userId, int $limit = 50): array
    {
        $rows = $this->suggestions->listSavedByUser($userId, $limit);
        return array_map(fn (array $row) => $this->present($row), $rows);
    }

    public function setSave(int $userId, int $suggestionId, bool $saved): array
    {
        $row = $this->suggestions->findById($suggestionId);
        if ($row === null) {
            throw new RuntimeException('SUGGESTION_NOT_FOUND');
        }
        if ($saved) {
            $this->suggestions->save($suggestionId, $userId);
        } else {
            $this->suggestions->unsave($suggestionId, $userId);
        }
        return [
            'suggestionId' => (string) $suggestionId,
            'saved' => $saved,
        ];
    }

    public function show(int $id, ?int $viewerId = null): array
    {
        $row = $this->suggestions->findById($id);
        if ($row === null) {
            throw new RuntimeException('SUGGESTION_NOT_FOUND');
        }
        $isAuthor = $viewerId !== null && (int) ($row['author_id'] ?? 0) === $viewerId;
        if (($row['status'] ?? '') !== 'published' && !$isAuthor) {
            throw new RuntimeException('SUGGESTION_NOT_FOUND');
        }

        $item = $this->present($row);
        $item['supportedByMe'] = $viewerId !== null
            ? $this->supports->exists($id, $viewerId)
            : false;
        $item['supporters'] = array_map(
            static fn (array $s) => [
                'fullName' => trim(($s['first_name'] ?? '') . ' ' . ($s['last_name'] ?? '')),
                'city' => $s['city_name'] ?? '',
            ],
            $this->supports->supporters($id)
        );
        return $item;
    }

    public function setSupport(int $userId, int $suggestionId, bool $supported): array
    {
        $row = $this->suggestions->findById($suggestionId);
        if ($row === null) {
            throw new RuntimeException('SUGGESTION_NOT_FOUND');
        }
        $status = (string) ($row['status'] ?? '');
        if (!in_array($status, ['approved', 'published'], true)) {
            throw new RuntimeException('SUGGESTION_NOT_APPROVED');
        }

        $already = $this->supports->exists($suggestionId, $userId);
        if (!$supported && $already) {
            throw new RuntimeException('VOTE_LOCKED');
        }
        if ($supported && !$already) {
            $this->supports->add($suggestionId, $userId);
            $this->suggestions->incrementSupportCount($suggestionId, 1);
        }

        $fresh = $this->suggestions->findById($suggestionId);
        if ($fresh === null) {
            throw new RuntimeException('SERVER_ERROR');
        }
        $fresh['supported_by_viewer'] = $this->supports->exists($suggestionId, $userId) ? 1 : 0;
        return $this->present($fresh);
    }

    public function reviewByRepresentative(int $repUserId, int $suggestionId, array $input): array
    {
        $user = $this->users->findById($repUserId);
        if ($user === null) {
            throw new RuntimeException('USER_NOT_FOUND');
        }

        $row = $this->suggestions->findById($suggestionId);
        if ($row === null) {
            throw new RuntimeException('SUGGESTION_NOT_FOUND');
        }

        $raw = trim((string) ($input['status'] ?? ''));
        $allowed = ['fresh', 'reviewing', 'accepted', 'rejected', 'done', 'needs_clarification'];
        $mapped = match ($raw) {
            'pending', 'new' => 'fresh',
            'under_review', 'review' => 'reviewing',
            'published', 'approved', 'accept' => 'accepted',
            'reject' => 'rejected',
            'closed', 'archived', 'complete', 'completed' => 'done',
            'clarify', 'needs_clarification', 'incomplete' => 'needs_clarification',
            default => $raw,
        };

        if ($mapped !== '' && in_array($mapped, $allowed, true)) {
            $this->suggestions->updateRepStatus($suggestionId, $mapped);
        }

        $repName = trim(($user['first_name'] ?? '') . ' ' . ($user['last_name'] ?? '')) ?: 'دفتر نماینده';

        // 1. Official response
        $officialResp = trim((string) ($input['response'] ?? $input['officialResponse'] ?? ''));
        if ($officialResp !== '') {
            $this->suggestions->setOfficialResponse($suggestionId, $officialResp, $repName);
            $this->suggestions->appendTimelineStep($suggestionId, [
                'status' => 'official_response',
                'title' => 'پاسخ رسمی دفتر ثبت شد',
                'description' => $officialResp,
                'date' => date('Y-m-d H:i:s'),
                'isDone' => true,
            ]);
        }

        // 2. Clarification request
        $question = trim((string) ($input['clarificationQuestion'] ?? $input['question'] ?? ''));
        if ($question !== '' || $mapped === 'needs_clarification') {
            $qText = $question !== '' ? $question : 'لطفاً توضیحات و مدارک تکمیلی را ارسال فرمایید.';
            $this->suggestions->setClarificationRequest($suggestionId, $qText);
            $this->suggestions->appendTimelineStep($suggestionId, [
                'status' => 'needs_clarification',
                'title' => 'درخواست تکمیل و رفع نقص',
                'description' => $qText,
                'date' => date('Y-m-d H:i:s'),
                'isDone' => true,
            ]);
        }

        // 3. Custom timeline step
        if (!empty($input['timelineEvent']) && is_array($input['timelineEvent'])) {
            $ev = $input['timelineEvent'];
            $this->suggestions->appendTimelineStep($suggestionId, [
                'status' => (string) ($ev['status'] ?? $mapped),
                'title' => (string) ($ev['title'] ?? 'به‌روزرسانی روند بررسی'),
                'description' => (string) ($ev['description'] ?? ''),
                'date' => (string) ($ev['date'] ?? date('Y-m-d H:i:s')),
                'isDone' => (bool) ($ev['isDone'] ?? true),
            ]);
        } elseif ($mapped !== '' && $officialResp === '' && $question === '') {
            $statusFa = match ($mapped) {
                'fresh' => 'در صف بررسی دفتر قرار گرفت.',
                'reviewing' => 'پرونده توسط کارشناسان دفتر در حال بررسی است.',
                'accepted' => 'پیشنهاد مورد تأیید قرار گرفت و به دستگاه‌های ذی‌ربط ارجاع شد.',
                'rejected' => 'بررسی پیشنهاد در این مرحله به پایان رسید.',
                'done' => 'اقدامات لازم انجام شد.',
                default => 'وضعیت پیشنهاد به‌روز شد.',
            };
            $this->suggestions->appendTimelineStep($suggestionId, [
                'status' => $mapped,
                'title' => 'تغییر وضعیت به: ' . $mapped,
                'description' => $statusFa,
                'date' => date('Y-m-d H:i:s'),
                'isDone' => true,
            ]);
        }

        $fresh = $this->suggestions->findById($suggestionId);
        if ($fresh === null) {
            throw new RuntimeException('SUGGESTION_NOT_FOUND');
        }

        $authorId = (int) ($fresh['author_id'] ?? 0);
        $statusFa = match ($mapped) {
            'fresh' => 'در صف بررسی',
            'reviewing' => 'در حال بررسی',
            'accepted' => 'پذیرفته شد',
            'rejected' => 'رد شد',
            'done' => 'انجام شد',
            'needs_clarification' => 'نیاز به توضیح',
            default => $mapped,
        };
        $this->notifications?->notifyUser(
            $authorId,
            'citizens',
            'به‌روزرسانی پیشنهاد مردمی',
            $statusFa . ' — ' . (string) ($fresh['title'] ?? ''),
            'suggestion',
            (string) $suggestionId,
            'suggestion:' . $suggestionId . ':' . $mapped,
            'notifyOnRequests',
        );

        return $this->present($fresh);
    }

    public function answerClarification(int $userId, int $suggestionId, string $answer, ?string $attachmentUrl = null, ?string $attachmentName = null): array
    {
        $row = $this->suggestions->findById($suggestionId);
        if ($row === null) {
            throw new RuntimeException('SUGGESTION_NOT_FOUND');
        }
        if ((int) $row['author_id'] !== $userId) {
            throw new RuntimeException('FORBIDDEN');
        }

        $this->suggestions->answerClarification($suggestionId, $answer, $attachmentUrl, $attachmentName);
        $this->suggestions->appendTimelineStep($suggestionId, [
            'status' => 'clarification_answered',
            'title' => 'تکمیل و رفع نقص توسط کاربر',
            'description' => $answer . ($attachmentUrl ? "\nپیوست تکمیلی: " . ($attachmentName ?: 'فایل ضمیمه') : ''),
            'date' => date('Y-m-d H:i:s'),
            'isDone' => true,
        ]);

        $fresh = $this->suggestions->findById($suggestionId);
        return $this->present($fresh);
    }

    private function present(array $row): array
    {
        $domains = [];
        if (!empty($row['related_domains'])) {
            $decoded = json_decode((string) $row['related_domains'], true);
            if (is_array($decoded)) {
                $domains = $decoded;
            }
        }

        $repStatus = $row['rep_status'] ?? null;
        if ($repStatus === null || $repStatus === '') {
            $repStatus = 'fresh';
        }

        $timeline = [];
        if (!empty($row['timeline_json'])) {
            $decoded = json_decode((string) $row['timeline_json'], true);
            if (is_array($decoded)) {
                $timeline = $decoded;
            }
        }
        if (empty($timeline)) {
            $timeline = [
                [
                    'status' => 'pending',
                    'title' => 'پیشنهاد ثبت شد',
                    'description' => 'پیشنهاد در سامانه پارلینک ثبت گردید.',
                    'date' => (string) ($row['created_at'] ?? date('Y-m-d H:i:s')),
                    'isDone' => true,
                ]
            ];
        }

        $attachments = [];
        if (!empty($row['attachments_json'])) {
            $decoded = json_decode((string) $row['attachments_json'], true);
            if (is_array($decoded)) {
                $attachments = $decoded;
            }
        }

        $desc = (string) ($row['description'] ?? '');
        $problem = $desc;
        $solution = '';
        if (str_contains($desc, 'مسئله:') || str_contains($desc, 'راه‌حل پیشنهادی:')) {
            $parts = explode('راه‌حل پیشنهادی:', $desc);
            $problem = trim(str_replace('مسئله:', '', $parts[0]));
            $solution = isset($parts[1]) ? trim($parts[1]) : '';
        }

        $cityName = $row['city_name'] ?? $row['city_name_rel'] ?? null;

        return [
            'id' => (string) $row['id'],
            'authorId' => (string) $row['author_id'],
            'authorName' => trim(($row['author_first_name'] ?? '') . ' ' . ($row['author_last_name'] ?? '')),
            'authorAvatar' => $row['author_avatar_url'] ?? null,
            'authorPhone' => $row['author_phone'] ?? null,
            'suggestionType' => (string) $row['suggestion_type'],
            'locationScope' => (string) $row['location_scope'],
            'provinceId' => isset($row['province_id']) ? (int) $row['province_id'] : null,
            'provinceName' => $row['province_name'] ?? null,
            'cityId' => isset($row['city_id']) && $row['city_id'] !== null ? (int) $row['city_id'] : null,
            'cityName' => $cityName,
            'neighborhoodName' => $row['neighborhood_name'] ?? null,
            'targetRepresentativeId' => isset($row['target_representative_id']) ? (int) $row['target_representative_id'] : null,
            'targetOfficeName' => $row['target_office_name'] ?? null,
            'title' => (string) $row['title'],
            'description' => $desc,
            'problem' => $problem,
            'solution' => $solution,
            'attachmentUrl' => $row['attachment_url'] ?? null,
            'attachmentName' => $row['attachment_name'] ?? null,
            'attachmentSize' => isset($row['attachment_size']) ? (int) $row['attachment_size'] : null,
            'attachmentMime' => $row['attachment_mime'] ?? null,
            'attachments' => $attachments,
            'publishToPeopleNetwork' => (bool) $row['publish_to_people_network'],
            'createdAt' => (string) $row['created_at'],
            'status' => (string) $row['status'],
            'repStatus' => (string) $repStatus,
            'supportCount' => (int) $row['support_count'],
            'notUsefulCount' => (int) $row['not_useful_count'],
            'relatedDomains' => $domains,
            'authorCity' => (string) ($cityName ?? ''),
            'supportedByMe' => (bool) ($row['supported_by_viewer'] ?? false),
            'savedByMe' => (bool) ($row['saved_by_viewer'] ?? false),
            'timeline' => $timeline,
            'officialResponse' => $row['official_response'] ?? null,
            'officialResponseAt' => $row['official_response_at'] ?? null,
            'officialResponderName' => $row['official_responder_name'] ?? null,
            'clarificationRequested' => (bool) ($row['clarification_requested'] ?? false),
            'clarificationQuestion' => $row['clarification_question'] ?? null,
            'clarificationAnswer' => $row['clarification_answer'] ?? null,
            'clarificationAttachmentUrl' => $row['clarification_attachment_url'] ?? null,
            'clarificationAttachmentName' => $row['clarification_attachment_name'] ?? null,
            'clarificationAnsweredAt' => $row['clarification_answered_at'] ?? null,
        ];
    }

    private function cityExists(int $cityId): bool
    {
        if ($this->cities === null) {
            return $cityId > 0;
        }
        return $this->cities->findById($cityId) !== null;
    }

    public function listComments(int $suggestionId): array
    {
        $this->ensureComments();
        $comments = $this->comments->listBySuggestion($suggestionId);
        return array_map(function (array $c): array {
            return [
                'id' => (string) $c['id'],
                'suggestionId' => (string) $c['suggestion_id'],
                'authorId' => (string) $c['author_id'],
                'authorName' => trim(($c['first_name'] ?? '') . ' ' . ($c['last_name'] ?? '')) ?: 'شهروند',
                'authorAvatar' => $c['avatar_url'] ?? null,
                'authorRole' => $c['user_role'] ?? 'citizen',
                'body' => $c['body'],
                'isOffice' => (bool) $c['is_office'],
                'officeTitle' => $c['office_title'] ?? null,
                'createdAt' => (string) $c['created_at'],
            ];
        }, $comments);
    }

    public function addComment(int $userId, int $suggestionId, string $body, ?int $parentCommentId = null): array
    {
        $user = $this->users->findById($userId);
        if ($user === null) {
            throw new RuntimeException('USER_NOT_FOUND');
        }
        $body = trim($body);
        if ($body === '') {
            throw new RuntimeException('COMMENT_EMPTY');
        }

        $sugg = $this->suggestions->findById($suggestionId);
        if ($sugg === null) {
            throw new RuntimeException('SUGGESTION_NOT_FOUND');
        }

        $isOffice = in_array($user['role'] ?? '', ['representative', 'council_member', 'admin', 'office_chief'], true);
        $officeTitle = null;
        if ($isOffice) {
            $officeTitle = ($user['role'] === 'representative')
                ? 'دفتر نماینده'
                : (($user['role'] === 'council_member') ? 'عضو شورای شهر' : 'کارشناس رسمی');
        }

        $this->ensureComments();
        $commentId = $this->comments->create($suggestionId, $userId, $body, $isOffice, $officeTitle, $parentCommentId);
        $comment = $this->comments->findById($commentId);

        return [
            'id' => (string) $comment['id'],
            'suggestionId' => (string) $comment['suggestion_id'],
            'authorId' => (string) $comment['author_id'],
            'authorName' => trim(($comment['first_name'] ?? '') . ' ' . ($comment['last_name'] ?? '')) ?: 'شهروند',
            'authorAvatar' => $comment['avatar_url'] ?? null,
            'authorRole' => $comment['user_role'] ?? 'citizen',
            'body' => $comment['body'],
            'isOffice' => (bool) $comment['is_office'],
            'officeTitle' => $comment['office_title'] ?? null,
            'createdAt' => (string) $comment['created_at'],
        ];
    }

    private ?\Parlink\Models\SuggestionComment $comments = null;

    private function ensureComments(): void
    {
        if ($this->comments === null) {
            $this->comments = new \Parlink\Models\SuggestionComment($this->suggestions->getDb());
        }
    }
}
