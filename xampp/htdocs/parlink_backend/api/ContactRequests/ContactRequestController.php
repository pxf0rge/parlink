<?php

declare(strict_types=1);

namespace Parlink\Api\ContactRequests;

use Parlink\Core\Response;
use Parlink\Services\ContactRequestService;
use Parlink\Utils\Request;
use RuntimeException;

final class ContactRequestController
{
    public function __construct(private readonly ContactRequestService $service)
    {
    }

    public function create(array $user): void
    {
        try {
            Response::success([
                'request' => $this->service->create((int) $user['id'], Request::jsonBody()),
            ], 201);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function uploadAttachment(array $user): void
    {
        try {
            $file = $_FILES['file'] ?? $_FILES['attachment'] ?? [];
            Response::success([
                'attachment' => $this->service->uploadAttachment((int) $user['id'], $file),
            ], 201);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function mine(array $user): void
    {
        try {
            Response::success(['requests' => $this->service->mine((int) $user['id'])]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function show(array $user, string $id): void
    {
        try {
            Response::success([
                'request' => $this->service->detail($user, (int) $id),
            ]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function inbox(array $user): void
    {
        try {
            $this->ensureOffice($user);
            Response::success(['requests' => $this->service->inbox($user)]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function review(array $user, string $id): void
    {
        try {
            $this->ensureOffice($user);
            Response::success([
                'request' => $this->service->review($user, (int) $id, Request::jsonBody()),
            ]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    private function ensureOffice(array $user): void
    {
        $role = (string) ($user['role'] ?? '');
        if (!in_array($role, ['representative', 'office_chief', 'admin'], true)) {
            Response::error('FORBIDDEN', 'این بخش مخصوص دفتر نماینده است.', 403);
        }
    }

    private function fail(RuntimeException $e): void
    {
        $map = [
            'REP_NOT_FOUND' => [404, 'نماینده یافت نشد یا در پارلینک فعال نیست.'],
            'INVALID_SUBJECT' => [422, 'موضوع درخواست معتبر نیست.'],
            'INVALID_PRIORITY' => [422, 'اولویت درخواست معتبر نیست.'],
            'INVALID_DESCRIPTION' => [422, 'توضیح درخواست الزامی است.'],
            'REQUEST_NOT_FOUND' => [404, 'درخواست یافت نشد.'],
            'INVALID_STATUS' => [422, 'وضعیت درخواستی معتبر نیست.'],
            'REJECT_REASON_REQUIRED' => [422, 'برای رد درخواست، ذکر دلیل الزامی است.'],
            'INFO_NOTE_REQUIRED' => [422, 'برای درخواست اطلاعات بیشتر، نوشتن توضیح الزامی است.'],
            'FORBIDDEN' => [403, 'دسترسی مجاز نیست.'],
            'ATTACHMENT_UPLOAD_FAILED' => [400, 'آپلود پیوست ناموفق بود.'],
            'ATTACHMENT_TOO_LARGE' => [400, 'حجم پیوست بیش از ۸ مگابایت است.'],
            'ATTACHMENT_INVALID_TYPE' => [400, 'فرمت پیوست مجاز نیست (تصویر یا PDF/Word).'],
            'USER_NOT_FOUND' => [404, 'کاربر یافت نشد.'],
        ];
        [$status, $message] = $map[$e->getMessage()] ?? [400, 'درخواست ناموفق بود.'];
        Response::error($e->getMessage(), $message, $status);
    }
}
