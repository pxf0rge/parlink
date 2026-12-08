<?php

declare(strict_types=1);

namespace Parlink\Api\Support;

use Parlink\Core\Response;
use Parlink\Services\SupportService;
use Parlink\Utils\Request;
use RuntimeException;

/**
 * منابع حمایتی (اسکان/وام) و درخواست‌های مردمی + نظارت نماینده.
 */
final class SupportController
{
    public function __construct(private readonly SupportService $support)
    {
    }

    public function resources(array $user): void
    {
        try {
            $category = (string) (Request::query('category') ?? 'accommodation');
            $city = Request::query('city');
            $province = Request::query('province');
            $mine = Request::query('mine');
            $createdBy = null;
            if ($mine === '1' || $mine === 'true') {
                $createdBy = (int) $user['id'];
            }
            Response::success([
                'resources' => $this->support->resources(
                    $category,
                    is_string($city) ? $city : null,
                    is_string($province) ? $province : null,
                    $createdBy,
                ),
            ]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    /** ثبت دستی «مسکن» توسط نماینده/ادمین. */
    public function createResource(array $user): void
    {
        try {
            $this->ensureRepresentative($user);
            Response::success([
                'resource' => $this->support->createResource((int) $user['id'], Request::jsonBody()),
            ], 201);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function resourceDetail(array $user, string $id): void
    {
        try {
            Response::success(['resource' => $this->support->resourceDetail((int) $id)]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function createRequest(array $user): void
    {
        try {
            Response::success([
                'request' => $this->support->createRequest((int) $user['id'], Request::jsonBody()),
            ], 201);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function myRequests(array $user): void
    {
        try {
            Response::success(['requests' => $this->support->myRequests((int) $user['id'])]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    /** صف نظارت نماینده روی درخواست‌های حمایتی مردمی. */
    public function repRequests(array $user): void
    {
        try {
            $this->ensureRepresentative($user);
            Response::success(['requests' => $this->support->requestsForRepresentative((int) $user['id'])]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function reviewRequest(array $user, string $id): void
    {
        try {
            $this->ensureRepresentative($user);
            Response::success([
                'request' => $this->support->reviewRequest((int) $user['id'], (int) $id, Request::jsonBody()),
            ]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    /** بررسی اعتباری و تطبیق برنامه‌های وام (مثلاً وام مسکن روستایی). */
    public function loanCheck(array $user): void
    {
        try {
            Response::success(['check' => $this->support->loanCheck((int) $user['id'], Request::jsonBody())]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function loanPrograms(array $user): void
    {
        try {
            Response::success(['programs' => $this->support->loanPrograms()]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function creditProfile(array $user): void
    {
        try {
            Response::success(['profile' => $this->support->creditProfile((int) $user['id'])]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    private function ensureRepresentative(array $user): void
    {
        $role = (string) ($user['role'] ?? '');
        if (!in_array($role, ['representative', 'council_member', 'office_chief', 'admin'], true)) {
            Response::error('FORBIDDEN', 'این بخش مخصوص نمایندگان است.', 403);
        }
    }

    private function fail(RuntimeException $e): void
    {
        $map = [
            'SUPPORT_INVALID_CATEGORY' => [422, 'دسته‌بندی حمایتی معتبر نیست.'],
            'RESOURCE_NOT_FOUND' => [404, 'منبع حمایتی یافت نشد.'],
            'RESOURCE_TITLE_REQUIRED' => [422, 'نام مسکن الزامی است.'],
            'RESOURCE_CAPACITY_FULL' => [409, 'ظرفیت خالی این مسکن برای این تعداد نفر کافی نیست.'],
            'REQUEST_NOT_FOUND' => [404, 'درخواست یافت نشد.'],
            'REQUEST_INVALID_STATUS' => [400, 'وضعیت درخواستی معتبر نیست.'],
            'REQUEST_AWAITING_ADMIN' => [409, 'این درخواست هنوز توسط ادمین تأیید نشده است.'],
            'REQUEST_ALREADY_CLOSED' => [409, 'این درخواست قبلاً بسته شده است.'],
            'REJECT_REASON_REQUIRED' => [422, 'برای رد درخواست، ذکر دلیل الزامی است.'],
            'ADMIN_REJECT_REASON_REQUIRED' => [422, 'برای رد درخواست، ذکر دلیل ادمین الزامی است.'],
        ];
        [$status, $message] = $map[$e->getMessage()] ?? [400, 'درخواست ناموفق بود.'];
        Response::error($e->getMessage(), $message, $status);
    }
}
