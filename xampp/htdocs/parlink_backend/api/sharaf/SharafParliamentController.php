<?php

declare(strict_types=1);

namespace Parlink\Api\Sharaf;

use PDO;
use Throwable;
use Parlink\Core\Response;
use Parlink\Utils\Request;
use Parlink\Services\SharafParliamentService;

final class SharafParliamentController
{
    private readonly SharafParliamentService $parliamentService;

    public function __construct(
        private readonly PDO $db,
        private readonly array $config
    ) {
        $this->parliamentService = new SharafParliamentService($this->db);
    }

    public function pipeline(string $issueId): void
    {
        try {
            $pipeline = $this->parliamentService->getPipeline($issueId);
            Response::success(['data' => $pipeline]);
        } catch (Throwable $e) {
            Response::error('PIPELINE_FETCH_FAILED', $e->getMessage(), 404);
        }
    }

    public function compilePacket(array $currentUser): void
    {
        $body = Request::jsonBody();

        try {
            $result = $this->parliamentService->compilePacket($currentUser, $body);
            Response::success($result);
        } catch (Throwable $e) {
            $status = str_contains($e->getMessage(), 'مجاز') ? 403 : 422;
            Response::error('PACKET_COMPILE_FAILED', $e->getMessage(), $status);
        }
    }

    public function mpInquiry(string $packetId, array $currentUser): void
    {
        $body = Request::jsonBody();
        $question = trim((string) ($body['question_text'] ?? ''));

        try {
            $result = $this->parliamentService->submitMpInquiry($currentUser, $packetId, $question);
            Response::success($result);
        } catch (Throwable $e) {
            $code = (int) $e->getCode();
            if ($code === 404) {
                Response::error('PACKET_NOT_FOUND', $e->getMessage(), 404);
            } elseif ($code === 409) {
                Response::error('DUPLICATE_MP_QUESTION', $e->getMessage(), 409);
            } elseif ($code === 403 || str_contains($e->getMessage(), 'مجاز')) {
                Response::error('FORBIDDEN', $e->getMessage(), 403);
            } else {
                Response::error('MP_INQUIRY_FAILED', $e->getMessage(), 422);
            }
        }
    }
}
