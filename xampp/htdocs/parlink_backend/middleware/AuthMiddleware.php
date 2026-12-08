<?php

declare(strict_types=1);

namespace Parlink\Middleware;

use Parlink\Core\Response;
use Parlink\Services\TokenService;
use Parlink\Utils\Request;

final class AuthMiddleware
{
    public function __construct(private readonly TokenService $tokens)
    {
    }

    public function handle(callable $next): void
    {
        $user = $this->tokens->userFromAccessToken(Request::bearerToken());
        if ($user === null) {
            Response::error('UNAUTHORIZED', 'Authentication required.', 401);
        }
        $next($user);
    }

    /**
     * مانند handle اما برای مسیرهای عمومی: اگر توکن معتبر باشد کاربر را می‌دهد
     * وگرنه null (بدون خطا) — برای مثال «حمایت من» در فهرست پیشنهادها.
     */
    public function optional(callable $next): void
    {
        $token = Request::bearerToken();
        $user = $token === null ? null : $this->tokens->userFromAccessToken($token);
        $next($user);
    }
}
