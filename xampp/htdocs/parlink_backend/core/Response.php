<?php

declare(strict_types=1);

namespace Parlink\Core;

final class Response
{
    public static function json(array $data, int $status = 200): void
    {
        http_response_code($status);
        header('Content-Type: application/json; charset=utf-8');
        echo json_encode($data, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
        exit;
    }

    public static function success(array $data, int $status = 200): void
    {
        self::json(array_merge(['success' => true], $data), $status);
    }

    public static function error(string $code, string $message, int $status = 400, array $errors = []): void
    {
        self::json([
            'success' => false,
            'code' => $code,
            'message' => $message,
            'errors' => $errors,
        ], $status);
    }
}
