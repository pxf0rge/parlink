<?php

declare(strict_types=1);

namespace Parlink\Api\Admin;

use Parlink\Core\Response;
use Parlink\Services\AdminAuditService;
use Parlink\Services\AdminCoreService;
use Parlink\Utils\Request;
use RuntimeException;

final class AdminCoreController
{
    public function __construct(
        private readonly AdminCoreService $core,
        private readonly AdminAuditService $audit,
    ) {
    }

    public function users(array $user): void
    {
        Response::success($this->core->listUsers($this->query()));
    }

    public function user(array $user, string $id): void
    {
        $this->wrap(fn () => Response::success(['user' => $this->core->getUser((int) $id)]));
    }

    public function patchUser(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $body = Request::jsonBody();
            if ((int) ($user['id'] ?? 0) === (int) $id && isset($body['role']) && (string) $body['role'] !== 'admin') {
                throw new RuntimeException('SELF_DEMOTION');
            }
            $result = $this->core->patchUser((int) $id, $body);
            $this->audit->record($user, 'users.patch', 'user', (int) $id, $body);
            Response::success(['user' => $result]);
        });
    }

    public function uploadAvatar(array $user, string $id): void
    {
        $this->wrap(function () use ($id): void {
            $file = $_FILES['avatar'] ?? [];
            if (($file['error'] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_OK) {
                throw new RuntimeException('AVATAR_UPLOAD_FAILED');
            }
            $tmpPath = (string) ($file['tmp_name'] ?? '');
            if ($tmpPath === '' || !is_uploaded_file($tmpPath)) {
                throw new RuntimeException('AVATAR_UPLOAD_FAILED');
            }
            $finfo = new \finfo(FILEINFO_MIME_TYPE);
            $mime = $finfo->file($tmpPath) ?: '';
            $ext = match ($mime) {
                'image/jpeg' => 'jpg',
                'image/png' => 'png',
                'image/webp' => 'webp',
                default => throw new RuntimeException('AVATAR_INVALID_TYPE'),
            };

            $uploadDir = dirname(__DIR__, 2) . '/uploads/avatars';
            if (!is_dir($uploadDir) && !mkdir($uploadDir, 0775, true) && !is_dir($uploadDir)) {
                throw new RuntimeException('AVATAR_UPLOAD_FAILED');
            }

            $filename = 'user_' . $id . '_' . time() . '.' . $ext;
            $target = $uploadDir . DIRECTORY_SEPARATOR . $filename;
            if (!move_uploaded_file($tmpPath, $target)) {
                throw new RuntimeException('AVATAR_UPLOAD_FAILED');
            }

            $relativeUrl = 'uploads/avatars/' . $filename;
            $this->core->patchUser((int) $id, ['avatarUrl' => $relativeUrl]);
            Response::success(['avatarUrl' => $relativeUrl]);
        });
    }

    public function representativeAccounts(array $user): void
    {
        Response::success($this->core->listRepresentativeAccounts($this->query()));
    }

    public function createRepresentativeAccount(array $user): void
    {
        $this->wrap(function () use ($user): void {
            $contentType = (string) ($_SERVER['CONTENT_TYPE'] ?? $_SERVER['HTTP_CONTENT_TYPE'] ?? '');
            $isMultipart = str_contains(strtolower($contentType), 'multipart/form-data');
            $body = $isMultipart ? ($_POST ?: []) : Request::jsonBody();
            $avatar = $_FILES['avatar'] ?? $_FILES['photo'] ?? $_FILES['profileImage'] ?? [];
            $result = $this->core->createRepresentativeAccount($body, is_array($avatar) ? $avatar : []);
            $this->audit->record($user, 'representative_accounts.create', 'user', (int) ($result['user']['id'] ?? 0), [
                'username' => $result['credentials']['username'] ?? null,
                'role' => $result['user']['role'] ?? null,
            ]);
            Response::success($result);
        });
    }

    public function representatives(array $user): void
    {
        Response::success($this->core->listRepresentatives($this->query()));
    }

    public function representative(array $user, string $id): void
    {
        $this->wrap(fn () => Response::success([
            'representative' => $this->core->getRepresentative((int) $id),
        ]));
    }

    public function representativeSyncRuns(array $user): void
    {
        Response::success($this->core->recentRepresentativeSyncRuns());
    }

    public function voteStances(array $user): void
    {
        Response::success($this->core->listVoteStances($this->query()));
    }

    public function suggestions(array $user): void
    {
        Response::success($this->core->listSuggestions($this->query()));
    }

    public function suggestion(array $user, string $id): void
    {
        $this->wrap(fn () => Response::success([
            'suggestion' => $this->core->getSuggestion((int) $id),
        ]));
    }

    public function patchSuggestion(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $body = Request::jsonBody();
            $result = $this->core->patchSuggestion((int) $id, $body);
            $this->audit->record($user, 'suggestions.patch', 'suggestion', (int) $id, $body);
            Response::success(['suggestion' => $result]);
        });
    }

    public function bulkPatchSuggestions(array $user): void
    {
        $this->wrap(function () use ($user): void {
            $body = Request::jsonBody();
            $ids = $body['ids'] ?? [];
            $status = (string) ($body['status'] ?? '');
            if (!is_array($ids) || $ids === [] || $status === '') {
                throw new RuntimeException('VALIDATION');
            }
            if (count($ids) > 50) {
                throw new RuntimeException('BULK_LIMIT');
            }
            $updated = [];
            foreach ($ids as $rawId) {
                $id = (int) $rawId;
                if ($id <= 0) {
                    continue;
                }
                $updated[] = $this->core->patchSuggestion($id, ['status' => $status]);
            }
            $this->audit->record($user, 'suggestions.bulk_patch', 'suggestion', null, [
                'ids' => array_map('intval', $ids),
                'status' => $status,
                'count' => count($updated),
            ]);
            Response::success(['items' => $updated, 'count' => count($updated)]);
        });
    }

    public function networkRooms(array $user): void
    {
        Response::success($this->core->listNetworkRooms());
    }

    public function networkMessages(array $user): void
    {
        Response::success($this->core->listNetworkMessages($this->query()));
    }

    public function deleteNetworkMessage(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $this->core->deleteNetworkMessage((int) $id);
            $this->audit->record($user, 'network.message.delete', 'network_message', (int) $id);
            Response::success(['deleted' => true]);
        });
    }

    public function supportRequests(array $user): void
    {
        Response::success($this->core->listSupportRequests($this->query()));
    }

    public function getSupportRequest(array $user, string $id): void
    {
        $this->wrap(function () use ($id): void {
            Response::success(['request' => $this->core->getSupportRequest((int) $id)]);
        });
    }

    public function patchSupportRequest(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $body = Request::jsonBody();
            $result = $this->core->patchSupportRequest((int) $id, $body);
            $this->audit->record($user, 'support.patch', 'support_request', (int) $id, $body);
            Response::success(['request' => $result]);
        });
    }

    public function repPosts(array $user): void
    {
        Response::success($this->core->listRepPosts($this->query()));
    }

    public function getRepPost(array $user, string $id): void
    {
        $this->wrap(fn () => Response::success([
            'post' => $this->core->getRepPost((int) $id),
        ]));
    }

    public function patchRepPost(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $body = Request::jsonBody();
            $result = $this->core->patchRepPost((int) $id, $body);
            $this->audit->record($user, 'rep_posts.patch', 'rep_post', (int) $id, $body);
            Response::success(['post' => $result]);
        });
    }

    public function uploadRepPostMedia(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $file = $_FILES['media'] ?? $_FILES['file'] ?? $_FILES['image'] ?? [];
            if (($file['error'] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_OK) {
                throw new RuntimeException('MEDIA_UPLOAD_FAILED');
            }
            $tmpPath = (string) ($file['tmp_name'] ?? '');
            if ($tmpPath === '' || !is_uploaded_file($tmpPath)) {
                throw new RuntimeException('MEDIA_UPLOAD_FAILED');
            }
            $finfo = new \finfo(FILEINFO_MIME_TYPE);
            $mime = $finfo->file($tmpPath) ?: '';
            $ext = match ($mime) {
                'image/jpeg' => 'jpg',
                'image/png' => 'png',
                'image/webp' => 'webp',
                'video/mp4' => 'mp4',
                'audio/mpeg', 'audio/mp3', 'audio/wav', 'audio/ogg' => 'mp3',
                default => throw new RuntimeException('INVALID_MEDIA_TYPE'),
            };

            $dir = dirname(__DIR__, 2) . '/uploads/rep-posts';
            if (!is_dir($dir) && !mkdir($dir, 0775, true) && !is_dir($dir)) {
                throw new RuntimeException('DIR_CREATE_FAILED');
            }
            $filename = 'post_' . (int) $id . '_' . bin2hex(random_bytes(6)) . '.' . $ext;
            $target = $dir . '/' . $filename;
            if (!move_uploaded_file($tmpPath, $target)) {
                throw new RuntimeException('UPLOAD_MOVE_FAILED');
            }
            $url = '/uploads/rep-posts/' . $filename;
            $kind = str_starts_with($mime, 'video/') ? 'video' : (str_starts_with($mime, 'audio/') ? 'voice' : 'image');
            $updated = $this->core->patchRepPost((int) $id, ['mediaUrl' => $url, 'kind' => $kind]);
            $this->audit->record($user, 'rep_posts.upload_media', 'rep_post', (int) $id, ['mediaUrl' => $url]);
            Response::success(['post' => $updated, 'mediaUrl' => $url, 'kind' => $kind]);
        });
    }

    public function deleteRepPost(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $this->core->deleteRepPost((int) $id);
            $this->audit->record($user, 'rep_posts.delete', 'rep_post', (int) $id);
            Response::success(['deleted' => true]);
        });
    }

    public function hotTopics(array $user): void
    {
        Response::success($this->core->listHotTopics());
    }

    public function patchHotTopic(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $body = Request::jsonBody();
            $result = $this->core->patchHotTopic((int) $id, $body);
            $this->audit->record($user, 'hot_topics.patch', 'hot_topic', (int) $id, $body);
            Response::success(['topic' => $result]);
        });
    }

    public function homeCms(array $user): void
    {
        Response::success($this->core->homeCmsIndex());
    }

    public function createBanner(array $user): void
    {
        $this->wrap(function () use ($user): void {
            $result = $this->core->saveBanner(Request::jsonBody());
            $this->audit->record($user, 'home_cms.banner.create', 'home_banner', (int) ($result['id'] ?? 0));
            Response::success($result);
        });
    }

    public function updateBanner(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $result = $this->core->saveBanner(Request::jsonBody(), (int) $id);
            $this->audit->record($user, 'home_cms.banner.update', 'home_banner', (int) $id);
            Response::success($result);
        });
    }

    public function uploadBannerImage(array $user): void
    {
        $this->wrap(function (): void {
            $file = $_FILES['image'] ?? $_FILES['file'] ?? $_FILES['banner'] ?? [];
            if (($file['error'] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_OK) {
                throw new RuntimeException('BANNER_UPLOAD_FAILED');
            }
            $tmpPath = (string) ($file['tmp_name'] ?? '');
            if ($tmpPath === '' || !is_uploaded_file($tmpPath)) {
                throw new RuntimeException('BANNER_UPLOAD_FAILED');
            }
            $finfo = new \finfo(FILEINFO_MIME_TYPE);
            $mime = $finfo->file($tmpPath) ?: '';
            $ext = match ($mime) {
                'image/jpeg' => 'jpg',
                'image/png' => 'png',
                'image/webp' => 'webp',
                'image/gif' => 'gif',
                default => throw new RuntimeException('INVALID_IMAGE_TYPE'),
            };

            $dir = dirname(__DIR__, 2) . '/uploads/home-banners';
            if (!is_dir($dir) && !mkdir($dir, 0775, true) && !is_dir($dir)) {
                throw new RuntimeException('DIR_CREATE_FAILED');
            }
            $filename = 'banner_' . time() . '_' . bin2hex(random_bytes(4)) . '.' . $ext;
            $target = $dir . '/' . $filename;
            if (!move_uploaded_file($tmpPath, $target)) {
                throw new RuntimeException('UPLOAD_MOVE_FAILED');
            }
            $url = '/uploads/home-banners/' . $filename;
            Response::success(['imageUrl' => $url]);
        });
    }

    public function deleteBanner(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $this->core->deleteBanner((int) $id);
            $this->audit->record($user, 'home_cms.banner.delete', 'home_banner', (int) $id);
            Response::success(['deleted' => true]);
        });
    }

    public function createQuickAccess(array $user): void
    {
        $this->wrap(function () use ($user): void {
            $result = $this->core->saveQuickAccess(Request::jsonBody());
            $this->audit->record($user, 'home_cms.quick_access.create', 'home_quick_access', (int) ($result['id'] ?? 0));
            Response::success($result);
        });
    }

    public function updateQuickAccess(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $result = $this->core->saveQuickAccess(Request::jsonBody(), (int) $id);
            $this->audit->record($user, 'home_cms.quick_access.update', 'home_quick_access', (int) $id);
            Response::success($result);
        });
    }

    public function deleteQuickAccess(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $this->core->deleteQuickAccess((int) $id);
            $this->audit->record($user, 'home_cms.quick_access.delete', 'home_quick_access', (int) $id);
            Response::success(['deleted' => true]);
        });
    }

    public function createCivicUpdate(array $user): void
    {
        $this->wrap(function () use ($user): void {
            $result = $this->core->saveCivicUpdate(Request::jsonBody());
            $this->audit->record($user, 'home_cms.civic.create', 'civic_update', (int) ($result['id'] ?? 0));
            Response::success($result);
        });
    }

    public function updateCivicUpdate(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $result = $this->core->saveCivicUpdate(Request::jsonBody(), (int) $id);
            $this->audit->record($user, 'home_cms.civic.update', 'civic_update', (int) $id);
            Response::success($result);
        });
    }

    public function deleteCivicUpdate(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $this->core->deleteCivicUpdate((int) $id);
            $this->audit->record($user, 'home_cms.civic.delete', 'civic_update', (int) $id);
            Response::success(['deleted' => true]);
        });
    }

    public function civicTopics(array $user): void
    {
        Response::success(['topics' => $this->core->listCivicTopics()]);
    }

    public function createCivicTopic(array $user): void
    {
        $this->wrap(function () use ($user): void {
            $result = $this->core->saveCivicTopic(Request::jsonBody());
            $this->audit->record($user, 'civic_topics.create', 'civic_topic', (int) ($result['id'] ?? 0));
            Response::success($result);
        });
    }

    public function updateCivicTopic(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $result = $this->core->saveCivicTopic(Request::jsonBody(), (int) $id);
            $this->audit->record($user, 'civic_topics.update', 'civic_topic', (int) $id);
            Response::success($result);
        });
    }

    public function deleteCivicTopic(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $result = $this->core->deleteCivicTopic((int) $id);
            $this->audit->record($user, 'civic_topics.delete', 'civic_topic', (int) $id);
            Response::success($result);
        });
    }

    /** @return array<string, mixed> */
    private function query(): array
    {
        return Request::query() ?? [];
    }

    private function wrap(callable $fn): void
    {
        try {
            $fn();
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    private function handle(RuntimeException $e): void
    {
        $code = $e->getMessage();
        $map = [
            'USER_NOT_FOUND' => [404, 'کاربر یافت نشد.'],
            'USER_DELETED' => [400, 'کاربر حذف شده است.'],
            'INVALID_ROLE' => [400, 'نقش نامعتبر است.'],
            'LAST_ADMIN' => [400, 'نمی‌توان آخرین ادمین فعال را تغییر نقش داد.'],
            'SELF_DEMOTION' => [400, 'نمی‌توانید نقش خود را از مدیر خارج کنید.'],
            'REP_NOT_FOUND' => [404, 'نماینده یافت نشد.'],
            'SUGGESTION_NOT_FOUND' => [404, 'پیشنهاد یافت نشد.'],
            'INVALID_STATUS' => [400, 'وضعیت نامعتبر است.'],
            'MESSAGE_NOT_FOUND' => [404, 'پیام یافت نشد.'],
            'REQUEST_NOT_FOUND' => [404, 'درخواست یافت نشد.'],
            'ADMIN_REJECT_REASON_REQUIRED' => [422, 'برای رد درخواست، ذکر دلیل ادمین الزامی است.'],
            'ADMIN_CANNOT_APPROVE_CAPACITY' => [400, 'تأیید نهایی و کاهش ظرفیت فقط توسط نماینده انجام می‌شود.'],
            'POST_NOT_FOUND' => [404, 'پست یافت نشد.'],
            'TOPIC_NOT_FOUND' => [404, 'موضوع یافت نشد.'],
            'VALIDATION' => [422, 'ورودی ناقص است.'],
            'BULK_LIMIT' => [400, 'حداکثر ۵۰ مورد در هر عملیات گروهی مجاز است.'],
            'INVALID_PHONE' => [422, 'شماره موبایل معتبر نیست.'],
            'INVALID_USERNAME' => [422, 'نام کاربری معتبر نیست (۳–۳۲ حرف/عدد/_/-).'],
            'INVALID_PASSWORD' => [422, 'رمز عبور باید ۶ تا ۶۴ کاراکتر و بدون فاصله باشد.'],
            'USERNAME_TAKEN' => [409, 'این نام کاربری قبلاً استفاده شده است.'],
            'PHONE_ALREADY_EXISTS' => [409, 'این شماره قبلاً ثبت شده است.'],
            'CITY_NOT_FOUND' => [404, 'شهر انتخاب‌شده معتبر نیست.'],
            'SUPERVISOR_REQUIRED' => [422, 'برای مسئول دفتر، انتخاب نماینده الزامی است.'],
            'SUPERVISOR_NOT_FOUND' => [404, 'نمایندهٔ انتخاب‌شده یافت نشد یا فعال نیست.'],
            'AVATAR_TOO_LARGE' => [413, 'حجم تصویر بیش از ۵ مگابایت است.'],
            'AVATAR_INVALID_TYPE' => [415, 'فرمت تصویر باید JPG، PNG یا WebP باشد.'],
            'AVATAR_UPLOAD_FAILED' => [500, 'آپلود تصویر ناموفق بود.'],
        ];
        [$status, $message] = $map[$code] ?? [400, $code];
        Response::error($code, $message, $status);
    }
}
