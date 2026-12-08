<?php

declare(strict_types=1);

namespace Parlink\Api\RepSpace;

use Parlink\Core\Response;
use Parlink\Services\RepWorkspaceService;
use Parlink\Utils\Request;
use RuntimeException;

/**
 * فضای کار نماینده — صفحه عمومی، فضای همکاران، موضوعات پرتکرار و حوزه تخصصی.
 */
final class RepSpaceController
{
    public function __construct(private readonly RepWorkspaceService $workspace)
    {
    }

    /** فهرست صفحات عمومی نمایندگان — برای انتخاب در اپ شهروندان/رسانه‌ها. */
    public function listPages(): void
    {
        try {
            Response::success(['pages' => $this->workspace->listRepPages()]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    /** صفحه عمومی نماینده — برای همه کاربران در دسترس است. */
    public function publicPage(array $user, string $repUserId): void
    {
        try {
            Response::success([
                'page' => $this->workspace->publicPage((int) $repUserId, (int) $user['id']),
            ]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function myPage(array $user): void
    {
        try {
            $ownerId = $this->ensurePagePublisher($user);
            Response::success([
                'page' => $this->workspace->publicPage($ownerId, (int) $user['id']),
                'posts' => $this->workspace->myPosts($ownerId),
            ]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function createPost(array $user): void
    {
        try {
            $ownerId = $this->ensurePagePublisher($user);
            $actorId = (int) $user['id'];
            $contentType = strtolower((string) ($_SERVER['CONTENT_TYPE'] ?? $_SERVER['HTTP_CONTENT_TYPE'] ?? ''));
            $isMultipart = str_contains($contentType, 'multipart/form-data');
            $body = $isMultipart ? ($_POST ?: []) : Request::jsonBody();
            // اگر فایل ویدیو آمده، kind را video فرض کن
            if (!empty($_FILES['video']) && (int) ($_FILES['video']['error'] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_NO_FILE) {
                $body['kind'] = 'video';
            }
            Response::success([
                'post' => $this->workspace->createPost(
                    $actorId,
                    $body,
                    $ownerId,
                    $actorId,
                    $_FILES['video'] ?? null,
                ),
            ], 201);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function uploadMedia(array $user): void
    {
        try {
            $this->ensurePagePublisher($user);
            Response::success(
                $this->workspace->uploadInlineImage((int) $user['id'], $_FILES['image'] ?? []),
                201
            );
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function activityReports(array $user, string $repUserId): void
    {
        try {
            Response::success(
                $this->workspace->listActivityReports((int) $repUserId, (int) $user['id'])
            );
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function deletePost(array $user, string $id): void
    {
        try {
            $ownerId = $this->ensurePagePublisher($user);
            $this->workspace->deletePost($ownerId, (int) $id);
            Response::success(['deleted' => true]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function updatePost(array $user, string $id): void
    {
        try {
            $ownerId = $this->ensurePagePublisher($user);
            $body = Request::jsonBody();
            Response::success([
                'post' => $this->workspace->updatePost($ownerId, (int) $id, $body),
            ]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function deleteComment(array $user, string $id): void
    {
        try {
            $ownerId = $this->ensurePagePublisher($user);
            $deleted = $this->workspace->deleteComment($ownerId, (int) $id);
            Response::success(['deleted' => $deleted]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function pinPost(array $user, string $id): void
    {
        try {
            $ownerId = $this->ensurePagePublisher($user);
            $body = Request::jsonBody();
            $pinned = !isset($body['pinned']) || (bool) $body['pinned'];
            Response::success([
                'post' => $this->workspace->pinPost($ownerId, (int) $id, $pinned),
            ]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function getPost(array $user, string $id): void
    {
        try {
            Response::success($this->workspace->getPost((int) $id, (int) $user['id']));
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    /** فضای مشترک خود نمایندگان — فقط نماینده‌ها. */
    public function colleaguesFeed(array $user): void
    {
        try {
            $this->ensureRepresentative($user);
            $topic = Request::query('topic');
            Response::success([
                'posts' => $this->workspace->colleaguesFeed(is_string($topic) ? $topic : null),
            ]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function toggleLike(array $user, string $id): void
    {
        try {
            $liked = $this->workspace->toggleLike((int) $id, (int) $user['id']);
            Response::success(['liked' => $liked]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function toggleSave(array $user, string $id): void
    {
        try {
            $saved = $this->workspace->toggleSave((int) $id, (int) $user['id']);
            Response::success(['saved' => $saved]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function favorites(array $user): void
    {
        try {
            $type = Request::query('type');
            $typeStr = is_string($type) && in_array($type, ['saved', 'liked', 'all'], true)
                ? $type : 'all';
            Response::success($this->workspace->favorites((int) $user['id'], $typeStr));
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function addComment(array $user, string $id): void
    {
        try {
            Response::success([
                'comment' => $this->workspace->addComment((int) $id, (int) $user['id'], Request::jsonBody()),
            ], 201);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function toggleCommentLike(array $user, string $id): void
    {
        try {
            $liked = $this->workspace->toggleCommentLike((int) $id, (int) $user['id']);
            Response::success(['liked' => $liked]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function reportComment(array $user, string $id): void
    {
        try {
            $reported = $this->workspace->reportComment((int) $id, (int) $user['id'], Request::jsonBody());
            Response::success(['reported' => $reported]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function toggleFollow(array $user, string $repUserId): void
    {
        try {
            $following = $this->workspace->toggleFollow((int) $repUserId, (int) $user['id']);
            Response::success(['following' => $following]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function hotTopics(array $user): void
    {
        try {
            $this->ensureRepresentative($user);
            Response::success(['topics' => $this->workspace->hotTopics()]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function createHotTopic(array $user): void
    {
        try {
            $this->ensureRepresentative($user);
            Response::success([
                'topic' => $this->workspace->createHotTopic((int) $user['id'], Request::jsonBody()),
            ], 201);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function confirmHotTopic(array $user, string $id): void
    {
        try {
            $this->ensureRepresentative($user);
            Response::success([
                'topic' => $this->workspace->confirmHotTopic((int) $user['id'], (int) $id),
            ]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function setHotTopicStatus(array $user, string $id): void
    {
        try {
            $this->ensureRepresentative($user);
            Response::success([
                'topic' => $this->workspace->setHotTopicStatus((int) $id, (string) (Request::jsonBody()['status'] ?? '')),
            ]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function domains(array $user): void
    {
        try {
            Response::success(['domains' => $this->workspace->domains()]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function myField(array $user): void
    {
        try {
            $this->ensureRepresentative($user);
            Response::success(['field' => $this->workspace->myField((int) $user['id'])]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function setField(array $user): void
    {
        try {
            $ownerId = $this->ensurePagePublisher($user);
            Response::success(['field' => $this->workspace->setField($ownerId, Request::jsonBody())]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function toggleLiveReminder(array $user, string $id): void
    {
        try {
            Response::success([
                'reminded' => $this->workspace->toggleLiveReminder((int) $id, (int) $user['id']),
            ]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function toggleFollowupSubscription(array $user, string $id): void
    {
        try {
            Response::success([
                'subscribed' => $this->workspace->toggleFollowupSubscription((int) $id, (int) $user['id']),
            ]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    /** نماینده یا مسئول دفتر (با supervisor) می‌تواند صفحه عمومی را مدیریت کند. */
    private function ensurePagePublisher(array $user): int
    {
        $role = (string) ($user['role'] ?? '');
        if ($role !== 'representative' && $role !== 'admin' && $role !== 'office_chief') {
            Response::error('FORBIDDEN', 'این بخش مخصوص نمایندگان و مسئول دفتر است.', 403);
        }
        return $this->workspace->resolvePageOwnerId($user);
    }

    private function ensureRepresentative(array $user): void
    {
        $role = (string) ($user['role'] ?? '');
        if ($role !== 'representative' && $role !== 'admin') {
            Response::error('FORBIDDEN', 'این بخش مخصوص نمایندگان است.', 403);
        }
    }

    private function fail(RuntimeException $e): void
    {
        $map = [
            'VALIDATION_EMPTY' => [422, 'متن پست نمی‌تواند خالی باشد.'],
            'POST_NOT_FOUND' => [404, 'پست یافت نشد.'],
            'COMMENT_NOT_FOUND' => [404, 'کامنت یافت نشد.'],
            'TOPIC_NOT_FOUND' => [404, 'موضوع یافت نشد.'],
            'TOPIC_INVALID_STATUS' => [400, 'وضعیت موضوع معتبر نیست.'],
            'DOMAIN_NOT_FOUND' => [404, 'حوزه تخصصی یافت نشد.'],
            'FOLLOW_SELF' => [400, 'نمی‌توانید خودتان را دنبال کنید.'],
            'NO_SUPERVISOR' => [400, 'مسئول دفتر به نماینده‌ای پیوند نشده است.'],
            'VIDEO_REQUIRED' => [422, 'فایل ویدیو الزامی است.'],
            'VIDEO_UPLOAD_FAILED' => [400, 'آپلود ویدیو ناموفق بود.'],
            'VIDEO_TOO_LARGE' => [413, 'حجم ویدیو بیش از حد مجاز است (حداکثر ۸۰ مگابایت).'],
            'VIDEO_INVALID_TYPE' => [422, 'فرمت ویدیو پشتیبانی نمی‌شود (mp4/webm/mov).'],
            'IMAGE_UPLOAD_FAILED' => [400, 'آپلود تصویر ناموفق بود.'],
            'IMAGE_TOO_LARGE' => [413, 'حجم تصویر بیش از حد مجاز است (حداکثر ۸ مگابایت).'],
            'IMAGE_INVALID_TYPE' => [422, 'فرمت تصویر پشتیبانی نمی‌شود (jpg/png/webp).'],
        ];
        [$status, $message] = $map[$e->getMessage()] ?? [400, 'درخواست ناموفق بود.'];
        Response::error($e->getMessage(), $message, $status);
    }
}
