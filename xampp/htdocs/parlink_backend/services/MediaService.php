<?php

declare(strict_types=1);

namespace Parlink\Services;

use Parlink\Models\MediaOrganization;
use Parlink\Models\MediaPost;
use Parlink\Models\User;
use RuntimeException;

/**
 * بخش «رسانه» — ثبت‌نام سازمان رسانه‌ای، بررسی و تأیید (دمو)، و محتوای رسانه.
 *
 * فاز نمونه اولیه: تأیید توسط مالک حساب انجام می‌شود تا جریان دمو «در انتظار
 * تأیید ← تأیید شده» بدون پنل ادمین قابل نمایش باشد. در نسخه واقعی، این اقدام
 * باید به نقش مدیر/تیم پارلینک منتقل شود.
 */
final class MediaService
{
    private const VERIFICATION_STATUSES = ['pending', 'approved', 'needs_changes', 'rejected', 'expired'];
    private const MEDIA_TYPES = [
        'news_agency', 'newspaper', 'web_news', 'publication', 'magazine',
        'radio', 'tv', 'local', 'other',
    ];

    public function __construct(
        private readonly User $users,
        private readonly MediaOrganization $media,
        private readonly MediaPost $posts,
    ) {
    }

    public function register(int $userId, array $input, ?array $licenseFile = null, ?array $logoFile = null): array
    {
        $this->requireUser($userId);

        $name = trim((string) ($input['name'] ?? ''));
        $type = trim((string) ($input['mediaType'] ?? 'other'));
        $manager = trim((string) ($input['responsibleName'] ?? ''));
        $province = trim((string) ($input['province'] ?? ''));
        $city = trim((string) ($input['city'] ?? ''));

        $errors = [];
        if ($name === '') {
            $errors['name'] = ['نام رسانه الزامی است.'];
        }
        if ($manager === '') {
            $errors['responsibleName'] = ['نام مسئول رسانه الزامی است.'];
        }
        if ($province === '') {
            $errors['province'] = ['استان الزامی است.'];
        }
        if (!in_array($type, self::MEDIA_TYPES, true)) {
            $errors['mediaType'] = ['نوع رسانه معتبر نیست.'];
        }
        if ($errors !== []) {
            throw new ValidationException('VALIDATION_FAILED', $errors);
        }

        $licensePath = $this->storeUpload(
            $licenseFile,
            'LICENSE_INVALID_TYPE',
            'LICENSE_TOO_LARGE',
            ['application/pdf' => 'pdf', 'image/jpeg' => 'jpg', 'image/png' => 'png', 'image/webp' => 'webp'],
            'license'
        );
        $logoPath = $this->storeUpload(
            $logoFile,
            'LOGO_INVALID_TYPE',
            'LOGO_TOO_LARGE',
            ['image/jpeg' => 'jpg', 'image/png' => 'png', 'image/webp' => 'webp'],
            'logo'
        );

        $latest = $this->media->findByOwnerLatest($userId);
        if ($licensePath === null && $latest !== null && !empty($latest['license_path'])) {
            $licensePath = $latest['license_path'];
        }
        if ($logoPath === null && $latest !== null && !empty($latest['logo_path'])) {
            $logoPath = $latest['logo_path'];
        }

        $id = $this->media->create([
            'userId' => $userId,
            'name' => $name,
            'mediaType' => $type,
            'responsibleName' => $manager,
            'province' => $province,
            'city' => $city,
            'licenseNumber' => trim((string) ($input['licenseNumber'] ?? '')),
            'licenseIssuer' => trim((string) ($input['licenseIssuer'] ?? '')),
            'licenseExpiry' => trim((string) ($input['licenseExpiry'] ?? '')),
            'description' => trim((string) ($input['description'] ?? '')),
            'licensePath' => $licensePath,
            'logoPath' => $logoPath,
            'verificationStatus' => 'pending',
            'statusNote' => 'اطلاعات و مدارک رسانه توسط تیم پارلینک بررسی خواهد شد و نتیجه به‌زودی اعلام می‌شود.',
        ]);

        return $this->registrationPayload((int) $id);
    }

    public function my(int $userId): ?array
    {
        $this->requireUser($userId);
        $row = $this->media->findByOwnerLatest($userId);
        return $row === null ? null : $this->registrationPayloadFromRow($row);
    }

    public function listVerified(): array
    {
        $rows = $this->media->listVerified();
        return array_map(fn (array $row) => $this->present($row), $rows);
    }

