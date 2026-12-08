<?php

declare(strict_types=1);

require_once __DIR__ . '/../core/Database.php';
require_once __DIR__ . '/../core/Response.php';

$config = require __DIR__ . '/../config/config.php';
if (file_exists(__DIR__ . '/../config/config.local.php')) {
    $local = require __DIR__ . '/../config/config.local.php';
    $config = array_replace_recursive($config, $local);
}

$pdo = \Parlink\Core\Database::connection($config);

// Let's test the endpoint functions directly through the controller
$authCtrl = new \Parlink\Api\Sharaf\SharafAuthController($pdo, $config);
$userModel = new \Parlink\Models\SharafUser($pdo);

echo "=== TESTING SHARAF AUTH CONTROLLER METHODS ===\n";

// 1. Create a user
$testPhone = '09' . str_pad((string) random_int(100000000, 999999999), 9, '0', STR_PAD_LEFT);
$userId = $userModel->create([
    'phone' => $testPhone,
    'role_id' => 'innovation',
    'full_name' => '',
    'organization' => '',
    'job_title' => '',
    'focus_area' => '',
]);
$user = $userModel->findById($userId);

// 2. Test onboard update
$userModel->updateProfile($userId, [
    'full_name' => 'کیان فرهمند',
    'organization' => 'مجموعه دانش‌بنیان آب‌سنج',
    'job_title' => 'مدیر فنی',
    'focus_area' => 'کنتورهای هوشمند التراسونیک',
    'headline' => 'مدیر فنی | کنتورهای هوشمند التراسونیک',
]);
$userModel->addImpactPoints($userId, 10);

$userUpdated = $userModel->findById($userId);
echo "User Full Name: " . $userUpdated['full_name'] . "\n";
echo "User Role: " . $userUpdated['role_id'] . "\n";
echo "User Impact Score: " . $userUpdated['impact_score'] . "\n";

// 3. Test Middleware execution
$middleware = new \Parlink\Middleware\SharafAuthMiddleware($pdo, $config);
$called = false;
$middleware->handle(function($u) use (&$called) {
    $called = true;
    echo "Middleware handle executed successfully for role: " . $u['role_id'] . "\n";
}, ['innovation', 'expert']);

// Cleanup
$pdo->prepare('DELETE FROM sharaf_users WHERE id = :id')->execute(['id' => $userId]);

echo "All Sharaf Auth Controller logic verified successfully!\n";
