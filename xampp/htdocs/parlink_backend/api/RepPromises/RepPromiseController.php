<?php

declare(strict_types=1);

namespace Parlink\Api\RepPromises;

use Parlink\Core\Response;
use Parlink\Services\RepPromiseService;
use Parlink\Utils\Request;
use RuntimeException;

final class RepPromiseController
{
    public function __construct(private readonly RepPromiseService $service)
    {
    }

    public function index(array $user): void
    {
        try {
            Response::success(['promises' => $this->service->list($user)]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function create(array $user): void
    {
        try {
            Response::success([
                'promise' => $this->service->create($user, Request::jsonBody()),
            ], 201);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function patch(array $user, string $id): void
    {
        try {
            Response::success([
                'promise' => $this->service->patch($user, (int) $id, Request::jsonBody()),
            ]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function addProgress(array $user, string $id): void
    {
        try {
            Response::success([
                'promise' => $this->service->addProgress($user, (int) $id, Request::jsonBody()),
            ]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    private function fail(RuntimeException $e): void
    {
        $map = [
            'PROMISE_NOT_FOUND' => [404, 'وعده یافت نشد.'],
            'VALIDATION_EMPTY' => [422, 'عنوان و توضیحات الزامی است.'],
            'INVALID_STATUS' => [422, 'وضعیت معتبر نیست.'],
            'FORBIDDEN' => [403, 'دسترسی مجاز نیست.'],
        ];
        [$status, $message] = $map[$e->getMessage()] ?? [400, 'درخواست ناموفق بود.'];
        Response::error($e->getMessage(), $message, $status);
    }
}