    public function show(int $id, ?int $viewerUserId = null): array
    {
        $row = $this->media->findById($id);
        if ($row === null) {
            throw new RuntimeException('MEDIA_NOT_FOUND');
        }
        $payload = $this->present($row);
        $posts = $this->posts->listByMedia($id);
        $likedIds = [];
        if ($viewerUserId !== null && $posts !== []) {
            $likedIds = $this->posts->likedPostIdsForUser(
                $viewerUserId,
                array_map(static fn (array $p) => (int) $p['id'], $posts)
            );
        }
        $likedSet = array_fill_keys($likedIds, true);
        $payload['posts'] = array_map(
            fn (array $p) => $this->presentPost(
                $p,
                (string) $row['name'],
                (string) $row['city'],
                isset($likedSet[(int) $p['id']])
            ),
            $posts
        );
        return $payload;
    }

    /** @return array{liked:bool,likes:int,post:array<string,mixed>} */
    public function toggleLike(int $userId, int $postId): array
    {
        $this->requireUser($userId);
        $post = $this->posts->findById($postId);
        if ($post === null) {
            throw new RuntimeException('POST_NOT_FOUND');
        }
        if (($post['verification_status'] ?? '') !== 'approved') {
            throw new RuntimeException('MEDIA_NOT_VERIFIED');
        }

        $already = $this->posts->likedByUser($postId, $userId);
        if ($already) {
            $this->posts->removeLike($postId, $userId);
            $liked = false;
        } else {
            $this->posts->addLike($postId, $userId);
            $liked = true;
        }

        $fresh = $this->posts->findById($postId);
        $likes = (int) ($fresh['like_count'] ?? 0);
        return [
            'liked' => $liked,
            'likes' => $likes,
            'post' => $this->presentPost(
                $fresh ?? $post,
                (string) ($post['media_name'] ?? ''),
                (string) ($post['media_city'] ?? ''),
                $liked
            ),
        ];
    }

    public function createPost(int $userId, int $mediaId, array $input, ?array $imageFile = null): array
    {
        $this->requireUser($userId);
        $row = $this->media->findById($mediaId);
        if ($row === null) {
            throw new RuntimeException('MEDIA_NOT_FOUND');
        }
        if ((int) $row['user_id'] !== $userId) {
            throw new RuntimeException('MEDIA_NOT_OWNER');
        }
        if ($row['verification_status'] !== 'approved') {
            throw new RuntimeException('MEDIA_NOT_VERIFIED');
        }

        $body = trim((string) ($input['body'] ?? ''));
        if ($body === '') {
            throw new ValidationException('VALIDATION_FAILED', ['body' => ['متن گزارش الزامی است.']]);
        }

        $imagePath = $this->storeUpload(
            $imageFile,
            'IMAGE_INVALID_TYPE',
            'IMAGE_TOO_LARGE',
            ['image/jpeg' => 'jpg', 'image/png' => 'png', 'image/webp' => 'webp']
        );

        $postId = $this->posts->create($mediaId, $body, $imagePath);
        $created = $this->posts->listByMedia($mediaId, 1);
        $post = $created[0] ?? [
            'id' => $postId,
            'media_id' => $mediaId,
            'body' => $body,
            'image_path' => $imagePath,
            'like_count' => 0,
            'created_at' => date('Y-m-d H:i:s'),
        ];

        return $this->presentPost($post, (string) $row['name'], (string) $row['city']);
    }

    /** بررسی وضعیت — فقط در محیط debug برای دمو؛ در تولید از API ادمین استفاده شود. */
    public function review(int $userId, int $mediaId, array $input): array
    {
        $debug = ($GLOBALS['config']['app']['debug'] ?? false) === true;
        if (!$debug) {
            throw new RuntimeException('MEDIA_REVIEW_ADMIN_ONLY');
        }
        $this->requireUser($userId);
        $row = $this->media->findById($mediaId);
        if ($row === null) {
            throw new RuntimeException('MEDIA_NOT_FOUND');
        }
        if ((int) $row['user_id'] !== $userId) {
            throw new RuntimeException('MEDIA_NOT_OWNER');
        }

        $status = (string) ($input['status'] ?? '');
        if (!in_array($status, self::VERIFICATION_STATUSES, true) || $status === 'pending') {
            throw new RuntimeException('MEDIA_INVALID_STATUS');
        }
        $note = trim((string) ($input['note'] ?? ''));

        if ($status === 'approved') {
            $note = $note !== '' ? $note : 'حساب رسانه شما تأیید شد؛ اکنون می‌توانید در شبکه افراد محتوا منتشر کنید.';
        } elseif (in_array($status, ['rejected', 'needs_changes'], true) && $note === '') {
            throw new RuntimeException('NOTE_REQUIRED');
        } elseif ($note === '') {
            $note = 'وضعیت حساب رسانه توسط تیم پارلینک به‌روزرسانی شد.';
        }

        $this->media->updateStatus($mediaId, $status, $note);
        $updated = $this->media->findById($mediaId);
        if ($updated === null) {
            throw new RuntimeException('MEDIA_NOT_FOUND');
        }
        return $this->registrationPayloadFromRow($updated);
    }

