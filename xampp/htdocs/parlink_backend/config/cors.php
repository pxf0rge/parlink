<?php

declare(strict_types=1);

if (!function_exists('applyCors')) {
    function applyCors(array $config): void
    {
        $origin = $_SERVER['HTTP_ORIGIN'] ?? '*';
        $allowedOrigins = $config['cors']['allowed_origins'];

        if (in_array('*', $allowedOrigins, true)) {
            header('Access-Control-Allow-Origin: *');
        } elseif (in_array($origin, $allowedOrigins, true)) {
            header('Access-Control-Allow-Origin: ' . $origin);
            header('Vary: Origin');
        }

        header('Access-Control-Allow-Methods: ' . implode(', ', $config['cors']['allowed_methods']));
        header('Access-Control-Allow-Headers: ' . implode(', ', $config['cors']['allowed_headers']));
        header('Access-Control-Max-Age: ' . (string) $config['cors']['max_age']);

        if (($_SERVER['REQUEST_METHOD'] ?? 'GET') === 'OPTIONS') {
            http_response_code(204);
            exit;
        }
    }
}
