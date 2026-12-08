<?php

declare(strict_types=1);

namespace Parlink\Api\Admin;

use Parlink\Core\Response;
use Parlink\Models\User;
use Parlink\Services\AdminDashboardService;

final class AdminDashboardController
{
    public function __construct(
        private readonly AdminDashboardService $dashboard,
        private readonly User $users,
    ) {
    }

    public function me(array $user): void
    {
        $fresh = $this->users->findById((int) $user['id']);
        if ($fresh === null) {
            Response::error('USER_NOT_FOUND', 'کاربر یافت نشد.', 404);
        }
        Response::success([
            'user' => $this->users->toPublic($fresh),
        ]);
    }

    public function summary(array $user): void
    {
        Response::success($this->dashboard->summary());
    }
}
