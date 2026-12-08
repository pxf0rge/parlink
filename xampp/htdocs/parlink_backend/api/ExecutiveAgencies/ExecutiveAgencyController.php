<?php

declare(strict_types=1);

namespace Parlink\Api\ExecutiveAgencies;

use Parlink\Core\Response;
use Parlink\Services\ExecutiveAgencyService;
use Parlink\Utils\Request;
use RuntimeException;

final class ExecutiveAgencyController
{
    public function __construct(private readonly ExecutiveAgencyService $service)
    {
    }

    public function index(array $user): void
    {
        try {
            $this->ensureRep($user);
            Response::success(['agencies' => $this->service->list(is_array(Request::query()) ? Request::query() : [])]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function show(array $user, string $id): void
    {
        try {
            $this->ensureRep($user);
            Response::success([
                'agency' => $this->service->get((int) $id, (int) $user['id']),
            ]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function postMessage(array $user, string $id): void
    {
        try {
            $this->ensureRep($user);
            Response::success(
                $this->service->postMessage((int) $user['id'], (int) $id, Request::jsonBody()),
                201
            );
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    /** @param array<string, mixed> $user */
    private function ensureRep(array $user): void
    {
        $role = (string) ($user['role'] ?? '');
        if (!in_array($role, ['representative', 'office_chief', 'admin'], true)) {
            throw new RuntimeException('FORBIDDEN');
        }
    }

    private function fail(RuntimeException $e): void
    {
        $map = [
            'AGENCY_NOT_FOUND' => [404, 'دستگاه اجرایی یافت نشد.'],
            'VALIDATION' => [422, 'متن پیام نامعتبر است.'],
            'FORBIDDEN' => [403, 'دسترسی مجاز نیست.'],
        ];
        [$status, $message] = $map[$e->getMessage()] ?? [400, $e->getMessage()];
        Response::error($e->getMessage(), $message, $status);
    }
}
