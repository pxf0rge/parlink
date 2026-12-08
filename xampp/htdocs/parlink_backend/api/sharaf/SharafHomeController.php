<?php

declare(strict_types=1);

namespace Parlink\Api\Sharaf;

use PDO;
use Throwable;
use Parlink\Core\Response;
use Parlink\Middleware\SharafAuthMiddleware;
use Parlink\Services\SharafHomeService;
use Parlink\Utils\Request;

final class SharafHomeController
{
    private readonly SharafHomeService $homeService;

    public function __construct(
        private readonly PDO $db,
        private readonly ?SharafAuthMiddleware $authMiddleware = null
    ) {
        $this->homeService = new SharafHomeService($this->db);
    }

    public function overview(array $currentUser): void
    {
        try {
            $data = $this->homeService->getHomeOverview($currentUser);
            Response::success(['data' => $data]);
        } catch (Throwable $e) {
            Response::error('HOME_OVERVIEW_FAILED', $e->getMessage(), 500);
        }
    }

    public function events(): void
    {
        $currentUser = $this->authMiddleware?->authenticateOptional();
        $issueId = Request::query('issue_id');
        $roleId = Request::query('role_id');

        $issueId = is_string($issueId) && trim($issueId) !== '' ? trim($issueId) : null;
        $roleId = is_string($roleId) && trim($roleId) !== '' ? trim($roleId) : null;

        try {
            $events = $this->homeService->getEvents($currentUser, $issueId, $roleId);
            Response::success(['data' => $events]);
        } catch (Throwable $e) {
            Response::error('EVENTS_FETCH_FAILED', $e->getMessage(), 500);
        }
    }
}
