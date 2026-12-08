<?php

declare(strict_types=1);

namespace Parlink\Utils;

use RuntimeException;

final class Jwt
{
    public static function encode(array $payload, string $secret): string
    {
        $header = self::base64UrlEncode(json_encode(['typ' => 'JWT', 'alg' => 'HS256'], JSON_THROW_ON_ERROR));
        $body = self::base64UrlEncode(json_encode($payload, JSON_THROW_ON_ERROR));
        $signature = self::base64UrlEncode(hash_hmac('sha256', $header . '.' . $body, $secret, true));
        return $header . '.' . $body . '.' . $signature;
    }

    public static function decode(string $token, string $secret): array
    {
        $parts = explode('.', $token);
        if (count($parts) !== 3) {
            throw new RuntimeException('INVALID_TOKEN');
        }
        [$header, $payload, $signature] = $parts;
        $expected = self::base64UrlEncode(hash_hmac('sha256', $header . '.' . $payload, $secret, true));
        if (!hash_equals($expected, $signature)) {
            throw new RuntimeException('INVALID_TOKEN');
        }
        $decoded = json_decode(self::base64UrlDecode($payload), true);
        if (!is_array($decoded)) {
            throw new RuntimeException('INVALID_TOKEN');
        }
        if (isset($decoded['exp']) && time() >= (int) $decoded['exp']) {
            throw new RuntimeException('TOKEN_EXPIRED');
        }
        return $decoded;
    }

    private static function base64UrlEncode(string $value): string
    {
        return rtrim(strtr(base64_encode($value), '+/', '-_'), '=');
    }

    private static function base64UrlDecode(string $value): string
    {
        $remainder = strlen($value) % 4;
        if ($remainder > 0) {
            $value .= str_repeat('=', 4 - $remainder);
        }
        $decoded = base64_decode(strtr($value, '-_', '+/'), true);
        if ($decoded === false) {
            throw new RuntimeException('INVALID_TOKEN');
        }
        return $decoded;
    }
}
