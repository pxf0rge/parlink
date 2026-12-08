<?php

declare(strict_types=1);

namespace Parlink\Api\Representatives;

use Parlink\Core\Response;
use Parlink\Services\RepGamificationService;
use Parlink\Utils\Request;
use RuntimeException;

final class RepGamificationController
{
    public function __construct(private readonly RepGamificationService $service)
    {
    }

    public function submitFeedback(array $user, string $repId): void
    {
        try {
            $body = Request::jsonBody() ?? [];
            $userId = (int) $user['id'];
            $result = $this->service->submitFeedback($userId, (int) $repId, $body);
            Response::success($result);
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function scoreboard(?array $user = null): void
    {
        try {
            $page = (int) Request::query('page', 1);
            $perPage = (int) Request::query('perPage', 20);
            $provinceId = Request::query('provinceId') ? (int) Request::query('provinceId') : null;

            $result = $this->service->getScoreboard($page, $perPage, $provinceId);
            Response::success($result);
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function profile(?array $user = null, string $repId = ''): void
    {
        try {
            $result = $this->service->getProfile((int) $repId);
            Response::success($result);
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function recalculate(array $user): void
    {
        try {
            $this->service->recalculate();
            Response::success(['recalculated' => true]);
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    private function handle(RuntimeException $e): void
    {
        $map = [
            'INVALID_RATING' => [422, 'امتیاز باید عددی بین ۱ تا ۵ باشد.'],
            'REPRESENTATIVE_NOT_FOUND' => [404, 'نماینده یافت نشد.'],
        ];
        [$status, $message] = $map[$e->getMessage()] ?? [400, $e->getMessage()];
        Response::error($e->getMessage(), $message, $status);
    }
}
