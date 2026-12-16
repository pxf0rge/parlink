<?php

declare(strict_types=1);

namespace Parlink\Api\Sharaf;

use PDO;
use Throwable;
use Parlink\Core\Response;
use Parlink\Utils\Request;
use Parlink\Services\SharafProfileService;
use Parlink\Middleware\SharafAuthMiddleware;

final class SharafProfileController
{
    private readonly SharafProfileService $profileService;

    public function __construct(
        private readonly PDO $db,
        private readonly array $config,
        private readonly ?SharafAuthMiddleware $authMiddleware = null
    ) {
        $this->profileService = new SharafProfileService($this->db);
    }

    public function show(string $id): void
    {
        $targetUserId = (int) $id;
        $currentUser = $this->authMiddleware?->authenticateOptional();
        $requestedViewer = Request::query('viewer');
        $requestedViewer = is_string($requestedViewer) ? trim($requestedViewer) : null;

        try {
            // شناسه دریافتی معمولاً شناسه نمایه شرف است؛ اما اپ موبایل در حالت ورود
            // از طریق حساب اصلی پارلینک ممکن است شناسه کاربر (users.id) را بفرستد.
            $userModel = new \Parlink\Models\SharafUser($this->db);
            $targetUser = $userModel->findById($targetUserId);

            if ($targetUser === null && $currentUser !== null
                && (int) ($currentUser['user_id'] ?? 0) === $targetUserId) {
                $targetUser = $userModel->findByMainUserId($targetUserId);
            }

            if ($targetUser === null) {
                Response::error('PROFILE_NOT_FOUND', 'پروفایل شرف برای این کاربر ساخته نشده است.', 404);
                return;
            }

            $profile = $this->profileService->getProfile((int) $targetUser['id'], $currentUser, $requestedViewer);
            Response::success(['data' => $profile]);
        } catch (Throwable $e) {
            Response::error('PROFILE_NOT_FOUND', $e->getMessage(), 404);
        }
    }

    public function updatePrivacy(array $currentUser): void
    {
        $body = Request::jsonBody();

        try {
            $result = $this->profileService->updatePrivacy((int) $currentUser['id'], $body);
            Response::success($result);
        } catch (Throwable $e) {
            Response::error('PRIVACY_UPDATE_FAILED', $e->getMessage(), 422);
        }
    }

    public function createWork(array $currentUser): void
    {
        $body = Request::jsonBody();

        try {
            $result = $this->profileService->addPortfolioWork((int) $currentUser['id'], $body);
            Response::success($result);
        } catch (Throwable $e) {
            Response::error('WORK_CREATE_FAILED', $e->getMessage(), 422);
        }
    }

    public function createPost(array $currentUser): void
    {
        $body = Request::jsonBody();

        try {
            $result = $this->profileService->addPost((int) $currentUser['id'], $body);
            Response::success($result);
        } catch (Throwable $e) {
            Response::error('POST_CREATE_FAILED', $e->getMessage(), 422);
        }
    }

    private function isGlobalRoleAdmin(array $currentUser): bool
    {
        $roleId = (string) ($currentUser['role_id'] ?? '');
        return in_array($roleId, ['admin', 'network_secretary', 'coordinator'], true);
    }

    public function listUsers(array $currentUser): void
    {
        if (!$this->isGlobalRoleAdmin($currentUser)) {
            Response::error('FORBIDDEN', 'تنها مدیران ارشد شبکه مجاز به مشاهده فهرست سراسری اعضا هستند.', 403);
            return;
        }

        $query = Request::query('q');
        $query = is_string($query) ? trim($query) : null;

        try {
            $userModel = new \Parlink\Models\SharafUser($this->db);
            $users = $userModel->searchUsers($query);
            Response::success(['data' => $users]);
        } catch (Throwable $e) {
            Response::error('USER_LIST_FAILED', 'خطا در دریافت فهرست کاربران.', 500);
        }
    }

    public function promoteRole(array $currentUser): void
    {
        if (!$this->isGlobalRoleAdmin($currentUser)) {
            Response::error('FORBIDDEN', 'تنها مدیران ارشد شبکه مجاز به تغییر نقش‌های سراسری اعضا هستند.', 403);
            return;
        }

        $body = Request::jsonBody();
        $targetUserId = (int) ($body['user_id'] ?? 0);
        $newRoleId = trim((string) ($body['role_id'] ?? ''));

        $allowedRoles = [
            'academia', 'university_prof',
            'innovation', 'young_innovator',
            'expert', 'specialist',
            'ngo', 'civic_lead',
            'student', 'school',
            'media', 'press_rep',
            'workgroup_lead',
        ];

        if ($targetUserId <= 0 || !in_array($newRoleId, $allowedRoles, true)) {
            Response::error('INVALID_ROLE', 'شناسه کاربر یا نقش درخواستی نامعتبر است.', 422);
            return;
        }

        try {
            $userModel = new \Parlink\Models\SharafUser($this->db);
            $targetUser = $userModel->findById($targetUserId);
            if (!$targetUser) {
                Response::error('USER_NOT_FOUND', 'کاربر مورد نظر یافت نشد.', 404);
                return;
            }

            $success = $userModel->updateRole($targetUserId, $newRoleId);
            if (!$success) {
                Response::error('UPDATE_FAILED', 'خطا در به‌روزرسانی نقش کاربر.', 500);
                return;
            }

            $updatedUser = $userModel->findById($targetUserId);
            Response::success([
                'success' => true,
                'message' => 'نقش کاربر با موفقیت تغییر یافت.',
                'data' => $updatedUser,
            ]);
        } catch (Throwable $e) {
            Response::error('PROMOTE_ROLE_FAILED', 'خطا در تغییر نقش کاربر.', 500);
        }
    }
}
