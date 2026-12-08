<?php

declare(strict_types=1);

namespace Parlink\Api\Sharaf;

use PDO;
use Throwable;
use Parlink\Core\Response;
use Parlink\Utils\Request;
use Parlink\Services\SharafIssueService;
use Parlink\Middleware\SharafAuthMiddleware;

final class SharafIssuesController
{
    private readonly SharafIssueService $issueService;

    public function __construct(
        private readonly PDO $db,
        private readonly array $config,
        private readonly ?SharafAuthMiddleware $authMiddleware = null
    ) {
        $this->issueService = new SharafIssueService($this->db);
    }

    public function list(): void
    {
        $currentUser = $this->authMiddleware?->authenticateOptional();
        $priority = Request::query('priority');
        $search = Request::query('search');
        $category = Request::query('category');

        $priority = is_string($priority) && $priority !== '' ? trim($priority) : null;
        $search = is_string($search) && $search !== '' ? trim($search) : null;
        $category = is_string($category) && $category !== '' ? trim($category) : null;

        try {
            $issues = $this->issueService->listIssues($priority, $search, $category, $currentUser);
            $categories = $this->issueService->listCategories();
            Response::success([
                'data' => $issues,
                'categories' => $categories,
            ]);
        } catch (Throwable $e) {
            Response::error('ISSUES_FETCH_FAILED', $e->getMessage(), 500);
        }
    }

    public function myProposals(array $currentUser): void
    {
        try {
            $proposals = $this->issueService->getMyIssueProposals((int) $currentUser['id']);
            Response::success(['data' => $proposals]);
        } catch (Throwable $e) {
            Response::error('PROPOSALS_FETCH_FAILED', $e->getMessage(), 500);
        }
    }

    public function detail(string $id): void
    {
        $currentUser = null;
        if ($this->authMiddleware) {
            $currentUser = $this->authMiddleware->authenticateOptional();
        }

        try {
            $detail = $this->issueService->getIssueDetail($id, $currentUser);
            Response::success(['data' => $detail]);
        } catch (Throwable $e) {
            Response::error('ISSUE_NOT_FOUND', $e->getMessage(), 404);
        }
    }

    public function apply(string $id, array $currentUser): void
    {
        $body = Request::jsonBody();
        $invitationId = isset($body['invitation_id']) && (int) $body['invitation_id'] > 0
            ? (int) $body['invitation_id']
            : null;
        $claimedTask = !empty($body['claimed_task']);

        try {
            $result = $this->issueService->applyForIssue(
                (int) $currentUser['id'],
                $id,
                $invitationId,
                $claimedTask
            );
            Response::success($result);
        } catch (Throwable $e) {
            Response::error('ISSUE_APPLY_FAILED', $e->getMessage(), 400);
        }
    }
}
