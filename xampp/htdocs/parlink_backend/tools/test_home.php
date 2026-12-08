<?php

declare(strict_types=1);

use Parlink\Core\Database;
use Parlink\Models\CivicUpdate;
use Parlink\Models\HomeBanner;
use Parlink\Models\HomeQuickAccess;
use Parlink\Models\User;
use Parlink\Models\UserFeedPreferences;
use Parlink\Services\HomeService;

$app = require __DIR__ . '/../bootstrap.php';

$config = $app['config'];
$db = Database::connection($config);

$stmt = $db->query('SELECT id FROM users WHERE deleted_at IS NULL ORDER BY id ASC LIMIT 1');
$userId = (int) ($stmt->fetchColumn() ?: 0);

if ($userId <= 0) {
    header('Content-Type: application/json; charset=utf-8');
    echo json_encode(['success' => false, 'message' => 'No users in DB'], JSON_UNESCAPED_UNICODE);
    exit;
}

$home = new HomeService(
    new User($db),
    new HomeQuickAccess($db),
    new HomeBanner($db),
    new CivicUpdate($db),
    new UserFeedPreferences($db),
);

header('Content-Type: application/json; charset=utf-8');
echo json_encode([
    'success' => true,
    'userId' => $userId,
    'quickAccessCount' => count($home->getHome($userId)['quickAccess']),
    'updatesCount' => count($home->getHome($userId)['civicUpdates']),
    'profile' => $home->getHome($userId)['profile'],
], JSON_UNESCAPED_UNICODE);
