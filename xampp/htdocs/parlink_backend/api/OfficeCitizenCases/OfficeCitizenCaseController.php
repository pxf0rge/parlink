<?php

declare(strict_types=1);

namespace Parlink\Api\OfficeCitizenCases;

use Parlink\Core\Response;
use Parlink\Services\OfficeCitizenCaseService;
use Parlink\Utils\Request;
use RuntimeException;

/** صندوق درخواست‌های مردمی دفتر نماینده. */
final class OfficeCitizenCaseController
{
    public function __construct(private readonly OfficeCitizenCaseService $service)
    {
    }

    public function inbox(array $user): void
    {
        try {
            $this->ensureOffice($user);
            Response::success(['cases' => $this->service->inbox($user)]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function show(array $user, string $id): void
    {
        try {
            $this->ensureOffice($user);
            Response::success(['case' => $this->service->detail($user, (int) $id)]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function create(array $user): void
    {
        try {
            Response::success([
                'case' => $this->service->create($user, Request::jsonBody()),
            ], 201);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function setStatus(array $user, string $id): void
    {
        try {
            $this->ensureOffice($user);
            Response::success([
                'case' => $this->service->setStatus($user, (int) $id, Request::jsonBody()),
            ]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function respond(array $user, string $id): void
    {
        try {
            $this->ensureOffice($user);
            Response::success([
                'case' => $this->service->respond($user, (int) $id, Request::jsonBody()),
            ]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function addNote(array $user, string $id): void
    {
        try {
            $this->ensureOffice($user);
            Response::success([
                'case' => $this->service->addNote($user, (int) $id, Request::jsonBody()),
            ]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function refer(array $user, string $id): void
    {
        try {
            $this->ensureOffice($user);
            Response::success([
                'case' => $this->service->refer($user, (int) $id, Request::jsonBody()),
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
            'CASE_NOT_FOUND' => [404, 'پرونده یافت نشد.'],
            'REP_NOT_FOUND' => [404, 'نماینده یافت نشد یا فعال نیست.'],
            'CITIZEN_NAME_REQUIRED' => [422, 'نام شهروند الزامی است.'],
            'VALIDATION_EMPTY' => [422, 'عنوان و متن درخواست الزامی است.'],
            'INVALID_STATUS' => [422, 'وضعیت درخواستی معتبر نیست.'],
            'ORG_REQUIRED' => [422, 'نام نهاد ارجاع الزامی است.'],
            'FORBIDDEN' => [403, 'دسترسی مجاز نیست.'],
        ];
        [$status, $message] = $map[$e->getMessage()] ?? [400, 'درخواست ناموفق بود.'];
        Response::error($e->getMessage(), $message, $status);
    }
}
