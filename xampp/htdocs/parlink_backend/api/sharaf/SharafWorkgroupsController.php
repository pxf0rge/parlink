<?php

declare(strict_types=1);

namespace Parlink\Api\Sharaf;

use InvalidArgumentException;
use PDO;
use Throwable;
use Parlink\Core\Response;
use Parlink\Middleware\SharafAuthMiddleware;
use Parlink\Services\SharafWorkgroupApplicationService;
use Parlink\Services\SharafWorkgroupInvitationService;
use Parlink\Services\SharafWorkgroupManagementService;
use Parlink\Utils\Request;

final class SharafWorkgroupsController
{
    private readonly SharafWorkgroupApplicationService $service;
    private readonly SharafWorkgroupInvitationService $invitationService;
    private readonly SharafWorkgroupManagementService $managementService;

    public function __construct(
        private readonly PDO $db,
        private readonly array $config,
        private readonly ?SharafAuthMiddleware $authMiddleware = null
    ) {
        $this->service = new SharafWorkgroupApplicationService($this->db);
        $this->invitationService = new SharafWorkgroupInvitationService($this->db);
        $this->managementService = new SharafWorkgroupManagementService($this->db);
    }

    public function list(): void
    {
        $currentUser = $this->authMiddleware?->authenticateOptional();
        try {
            $items = $this->service->listWorkgroups($currentUser);
            Response::success(['data' => $items]);
        } catch (Throwable) {
            Response::error('WORKGROUPS_FETCH_FAILED', 'خطا در دریافت فهرست کارگروه‌ها.', 500);
        }
    }

    public function apply(string $workgroupId, array $currentUser): void
    {
        $body = Request::jsonBody();
        try {
            $app = $this->service->submitApplication($currentUser, (int) $workgroupId, $body);
            Response::success(['success' => true, 'data' => $app], 201);
        } catch (InvalidArgumentException $e) {
            Response::error('VALIDATION_ERROR', $e->getMessage(), 422);
        } catch (Throwable $e) {
            $this->handleException($e, 'APPLICATION_SUBMIT_FAILED');
        }
    }

    public function myApplications(array $currentUser): void
    {
        try {
            $items = $this->service->getMyApplications((int) $currentUser['id']);
            Response::success(['data' => $items]);
        } catch (Throwable) {
            Response::error('APPLICATIONS_FETCH_FAILED', 'خطا در دریافت درخواست‌های شما.', 500);
        }
    }

    public function listApplications(string $workgroupId, array $currentUser): void
    {
        $status = Request::query('status', 'pending');
        $statusStr = is_string($status) ? trim($status) : 'pending';
        try {
            $items = $this->service->listWorkgroupApplications($currentUser, (int) $workgroupId, $statusStr);
            Response::success(['data' => $items]);
        } catch (InvalidArgumentException $e) {
            Response::error('VALIDATION_ERROR', $e->getMessage(), 422);
        } catch (Throwable $e) {
            $this->handleException($e, 'APPLICATIONS_LIST_FAILED');
        }
    }

    public function applicationDetail(string $applicationId, array $currentUser): void
    {
        try {
            $app = $this->service->getApplicationDetail($currentUser, (int) $applicationId);
            Response::success(['data' => $app]);
        } catch (Throwable $e) {
            $this->handleException($e, 'APPLICATION_DETAIL_FAILED');
        }
    }

    public function cancel(string $applicationId, array $currentUser): void
    {
        try {
            $app = $this->service->cancelApplication($currentUser, (int) $applicationId);
            Response::success(['success' => true, 'data' => $app]);
        } catch (Throwable $e) {
            $this->handleException($e, 'APPLICATION_CANCEL_FAILED');
        }
    }

    public function approve(string $applicationId, array $currentUser): void
    {
        try {
            $result = $this->service->approveApplication($currentUser, (int) $applicationId);
            Response::success(['success' => true, 'data' => $result]);
        } catch (Throwable $e) {
            $this->handleException($e, 'APPLICATION_APPROVE_FAILED');
        }
    }

