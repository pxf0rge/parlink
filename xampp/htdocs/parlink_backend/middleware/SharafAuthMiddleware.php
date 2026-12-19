<?php

declare(strict_types=1);

namespace Parlink\Middleware;

use PDO;
use RuntimeException;
use Parlink\Core\Response;
use Parlink\Utils\Request;
use Parlink\Utils\Jwt;
use Parlink\Models\SharafUser;
use Parlink\Models\User;

final class SharafAuthMiddleware
{
    public function __construct(
        private readonly PDO $db,
        private readonly array $config
    ) {
    }

    public function handle(callable $next, array $allowedRoles = []): void
    {
        $user = $this->authenticate();

        if (!empty($allowedRoles) && !in_array($user['role_id'], $allowedRoles, true)) {
            Response::error(
                'FORBIDDEN',
                'نقش کاربری شما اجازه دسترسی به این بخش را ندارد.',
                403
            );
        }

        $next($user);
    }

    public function authenticate(): array
    {
        $token = $this->getBearerToken();
        if (!$token) {
            Response::error(
                'UNAUTHORIZED',
                'توکن احراز هویت الزامی است.',
                401
            );
        }

        $secret = (string) ($this->config['jwt']['secret'] ?? '');
        if ($secret === '') {
            Response::error('SERVER_CONFIGURATION_ERROR', 'پیکربندی امنیتی سرور ناقص است.', 500);
        }

        try {
            $payload = Jwt::decode($token, $secret);
        } catch (RuntimeException $e) {
            $msg = $e->getMessage() === 'TOKEN_EXPIRED' ? 'نشست کاربری شما منقضی شده است. لطفاً مجدداً وارد شوید.' : 'توکن نامعتبر است.';
            Response::error(
                $e->getMessage() === 'TOKEN_EXPIRED' ? 'TOKEN_EXPIRED' : 'INVALID_TOKEN',
                $msg,
                401
            );
        }

        $userId = (int) ($payload['sub'] ?? 0);
        if ($userId <= 0) {
            Response::error('INVALID_TOKEN', 'اطلاعات کاربری توکن نامعتبر است.', 401);
        }

        $user = $this->resolveSharafUser($payload, $token);
        if (!$user) {
            Response::error('USER_NOT_FOUND', 'حساب کاربری مورد نظر یافت نشد.', 401);
        }
        if (array_key_exists('is_active', $user) && (int) $user['is_active'] === 0) {
            Response::error('ACCOUNT_DISABLED', 'حساب کاربری شما در شرف غیرفعال شده است.', 403);
        }

        return $user;
    }

    /**
     * توکن ورود شرف شناسه نمایه شرف (sharaf_users.id) را در sub دارد،
     * اما توکن اصلی پارلینک شناسه کاربر (users.id) را. هر دو با همان کلید امضا می‌شوند،
     * پس بر اساس نوع توکن مسیر درست انتخاب می‌شود.
     */
    private function resolveSharafUser(array $payload, ?string $rawToken = null): ?array
    {
        $userId = (int) ($payload['sub'] ?? 0);
        if ($userId <= 0) {
            return null;
        }

        $userModel = new SharafUser($this->db);
        $isMainAppToken = ($payload['type'] ?? '') === 'access';

        $sharafUser = $isMainAppToken
            ? $userModel->findByMainUserId($userId)
            : $userModel->findById($userId);

        if ($sharafUser !== null) {
            return $sharafUser;
        }

        // Verified Admin Panel fallback: only when main access token belongs to an active DB admin.
        if ($isMainAppToken && $rawToken !== null && $rawToken !== '') {
            $mainUser = (new User($this->db))->findById($userId);
            if (
                $mainUser !== null
                && (int) ($mainUser['is_active'] ?? 1) === 1
                && (string) ($mainUser['role'] ?? '') === 'admin'
            ) {
                $fullName = trim((string) (($mainUser['first_name'] ?? '') . ' ' . ($mainUser['last_name'] ?? '')));
                return [
                    'id' => 0,
                    'main_user_id' => (int) $mainUser['id'],
                    'role_id' => 'admin',
                    'is_admin_panel_actor' => true,
                    'full_name' => $fullName !== '' ? $fullName : 'مدیر سیستم',
                    'is_active' => 1,
                ];
            }
        }

        return null;
    }

    public function authenticateOptional(): ?array
    {
        $token = $this->getBearerToken();
        if (!$token) {
            return null;
        }

        $secret = (string) ($this->config['jwt']['secret'] ?? '');
        if ($secret === '') {
            return null;
        }

        try {
            $payload = Jwt::decode($token, $secret);
            return $this->resolveSharafUser($payload, $token);
        } catch (\Throwable) {
            return null;
        }
    }

    private function getBearerToken(): ?string
    {
        $token = Request::bearerToken();
        if ($token !== null && $token !== '') {
            return $token;
        }

        $headers = [];
        if (function_exists('getallheaders')) {
            $headers = getallheaders() ?: [];
        }

        $authHeader = $headers['Authorization'] 
            ?? $headers['authorization'] 
            ?? $_SERVER['HTTP_AUTHORIZATION'] 
            ?? $_SERVER['REDIRECT_HTTP_AUTHORIZATION'] 
            ?? null;

        if (!$authHeader || !preg_match('/Bearer\s+(\S+)/i', $authHeader, $matches)) {
            return null;
        }

        return $matches[1];
    }
}
