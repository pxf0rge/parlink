<?php

declare(strict_types=1);

namespace Parlink\Api\Meetings;

use Parlink\Core\Response;
use Parlink\Services\MeetingService;
use Throwable;

final class MeetingController
{
    public function __construct(private readonly MeetingService $meetingService)
    {
    }

    public function create(array $user): void
    {
        $input = json_decode((string) file_get_contents('php://input'), true) ?: [];
        try {
            $meeting = $this->meetingService->createRequest($user, $input);
            Response::json(['status' => 'success', 'data' => $meeting], 201);
        } catch (Throwable $e) {
            Response::json(['status' => 'error', 'message' => $e->getMessage()], 400);
        }
    }

    public function mine(array $user): void
    {
        try {
            $list = $this->meetingService->listCitizenMeetings((int) $user['id']);
            Response::json(['status' => 'success', 'data' => $list]);
        } catch (Throwable $e) {
            Response::json(['status' => 'error', 'message' => $e->getMessage()], 500);
        }
    }

    public function checkPending(array $user): void
    {
        try {
            $repUserIdRaw = $_GET['rep_user_id'] ?? $_GET['repUserId'] ?? null;
            $repUserId = is_numeric($repUserIdRaw) && (int) $repUserIdRaw > 0 ? (int) $repUserIdRaw : null;
            $hasPending = $this->meetingService->hasPendingRequest((int) $user['id'], $repUserId);
            $pending = $hasPending ? $this->meetingService->getPendingMeeting((int) $user['id'], $repUserId) : null;
            Response::json([
                'status' => 'success',
                'data' => [
                    'has_pending' => $hasPending,
                    'pending_meeting' => $pending,
                ],
            ]);
        } catch (Throwable $e) {
            Response::json(['status' => 'error', 'message' => $e->getMessage()], 500);
        }
    }

    public function show(array $user, string $id): void
    {
        try {
            $meeting = $this->meetingService->getMeetingDetail((int) $id, (int) $user['id']);
            Response::json(['status' => 'success', 'data' => $meeting]);
        } catch (Throwable $e) {
            Response::json(['status' => 'error', 'message' => $e->getMessage()], 404);
        }
    }

    public function acceptOffer(array $user, string $id): void
    {
        try {
            $meeting = $this->meetingService->acceptOffer((int) $id, $user);
            Response::json(['status' => 'success', 'data' => $meeting]);
        } catch (Throwable $e) {
            Response::json(['status' => 'error', 'message' => $e->getMessage()], 400);
        }
    }

    public function reschedule(array $user, string $id): void
    {
        $input = json_decode((string) file_get_contents('php://input'), true) ?: [];
        try {
            $meeting = $this->meetingService->reschedule((int) $id, $user, $input);
            Response::json(['status' => 'success', 'data' => $meeting]);
        } catch (Throwable $e) {
            Response::json(['status' => 'error', 'message' => $e->getMessage()], 400);
        }
    }

    public function cancel(array $user, string $id): void
    {
        $input = json_decode((string) file_get_contents('php://input'), true) ?: [];
        try {
            $meeting = $this->meetingService->cancel((int) $id, $user, $input);
            Response::json(['status' => 'success', 'data' => $meeting]);
        } catch (Throwable $e) {
            Response::json(['status' => 'error', 'message' => $e->getMessage()], 400);
        }
    }

    // Rep-side actions
    public function repList(array $user): void
    {
        try {
            $list = $this->meetingService->listRepMeetings((int) $user['id']);
            Response::json(['status' => 'success', 'data' => $list]);
        } catch (Throwable $e) {
            Response::json(['status' => 'error', 'message' => $e->getMessage()], 500);
        }
    }

    public function repOffer(array $user, string $id): void
    {
        $input = json_decode((string) file_get_contents('php://input'), true) ?: [];
        try {
            $meeting = $this->meetingService->repOfferSlot((int) $id, $user, $input);
            Response::json(['status' => 'success', 'data' => $meeting]);
        } catch (Throwable $e) {
            Response::json(['status' => 'error', 'message' => $e->getMessage()], 400);
        }
    }

    public function repConfirm(array $user, string $id): void
    {
        $input = json_decode((string) file_get_contents('php://input'), true) ?: [];
        try {
            $meeting = $this->meetingService->repConfirm((int) $id, $user, $input);
            Response::json(['status' => 'success', 'data' => $meeting]);
        } catch (Throwable $e) {
            Response::json(['status' => 'error', 'message' => $e->getMessage()], 400);
        }
    }

    public function adminList(): void
    {
        try {
            $status = isset($_GET['status']) && is_string($_GET['status']) && $_GET['status'] !== '' ? $_GET['status'] : null;
            $limit = isset($_GET['limit']) ? max(1, min(200, (int) $_GET['limit'])) : 100;
            $list = $this->meetingService->listAllForAdmin($status, $limit);
            Response::json(['status' => 'success', 'data' => $list]);
        } catch (Throwable $e) {
            Response::json(['status' => 'error', 'message' => $e->getMessage()], 500);
        }
    }

    public function adminUpdate(array $user, string $id): void
    {
        $input = json_decode((string) file_get_contents('php://input'), true) ?: [];
        try {
            $meeting = $this->meetingService->adminUpdate((int) $id, $input, (int) $user['id']);
            Response::json(['status' => 'success', 'data' => $meeting]);
        } catch (Throwable $e) {
            Response::json(['status' => 'error', 'message' => $e->getMessage()], 400);
        }
    }

    public function adminShow(string $id): void
    {
        try {
            $meeting = $this->meetingService->findById((int) $id);
            if (!$meeting) {
                Response::json(['status' => 'error', 'message' => 'ملاقات یافت نشد'], 404);
                return;
            }
            Response::json(['status' => 'success', 'data' => ['meeting' => $meeting]]);
        } catch (Throwable $e) {
            Response::json(['status' => 'error', 'message' => $e->getMessage()], 500);
        }
    }
}