    public function reject(string $applicationId, array $currentUser): void
    {
        $body = Request::jsonBody();
        if (isset($body['rejection_reason']) && !is_string($body['rejection_reason'])) {
            Response::error('VALIDATION_ERROR', 'فرمت دلیل رد نامعتبر است.', 422);
        }
        $reason = isset($body['rejection_reason']) ? (string) $body['rejection_reason'] : null;
        try {
            $app = $this->service->rejectApplication($currentUser, (int) $applicationId, $reason);
            Response::success(['success' => true, 'data' => $app]);
        } catch (InvalidArgumentException $e) {
            Response::error('VALIDATION_ERROR', $e->getMessage(), 422);
        } catch (Throwable $e) {
            $this->handleException($e, 'APPLICATION_REJECT_FAILED');
        }
    }

    // --- Targeted Workgroup Invitations (P1.3) ---

    public function createInvitation(string $workgroupId, array $currentUser): void
    {
        $body = Request::jsonBody();
        try {
            $inv = $this->invitationService->createInvitation($currentUser, (int) $workgroupId, $body);
            Response::success(['success' => true, 'data' => $inv], 201);
        } catch (InvalidArgumentException $e) {
            Response::error('VALIDATION_ERROR', $e->getMessage(), 422);
        } catch (Throwable $e) {
            $this->handleException($e, 'WORKGROUP_INVITATION_CREATE_FAILED');
        }
    }

    public function listWorkgroupInvitations(string $workgroupId, array $currentUser): void
    {
        $status = Request::query('status', 'pending');
        $statusStr = is_string($status) ? trim($status) : 'pending';
        try {
            $items = $this->invitationService->listWorkgroupInvitations($currentUser, (int) $workgroupId, $statusStr);
            Response::success(['data' => $items]);
        } catch (InvalidArgumentException $e) {
            Response::error('VALIDATION_ERROR', $e->getMessage(), 422);
        } catch (Throwable $e) {
            $this->handleException($e, 'WORKGROUP_INVITATIONS_LIST_FAILED');
        }
    }

    public function myWorkgroupInvitations(array $currentUser): void
    {
        $status = Request::query('status');
        $statusStr = is_string($status) && $status !== '' ? trim($status) : null;
        try {
            $items = $this->invitationService->getMyInvitations((int) $currentUser['id'], $statusStr);
            Response::success(['data' => $items]);
        } catch (InvalidArgumentException $e) {
            Response::error('VALIDATION_ERROR', $e->getMessage(), 422);
        } catch (Throwable $e) {
            $this->handleException($e, 'MY_WORKGROUP_INVITATIONS_FAILED');
        }
    }

    public function workgroupInvitationDetail(string $invitationId, array $currentUser): void
    {
        try {
            $inv = $this->invitationService->getInvitationDetail($currentUser, (int) $invitationId);
            Response::success(['data' => $inv]);
        } catch (Throwable $e) {
            $this->handleException($e, 'WORKGROUP_INVITATION_DETAIL_FAILED');
        }
    }

    public function acceptWorkgroupInvitation(string $invitationId, array $currentUser): void
    {
        try {
            $res = $this->invitationService->acceptInvitation($currentUser, (int) $invitationId);
            Response::success(['success' => true, 'data' => $res]);
        } catch (Throwable $e) {
            $this->handleException($e, 'WORKGROUP_INVITATION_ACCEPT_FAILED');
        }
    }

    public function declineWorkgroupInvitation(string $invitationId, array $currentUser): void
    {
        try {
            $inv = $this->invitationService->declineInvitation($currentUser, (int) $invitationId);
            Response::success(['success' => true, 'data' => $inv]);
        } catch (Throwable $e) {
            $this->handleException($e, 'WORKGROUP_INVITATION_DECLINE_FAILED');
        }
    }

    public function revokeWorkgroupInvitation(string $invitationId, array $currentUser): void
    {
        try {
            $inv = $this->invitationService->revokeInvitation($currentUser, (int) $invitationId);
            Response::success(['success' => true, 'data' => $inv]);
        } catch (Throwable $e) {
            $this->handleException($e, 'WORKGROUP_INVITATION_REVOKE_FAILED');
        }
    }

