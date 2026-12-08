<?php

declare(strict_types=1);

$app = require __DIR__ . '/../bootstrap.php';

use Parlink\Core\Database;
use Parlink\Models\RefreshToken;
use Parlink\Models\User;
use Parlink\Services\TokenService;

$config = $app['config'];
$db = Database::connection($config);
$users = new User($db);
$user = $users->findById(1);
if ($user === null) {
    echo json_encode(['error' => 'no user']);
    exit;
}

$tokens = new TokenService($config, $users, new RefreshToken($db));
$issued = $tokens->issueTokens($user);

$ch = curl_init('http://127.0.0.1/parlink_backend/api/auth/me');
curl_setopt_array($ch, [
    CURLOPT_RETURNTRANSFER => true,
    CURLOPT_HTTPHEADER => [
        'Authorization: Bearer ' . $issued['accessToken'],
        'Accept: application/json',
    ],
]);
$response = curl_exec($ch);
curl_close($ch);

header('Content-Type: application/json; charset=utf-8');
echo json_encode([
    'issued' => true,
    'me' => json_decode($response ?: 'null', true),
], JSON_UNESCAPED_UNICODE);
