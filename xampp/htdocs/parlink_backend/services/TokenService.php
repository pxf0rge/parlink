<?php

declare(strict_types=1);

namespace Parlink\Services;

use Parlink\Models\RefreshToken;
use Parlink\Models\User;
use Parlink\Utils\Hash;
use Parlink\Utils\Jwt;
use RuntimeException;

final class TokenService
{
    public function __construct(
        private readonly array $config,
        private readonly User $users,
        private readonly RefreshToken $refreshTokens
    ) {
    }

    public function issueTokens(array $user): array
    {
        $userId = (int) $user['id'];
        $accessTtl = (int) $this->config['jwt']['access_ttl_seconds'];
        $refreshTtl = (int) $this->config['jwt']['refresh_ttl_seconds'];
        $secret = (string) $this->config['jwt']['secret'];

        $accessToken = Jwt::encode([
            'sub' => $userId,
            'type' => 'access',
            'iat' => time(),
            'exp' => time() + $accessTtl,
        ], $secret);

        $refreshPlain = bin2hex(random_bytes(32));
        $this->refreshTokens->store($userId, Hash::token($refreshPlain), $refreshTtl);

        $freshUser = $this->users->findById($userId);
        if ($freshUser === null) {
            throw new RuntimeException('USER_NOT_FOUND');
        }

        return [
            'accessToken' => $accessToken,
            'refreshToken' => $refreshPlain,
            'expiresIn' => $accessTtl,
            'user' => $this->users->toPublic($freshUser),
        ];
    }

    public function refresh(string $refreshToken): array
    {
        $record = $this->refreshTokens->findValid(Hash::token($refreshToken));
        if ($record === null) {
            throw new RuntimeException('INVALID_REFRESH_TOKEN');
        }

        $this->refreshTokens->revoke(Hash::token($refreshToken));
        $user = $this->users->findById((int) $record['user_id']);
        if ($user === null) {
            throw new RuntimeException('USER_NOT_FOUND');
        }

        return $this->issueTokens($user);
    }

    public function revokeRefresh(string $refreshToken): void
    {
        if (trim($refreshToken) === '') {
            return;
        }
        $this->refreshTokens->revoke(Hash::token($refreshToken));
    }

    public function userFromAccessToken(?string $token): ?array
    {
        if ($token === null || trim($token) === '') {
            return null;
        }

        try {
            $payload = Jwt::decode($token, (string) $this->config['jwt']['secret']);
        } catch (RuntimeException) {
            return null;
        }

        if (($payload['type'] ?? '') !== 'access') {
            return null;
        }

        $user = $this->users->findById((int) ($payload['sub'] ?? 0));
        return $user ?: null;
    }
}