    // --- Member, Leadership & Workgroup Lifecycle Management (P1.4) ---

    public function detail(string $workgroupId): void
    {
        $currentUser = $this->authMiddleware?->authenticateOptional();
        try {
            $wg = $this->managementService->getWorkgroupDetail((int) $workgroupId, $currentUser);
            Response::success(['data' => $wg]);
        } catch (Throwable $e) {
            $this->handleException($e, 'WORKGROUP_DETAIL_FAILED');
        }
    }

    public function update(string $workgroupId, array $currentUser): void
    {
        $body = Request::jsonBody();
        try {
            $wg = $this->managementService->updateWorkgroup($currentUser, (int) $workgroupId, $body);
            Response::success(['success' => true, 'data' => $wg]);
        } catch (InvalidArgumentException $e) {
            Response::error('VALIDATION_ERROR', $e->getMessage(), 422);
        } catch (Throwable $e) {
            $this->handleException($e, 'WORKGROUP_UPDATE_FAILED');
        }
    }

    public function archive(string $workgroupId, array $currentUser): void
    {
        try {
            $wg = $this->managementService->archiveWorkgroup($currentUser, (int) $workgroupId);
            Response::success(['success' => true, 'data' => $wg]);
        } catch (Throwable $e) {
            $this->handleException($e, 'WORKGROUP_ARCHIVE_FAILED');
        }
    }

    public function reactivate(string $workgroupId, array $currentUser): void
    {
        try {
            $wg = $this->managementService->reactivateWorkgroup($currentUser, (int) $workgroupId);
            Response::success(['success' => true, 'data' => $wg]);
        } catch (Throwable $e) {
            $this->handleException($e, 'WORKGROUP_REACTIVATE_FAILED');
        }
    }

    public function listMembers(string $workgroupId, array $currentUser): void
    {
        $query = [
            'status' => Request::query('status', 'active'),
            'page' => Request::query('page', 1),
            'limit' => Request::query('limit', 20),
        ];
        try {
            $res = $this->managementService->listMembers($currentUser, (int) $workgroupId, $query);
            Response::success(['data' => $res['items'], 'meta' => ['page' => $res['page'], 'limit' => $res['limit']]]);
        } catch (InvalidArgumentException $e) {
            Response::error('VALIDATION_ERROR', $e->getMessage(), 422);
        } catch (Throwable $e) {
            $this->handleException($e, 'WORKGROUP_MEMBERS_LIST_FAILED');
        }
    }

    public function memberDetail(string $workgroupId, string $userId, array $currentUser): void
    {
        try {
            $member = $this->managementService->getMemberDetail($currentUser, (int) $workgroupId, (int) $userId);
            Response::success(['data' => $member]);
        } catch (Throwable $e) {
            $this->handleException($e, 'WORKGROUP_MEMBER_DETAIL_FAILED');
        }
    }

    public function changeMemberRole(string $workgroupId, string $userId, array $currentUser): void
    {
        $body = Request::jsonBody();
        $role = trim((string) ($body['role'] ?? ''));
        try {
            $member = $this->managementService->changeMemberRole($currentUser, (int) $workgroupId, (int) $userId, $role);
            Response::success(['success' => true, 'data' => $member]);
        } catch (InvalidArgumentException $e) {
            Response::error('VALIDATION_ERROR', $e->getMessage(), 422);
        } catch (Throwable $e) {
            $this->handleException($e, 'WORKGROUP_MEMBER_ROLE_FAILED');
        }
    }

    public function suspendMember(string $workgroupId, string $userId, array $currentUser): void
    {
        $body = Request::jsonBody();
        $reason = isset($body['reason']) && is_string($body['reason']) ? $body['reason'] : null;
        try {
            $member = $this->managementService->suspendMember($currentUser, (int) $workgroupId, (int) $userId, $reason);
            Response::success(['success' => true, 'data' => $member]);
        } catch (InvalidArgumentException $e) {
            Response::error('VALIDATION_ERROR', $e->getMessage(), 422);
        } catch (Throwable $e) {
            $this->handleException($e, 'WORKGROUP_MEMBER_SUSPEND_FAILED');
        }
    }

