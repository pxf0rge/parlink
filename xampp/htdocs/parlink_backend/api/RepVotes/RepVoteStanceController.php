<?php

declare(strict_types=1);

namespace Parlink\Api\RepVotes;

use Parlink\Core\Response;
use Parlink\Services\RepVoteStanceService;
use Parlink\Utils\Request;
use RuntimeException;

final class RepVoteStanceController
{
    public function __construct(private readonly RepVoteStanceService $service)
    {
    }

    /** فهرست عمومی آرا/مواضع یک نماینده. */
    public function listPublic(array $user, string $repUserId): void
    {
        try {
            $type = Request::query('type');
            $q = Request::query('q');
            Response::success([
                'items' => $this->service->listPublic(
                    (int) $repUserId,
                    is_string($type) ? $type : null,
                    is_string($q) ? $q : null,
                ),
            ]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function listMine(array $user): void
    {
        try {
            $type = Request::query('type');
            $q = Request::query('q');
            Response::success([
                'items' => $this->service->listMine(
                    $user,
                    is_string($type) ? $type : null,
                    is_string($q) ? $q : null,
                ),
            ]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function create(array $user): void
    {
        try {
            Response::success([
                'item' => $this->service->create($user, Request::jsonBody()),
            ], 201);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function update(array $user, string $id): void
    {
        try {
            Response::success([
                'item' => $this->service->update($user, (int) $id, Request::jsonBody()),
            ]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function delete(array $user, string $id): void
    {
        try {
            $this->service->delete($user, (int) $id);
            Response::success(['deleted' => true]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    private function fail(RuntimeException $e): void
    {
        $map = [
            'ENTRY_NOT_FOUND' => [404, 'مورد یافت نشد.'],
            'REP_NOT_FOUND' => [404, 'نماینده یافت نشد.'],
            'VALIDATION_EMPTY' => [422, 'عنوان الزامی است.'],
            'INVALID_TYPE' => [422, 'نوع معتبر نیست.'],
            'INVALID_RESULT' => [422, 'نتیجه رأی معتبر نیست.'],
            'FORBIDDEN' => [403, 'دسترسی مجاز نیست.'],
        ];
        [$status, $message] = $map[$e->getMessage()] ?? [400, 'درخواست ناموفق بود.'];
        Response::error($e->getMessage(), $message, $status);
    }
}
