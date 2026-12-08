<?php

declare(strict_types=1);

namespace Parlink\Api\Notifications;

use Parlink\Core\Response;
use Parlink\Models\UserDeviceToken;
use Parlink\Services\NotificationService;
use Parlink\Utils\Request;
use RuntimeException;

final class NotificationController
{
    public function __construct(
        private readonly NotificationService $service,
        private readonly ?UserDeviceToken $deviceTokens = null,
    ) {
    }

    public function index(array $user): void
    {
        try {
            Response::success($this->service->inbox($user));
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function markRead(array $user, string $id): void
    {
        try {
            Response::success($this->service->markRead($user, (int) $id));
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function markAllRead(array $user): void
    {
        try {
            Response::success($this->service->markAllRead($user));
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function getSettings(array $user): void
    {
        try {
            Response::success($this->service->getSettings($user));
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function updateSettings(array $user): void
    {
        try {
            Response::success(
                $this->service->updateSettings($user, Request::jsonBody())
            );
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function registerDevice(array $user): void
    {
        try {
            if ($this->deviceTokens === null) {
                Response::success(['registered' => false, 'message' => 'Device tokens model not configured']);
                return;
            }

            $body = Request::jsonBody();
            $token = trim((string) ($body['fcm_token'] ?? $body['fcmToken'] ?? ''));
            if ($token === '') {
                throw new RuntimeException('VALIDATION_EMPTY');
            }

            $platform = (string) ($body['platform'] ?? 'android');
            $model = isset($body['device_model']) || isset($body['deviceModel'])
                ? (string) ($body['device_model'] ?? $body['deviceModel'])
                : null;

            $this->deviceTokens->upsertToken((int) $user['id'], $token, $platform, $model);
            Response::success(['registered' => true]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function unregisterDevice(array $user): void
    {
        try {
            if ($this->deviceTokens === null) {
                Response::success(['unregistered' => false]);
                return;
            }

            $body = Request::jsonBody();
            $token = trim((string) ($body['fcm_token'] ?? $body['fcmToken'] ?? ''));
            if ($token !== '') {
                $this->deviceTokens->removeToken((int) $user['id'], $token);
            }

            Response::success(['unregistered' => true]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function adminBroadcast(): void
    {
        try {
            $body = Request::jsonBody();
            $title = trim((string) ($body['title'] ?? ''));
            $content = trim((string) ($body['body'] ?? ''));
            $category = (string) ($body['category'] ?? 'system');
            $target = (string) ($body['target'] ?? 'all');
            if ($title === '' || $content === '') {
                throw new RuntimeException('VALIDATION_EMPTY');
            }
            $sent = $this->service->broadcast($title, $content, $category, $target);
            Response::success(['sentCount' => $sent, 'message' => "اعلان به {$sent} کاربر با موفقیت ارسال شد."]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function adminList(): void
    {
        try {
            $limit = isset($_GET['limit']) ? (int) $_GET['limit'] : 50;
            Response::success($this->service->adminListRecent($limit));
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    private function fail(RuntimeException $e): void
    {
        $map = [
            'NOTIF_NOT_FOUND' => [404, 'اعلان یافت نشد.'],
            'VALIDATION_EMPTY' => [422, 'اطلاعات ارسالی نامعتبر یا خالی است.'],
            'FORBIDDEN' => [403, 'دسترسی مجاز نیست.'],
        ];
        [$status, $message] = $map[$e->getMessage()] ?? [400, 'درخواست ناموفق بود.'];
        Response::error($e->getMessage(), $message, $status);
    }
}
