<?php

declare(strict_types=1);

namespace Parlink\Api\OfficeChat;

use Parlink\Core\Response;
use Parlink\Services\OfficeChatService;
use Parlink\Utils\Request;
use RuntimeException;

final class OfficeChatController
{
    public function __construct(private readonly OfficeChatService $service)
    {
    }

    public function messages(array $user, string $peerId): void
    {
        try {
            $before = Request::query('beforeId');
            $after = Request::query('afterId');
            Response::success([
                'messages' => $this->service->messages(
                    $user,
                    (int) $peerId,
                    is_numeric($before) ? (int) $before : null,
                    is_numeric($after) ? (int) $after : null,
                ),
            ]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function post(array $user, string $peerId): void
    {
        try {
            Response::success([
                'message' => $this->service->post($user, (int) $peerId, Request::jsonBody()),
            ], 201);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function uploadAttachment(array $user, string $peerId): void
    {
        try {
            $file = $_FILES['file'] ?? $_FILES['attachment'] ?? [];
            $note = isset($_POST['body']) ? (string) $_POST['body'] : (isset($_POST['note']) ? (string) $_POST['note'] : null);
            Response::success([
                'message' => $this->service->uploadAttachment($user, (int) $peerId, $file, $note),
            ], 201);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function read(array $user, string $peerId): void
    {
        try {
            $result = $this->service->markRead($user, (int) $peerId);
            Response::success($result);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function inbox(array $user): void
    {
        try {
            $role = (string) ($user['role'] ?? '');
            if (!in_array($role, ['representative', 'office_chief', 'admin'], true)) {
                Response::error('FORBIDDEN', 'این بخش مخصوص دفتر نماینده است.', 403);
            }
            Response::success(['conversations' => $this->service->inbox($user)]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    private function fail(RuntimeException $e): void
    {
        $map = [
            'REP_NOT_FOUND' => [404, 'نماینده یافت نشد یا در پارلینک فعال نیست.'],
            'CITIZEN_NOT_FOUND' => [404, 'شهروند یافت نشد.'],
            'INVALID_BODY' => [422, 'متن پیام معتبر نیست.'],
            'MESSAGE_NOT_FOUND' => [404, 'پیام یافت نشد.'],
            'ATTACHMENT_MISSING' => [422, 'فایلی انتخاب نشده است.'],
            'ATTACHMENT_TOO_LARGE' => [422, 'حجم فایل بیش از ۱۵ مگابایت است.'],
            'ATTACHMENT_INVALID_TYPE' => [422, 'فرمت فایل مجاز نیست.'],
            'ATTACHMENT_UPLOAD_FAILED' => [500, 'بارگذاری فایل ناموفق بود.'],
            'FORBIDDEN' => [403, 'دسترسی مجاز نیست.'],
        ];
        [$status, $message] = $map[$e->getMessage()] ?? [400, 'درخواست ناموفق بود.'];
        Response::error($e->getMessage(), $message, $status);
    }
}
