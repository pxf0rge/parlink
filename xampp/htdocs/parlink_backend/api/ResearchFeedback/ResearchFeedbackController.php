<?php

declare(strict_types=1);

namespace Parlink\Api\ResearchFeedback;

use Parlink\Core\Response;
use Parlink\Services\ResearchCenterFeedbackService;
use Parlink\Utils\Request;
use RuntimeException;

final class ResearchFeedbackController
{
    public function __construct(private readonly ResearchCenterFeedbackService $service)
    {
    }

    public function create(array $user): void
    {
        try {
            Response::success(
                ['item' => $this->service->create((int) $user['id'], Request::jsonBody())],
                201
            );
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function mine(array $user): void
    {
        try {
            Response::success(['items' => $this->service->listMine((int) $user['id'])]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function adminList(array $user): void
    {
        try {
            Response::success($this->service->listAdmin(is_array(Request::query()) ? Request::query() : []));
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function adminPatch(array $user, string $id): void
    {
        try {
            Response::success([
                'item' => $this->service->updateStatus((int) $id, Request::jsonBody()),
            ]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    private function fail(RuntimeException $e): void
    {
        $map = [
            'NOT_FOUND' => [404, 'پیام یافت نشد.'],
            'VALIDATION' => [422, 'ورودی نامعتبر است.'],
            'FORBIDDEN' => [403, 'دسترسی مجاز نیست.'],
        ];
        [$status, $message] = $map[$e->getMessage()] ?? [400, $e->getMessage()];
        Response::error($e->getMessage(), $message, $status);
    }
}
