<?php

declare(strict_types=1);

namespace Parlink\Api\Sharaf;

use PDO;
use Throwable;
use Parlink\Core\Response;
use Parlink\Utils\Request;
use Parlink\Services\SharafEducationService;

final class SharafEducationController
{
    private readonly SharafEducationService $educationService;

    public function __construct(
        private readonly PDO $db,
        private readonly array $config
    ) {
        $this->educationService = new SharafEducationService($this->db);
    }

    public function currentMission(array $currentUser): void
    {
        try {
            $mission = $this->educationService->getCurrentMission($currentUser);
            Response::success(['data' => $mission]);
        } catch (Throwable $e) {
            Response::error('MISSION_FETCH_FAILED', $e->getMessage(), 500);
        }
    }

    public function progressMission(array $currentUser): void
    {
        $body = Request::jsonBody();

        try {
            $result = $this->educationService->progressMission($currentUser, $body);
            Response::success($result);
        } catch (Throwable $e) {
            Response::error('MISSION_PROGRESS_FAILED', $e->getMessage(), 422);
        }
    }

    public function studentTasks(array $currentUser): void
    {
        try {
            $tasks = $this->educationService->getStudentTasks($currentUser);
            Response::success(['data' => $tasks]);
        } catch (Throwable $e) {
            Response::error('STUDENT_TASKS_FETCH_FAILED', $e->getMessage(), 500);
        }
    }

    public function claimTask(array $currentUser): void
    {
        $body = Request::jsonBody();

        try {
            $result = $this->educationService->claimStudentTask($currentUser, $body);
            Response::success($result);
        } catch (Throwable $e) {
            Response::error('TASK_CLAIM_FAILED', $e->getMessage(), 422);
        }
    }
}
