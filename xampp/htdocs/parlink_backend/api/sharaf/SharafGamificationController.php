<?php

declare(strict_types=1);

namespace Parlink\Api\Sharaf;

use PDO;
use Throwable;
use Parlink\Core\Response;
use Parlink\Utils\Request;
use Parlink\Services\SharafGamificationService;

final class SharafGamificationController
{
    private readonly SharafGamificationService $gamificationService;

    public function __construct(
        private readonly PDO $db,
        private readonly array $config
    ) {
        $this->gamificationService = new SharafGamificationService($this->db);
    }

    public function status(array $currentUser): void
    {
        try {
            $status = $this->gamificationService->getStatus($currentUser);
            Response::success(['data' => $status]);
        } catch (Throwable $e) {
            Response::error('GAMIFICATION_STATUS_FAILED', $e->getMessage(), 500);
        }
    }

    public function claimQuest(array $currentUser): void
    {
        $body = Request::jsonBody();
        $questId = trim((string) ($body['quest_id'] ?? ''));

        if ($questId === '') {
            Response::error('VALIDATION_ERROR', 'شناسه مأموریت (quest_id) الزامی است.', 422);
        }

        try {
            $result = $this->gamificationService->claimQuest($currentUser, $questId);
            Response::success($result);
        } catch (\InvalidArgumentException $e) {
            Response::error('QUEST_NOT_FOUND', $e->getMessage(), 404);
        } catch (Throwable $e) {
            if ($e->getMessage() === 'QUEST_ALREADY_CLAIMED') {
                Response::error('QUEST_ALREADY_CLAIMED', 'پاداش این مأموریت قبلاً دریافت شده است.', 409);
                return;
            }
            Response::error('QUEST_CLAIM_FAILED', $e->getMessage(), 422);
        }
    }
}
