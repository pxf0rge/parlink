<?php

declare(strict_types=1);

namespace Parlink\Services;

use RuntimeException;

/** Minimal Google ID token verification for Phase 1. */
final class GoogleIdTokenVerifier
{
    public function __construct(private readonly array $clientIds)
    {
    }

    public function verify(string $idToken): array
    {
        if ($this->clientIds === []) {
            throw new RuntimeException('GOOGLE_SIGN_IN_UNSUPPORTED');
        }

        $parts = explode('.', $idToken);
        if (count($parts) !== 3) {
            throw new RuntimeException('GOOGLE_TOKEN_INVALID');
        }

        $payloadJson = base64_decode(strtr($parts[1], '-_', '+/'), true);
        if ($payloadJson === false) {
            throw new RuntimeException('GOOGLE_TOKEN_INVALID');
        }

        $payload = json_decode($payloadJson, true);
        if (!is_array($payload)) {
            throw new RuntimeException('GOOGLE_TOKEN_INVALID');
        }

        $aud = (string) ($payload['aud'] ?? '');
        if (!in_array($aud, $this->clientIds, true)) {
            throw new RuntimeException('GOOGLE_TOKEN_AUDIENCE_MISMATCH');
        }

        if (($payload['exp'] ?? 0) < time()) {
            throw new RuntimeException('GOOGLE_TOKEN_EXPIRED');
        }

        $sub = (string) ($payload['sub'] ?? '');
        if ($sub === '') {
            throw new RuntimeException('GOOGLE_TOKEN_INVALID');
        }

        return [
            'sub' => $sub,
            'email' => $payload['email'] ?? null,
            'given_name' => $payload['given_name'] ?? '',
            'family_name' => $payload['family_name'] ?? '',
            'name' => $payload['name'] ?? '',
        ];
    }
}
