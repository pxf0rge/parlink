<?php

declare(strict_types=1);

namespace Parlink\Api\Sharaf;

use PDO;
use Throwable;
use Parlink\Core\Response;
use Parlink\Utils\Request;
use Parlink\Services\SharafInvitationService;

final class SharafInvitationsController
{
    private readonly SharafInvitationService $invitationService;

    public function __construct(
        private readonly PDO $db,
        private readonly array $config
    ) {
        $this->invitationService = new SharafInvitationService($this->db);
    }

    public function myInvitations(array $currentUser): void
    {
        try {
            $invitations = $this->invitationService->getMyInvitations($currentUser);
            Response::success(['data' => $invitations]);
        } catch (Throwable $e) {
            Response::error('INVITATIONS_FETCH_FAILED', $e->getMessage(), 500);
        }
    }

    public function myCollaborations(array $currentUser): void
    {
        try {
            $collaborations = $this->invitationService->getMyCollaborations($currentUser);
            Response::success(['data' => $collaborations]);
        } catch (Throwable $e) {
            Response::error('COLLABORATIONS_FETCH_FAILED', $e->getMessage(), 500);
        }
    }

    public function respond(string|int $id, array $currentUser): void
    {
        $body = Request::jsonBody();
        $action = trim((string) ($body['action'] ?? ''));

        if ($action === '') {
            Response::error('VALIDATION_ERROR', 'نوع پاسخ (action) الزامی است.', 422);
        }

        try {
            $result = $this->invitationService->respond((int) $currentUser['id'], (int) $id, $action);
            Response::success($result);
        } catch (Throwable $e) {
            $code = (int) $e->getCode();
            $status = in_array($code, [403, 404, 409, 410, 422], true) ? $code : 400;
            Response::error('INVITATION_RESPONSE_FAILED', $e->getMessage(), $status);
        }
    }
}
