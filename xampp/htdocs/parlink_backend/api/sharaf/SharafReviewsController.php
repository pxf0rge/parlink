<?php

declare(strict_types=1);

namespace Parlink\Api\Sharaf;

use PDO;
use Throwable;
use Parlink\Core\Response;
use Parlink\Utils\Request;
use Parlink\Services\SharafReviewService;

final class SharafReviewsController
{
    private readonly SharafReviewService $reviewService;

    public function __construct(
        private readonly PDO $db,
        private readonly array $config
    ) {
        $this->reviewService = new SharafReviewService($this->db);
    }

    public function action(string $recordId, array $currentUser): void
    {
        $body = Request::jsonBody();

        try {
            $result = $this->reviewService->reviewAction($currentUser, $recordId, $body);
            Response::success($result);
        } catch (Throwable $e) {
            $status = str_contains($e->getMessage(), 'دسترسی') ? 403 : 422;
            Response::error('REVIEW_ACTION_FAILED', $e->getMessage(), $status);
        }
    }

    public function queue(array $currentUser): void
    {
        $reviewerRole = (string) ($currentUser['role_id'] ?? '');
        $allowedRoles = ['workgroup_lead', 'network_secretary', 'mp_office', 'admin'];

        if (!in_array($reviewerRole, $allowedRoles, true) && empty($currentUser['is_coordinator'])) {
            Response::error('FORBIDDEN', 'شما دسترسی به صف داوری را ندارید.', 403);
        }

        $issueId = Request::query('issue_id');
        $kind = Request::query('kind');
        $submissionDate = Request::query('submission_date');

        $issueId = is_string($issueId) && $issueId !== '' ? trim($issueId) : null;
        $kind = is_string($kind) && $kind !== '' ? trim($kind) : null;
        $submissionDate = is_string($submissionDate) && $submissionDate !== '' ? trim($submissionDate) : null;

        try {
            $queue = $this->reviewService->getQueue($issueId, $kind, $submissionDate);
            Response::success(['data' => $queue]);
        } catch (Throwable $e) {
            Response::error('REVIEW_QUEUE_FAILED', $e->getMessage(), 500);
        }
    }
}
