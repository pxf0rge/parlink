<?php

declare(strict_types=1);

namespace Parlink\Middleware;

use Parlink\Core\Response;
use Parlink\Services\AdminAuditService;
use Parlink\Services\TokenService;
use Parlink\Utils\Request;
use RuntimeException;

final class AdminMiddleware
{
    public function __construct(
        private readonly TokenService $tokens,
        private readonly ?AdminAuditService $audit = null,
    ) {
    }

    public function handle(callable $next): void
    {
        $user = $this->tokens->userFromAccessToken(Request::bearerToken());
        if ($user === null) {
            Response::error('UNAUTHORIZED', 'Authentication required.', 401);
        }
        $role = (string) ($user['role'] ?? '');
        if ($role !== 'admin') {
            Response::error('FORBIDDEN', 'دسترسی فقط برای مدیر سامانه است.', 403);
        }
        if (isset($user['is_active']) && (int) $user['is_active'] !== 1) {
            Response::error('FORBIDDEN', 'حساب مدیر غیرفعال است.', 403);
        }

        if (Request::isMutation() && $this->audit !== null) {
            try {
                $this->audit->enforceMutationRateLimit((int) ($user['id'] ?? 0));
            } catch (RuntimeException $e) {
                if ($e->getMessage() === 'ADMIN_RATE_LIMITED') {
                    Response::error('ADMIN_RATE_LIMITED', 'تعداد درخواست‌های تغییردهنده بیش از حد مجاز است. کمی صبر کنید.', 429);
                }
                throw $e;
            }
        }

        $next($user);
    }
}