    private function registrationPayload(int $id): array
    {
        $row = $this->media->findById($id);
        if ($row === null) {
            throw new RuntimeException('MEDIA_NOT_FOUND');
        }
        return $this->registrationPayloadFromRow($row);
    }

    private function registrationPayloadFromRow(array $row): array
    {
        $payload = $this->present($row);
        unset($payload['verificationStatus'], $payload['statusNote']);
        $payload['organization'] = $this->present($row);
        $payload['status'] = (string) $row['verification_status'];
        $payload['statusNote'] = (string) ($row['status_note'] ?? '');
        $payload['submittedDate'] = (string) $row['created_at'];
        return $payload;
    }

    private function present(array $row): array
    {
        $status = (string) $row['verification_status'];
        return [
            'id' => (int) $row['id'],
            'userId' => (int) $row['user_id'],
            'name' => (string) $row['name'],
            'mediaType' => (string) $row['media_type'],
            'responsibleName' => (string) $row['responsible_name'],
            'province' => (string) $row['province'],
            'city' => (string) $row['city'],
            'licenseNumber' => (string) $row['license_number'],
            'licenseIssuer' => (string) $row['license_issuer'],
            'licenseExpiry' => (string) $row['license_expiry'],
            'licensePath' => $row['license_path'],
            'logoPath' => $row['logo_path'],
            'description' => (string) ($row['description'] ?? ''),
            'verificationStatus' => $status,
            'verified' => $status === 'approved',
            'statusNote' => (string) ($row['status_note'] ?? ''),
            'postsCount' => (int) ($row['posts_count'] ?? 0),
            'createdAt' => (string) $row['created_at'],
        ];
    }

    private function presentPost(
        array $post,
        string $mediaName,
        string $mediaCity,
        bool $likedByMe = false,
    ): array {
        return [
            'id' => (int) $post['id'],
            'mediaId' => (int) $post['media_id'],
            'mediaName' => $mediaName !== '' ? $mediaName : (string) ($post['media_name'] ?? ''),
            'body' => (string) $post['body'],
            'imagePath' => $post['image_path'] ?? null,
            'city' => $mediaCity !== '' ? $mediaCity : (string) ($post['media_city'] ?? ''),
            'likes' => (int) ($post['like_count'] ?? 0),
            'likedByMe' => $likedByMe,
            'createdAt' => (string) ($post['created_at'] ?? date('Y-m-d H:i:s')),
        ];
    }

    private function requireUser(int $userId): array
    {
        $user = $this->users->findById($userId);
        if ($user === null) {
            throw new RuntimeException('USER_NOT_FOUND');
        }
        return $user;
    }

    private function storeUpload(
        ?array $file,
        string $invalidTypeCode,
        string $tooLargeCode,
        array $allowedMimes,
        string $prefix = 'file'
    ): ?string {
        if ($file === null || ($file['error'] ?? UPLOAD_ERR_NO_FILE) === UPLOAD_ERR_NO_FILE) {
            return null;
        }
        if (($file['error'] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_OK) {
            throw new RuntimeException($invalidTypeCode);
        }
        $tmpPath = (string) ($file['tmp_name'] ?? '');
        if ($tmpPath === '' || !is_uploaded_file($tmpPath)) {
            throw new RuntimeException($invalidTypeCode);
        }

        $maxBytes = 8 * 1024 * 1024;
        if ((int) ($file['size'] ?? 0) > $maxBytes) {
            throw new RuntimeException($tooLargeCode);
        }

        $finfo = new \finfo(FILEINFO_MIME_TYPE);
        $mime = $finfo->file($tmpPath) ?: '';
        $ext = $allowedMimes[$mime] ?? null;
        if ($ext === null) {
            throw new RuntimeException($invalidTypeCode);
        }

        $uploadDir = dirname(__DIR__) . '/uploads/media';
        if (!is_dir($uploadDir) && !mkdir($uploadDir, 0775, true) && !is_dir($uploadDir)) {
            throw new RuntimeException($invalidTypeCode);
        }

        $filename = $prefix . '_' . bin2hex(random_bytes(8)) . '.' . $ext;
        if (!move_uploaded_file($tmpPath, $uploadDir . '/' . $filename)) {
            throw new RuntimeException($invalidTypeCode);
        }
        return '/uploads/media/' . $filename;
    }
}
