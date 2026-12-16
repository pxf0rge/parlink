<?php

declare(strict_types=1);

namespace Parlink\Api\Sharaf;

use PDO;
use Throwable;
use InvalidArgumentException;
use RuntimeException;
use Parlink\Core\Response;
use Parlink\Utils\Request;
use Parlink\Services\SharafAiService;

final class SharafAiController
{
    private readonly SharafAiService $aiService;

    public function __construct(
        private readonly PDO $db,
        private readonly array $config
    ) {
        $this->aiService = new SharafAiService($this->db, $this->config);
    }

    public function generate(array $currentUser): void
    {
        $body = Request::jsonBody();
        if (empty($body['role_id']) && !empty($currentUser['role_id'])) {
            $body['role_id'] = (string) $currentUser['role_id'];
        }

        try {
            $result = $this->aiService->generate((int) $currentUser['id'], $body);
            Response::success($result);
        } catch (InvalidArgumentException $e) {
            Response::error('AI_VALIDATION_ERROR', $e->getMessage(), 422);
        } catch (Throwable $e) {
            $code = (int) $e->getCode();
            if ($code === 503) {
                Response::error('AI_SERVICE_UNAVAILABLE', $e->getMessage(), 503);
            }
            $status = ($code >= 400 && $code < 600) ? $code : 500;
            $safeMessage = $status >= 500
                ? 'خطای داخلی سرویس هوش مصنوعی رخ داد.'
                : $e->getMessage();
            Response::error('AI_GENERATION_FAILED', $safeMessage, $status);
        }
    }

    public function savedDrafts(array $currentUser): void
    {
        try {
            $drafts = $this->aiService->getSavedDrafts((int) $currentUser['id']);
            Response::success(['data' => $drafts]);
        } catch (Throwable $e) {
            Response::error('SAVED_DRAFTS_FAILED', $e->getMessage(), 500);
        }
    }

    public function deleteDraft(int $draftId, array $currentUser): void
    {
        try {
            $this->aiService->deleteSavedDraft((int) $currentUser['id'], $draftId);
            Response::success(['message' => 'پیش‌نویس هوشمند با موفقیت حذف شد.']);
        } catch (InvalidArgumentException $e) {
            Response::error('INVALID_DRAFT_ID', $e->getMessage(), 422);
        } catch (RuntimeException $e) {
            Response::error('DRAFT_NOT_FOUND', $e->getMessage(), 404);
        } catch (Throwable $e) {
            Response::error('DELETE_DRAFT_FAILED', $e->getMessage(), 500);
        }
    }
}