    public function restoreMember(string $workgroupId, string $userId, array $currentUser): void
    {
        try {
            $member = $this->managementService->restoreMember($currentUser, (int) $workgroupId, (int) $userId);
            Response::success(['success' => true, 'data' => $member]);
        } catch (Throwable $e) {
            $this->handleException($e, 'WORKGROUP_MEMBER_RESTORE_FAILED');
        }
    }

    public function removeMember(string $workgroupId, string $userId, array $currentUser): void
    {
        $body = Request::jsonBody();
        $reason = isset($body['reason']) && is_string($body['reason']) ? $body['reason'] : null;
        try {
            $res = $this->managementService->removeMember($currentUser, (int) $workgroupId, (int) $userId, $reason);
            Response::success(['success' => true, 'data' => $res]);
        } catch (Throwable $e) {
            $this->handleException($e, 'WORKGROUP_MEMBER_REMOVE_FAILED');
        }
    }

    public function leave(string $workgroupId, array $currentUser): void
    {
        try {
            $res = $this->managementService->leaveWorkgroup($currentUser, (int) $workgroupId);
            Response::success(['success' => true, 'data' => $res]);
        } catch (Throwable $e) {
            $this->handleException($e, 'WORKGROUP_LEAVE_FAILED');
        }
    }

    public function transferLeadership(string $workgroupId, array $currentUser): void
    {
        $body = Request::jsonBody();
        $targetUserId = (int) ($body['target_user_id'] ?? 0);
        try {
            $wg = $this->managementService->transferLeadership($currentUser, (int) $workgroupId, $targetUserId);
            Response::success(['success' => true, 'data' => $wg]);
        } catch (InvalidArgumentException $e) {
            Response::error('VALIDATION_ERROR', $e->getMessage(), 422);
        } catch (Throwable $e) {
            $this->handleException($e, 'WORKGROUP_LEADERSHIP_TRANSFER_FAILED');
        }
    }

    public function stats(string $workgroupId, array $currentUser): void
    {
        try {
            $stats = $this->managementService->getWorkgroupStats($currentUser, (int) $workgroupId);
            Response::success(['data' => $stats]);
        } catch (Throwable $e) {
            $this->handleException($e, 'WORKGROUP_STATS_FAILED');
        }
    }

    public function listActivity(string $workgroupId, array $currentUser): void
    {
        $query = [
            'event_type' => Request::query('event_type', ''),
            'page' => Request::query('page', 1),
            'limit' => Request::query('limit', 20),
        ];
        try {
            $res = $this->managementService->listActivity($currentUser, (int) $workgroupId, $query);
            Response::success([
                'data' => $res['items'],
                'meta' => [
                    'page' => $res['page'],
                    'limit' => $res['limit'],
                    'total' => $res['total'],
                ],
            ]);
        } catch (InvalidArgumentException $e) {
            Response::error('VALIDATION_ERROR', $e->getMessage(), 422);
        } catch (Throwable $e) {
            $this->handleException($e, 'WORKGROUP_ACTIVITY_LIST_FAILED');
        }
    }

    private function handleException(Throwable $e, string $defaultCode): void
    {
        $code = (int) $e->getCode();
        if (in_array($code, [401, 403, 404, 409, 410, 422], true)) {
            $errCode = match ($code) {
                401 => 'UNAUTHORIZED',
                403 => 'FORBIDDEN',
                404 => 'NOT_FOUND',
                409 => 'CONFLICT',
                410 => 'EXPIRED',
                422 => 'VALIDATION_ERROR',
            };
            Response::error($errCode, $e->getMessage(), $code);
        }
        Response::error($defaultCode, 'خطای داخلی در پردازش درخواست کارگروه.', 500);
    }
}
