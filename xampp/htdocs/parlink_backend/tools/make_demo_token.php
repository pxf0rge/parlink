<?php

declare(strict_types=1);

/**
 * ساخت توکن دسترسی دمو برای تست دستی API (بدون نیاز به OTP).
 * اجرا:  php tools/make_demo_token.php [phone_number]   (پیش‌فرض 09150000001)
 */

$phone = $argv[1] ?? '09150000001';

$config = require __DIR__ . '/../config/config.php';
$localConfigPath = __DIR__ . '/../config/config.local.php';
if (is_file($localConfigPath)) {
    $config = array_replace_recursive($config, require $localConfigPath);
}
require_once __DIR__ . '/../core/Database.php';
require_once __DIR__ . '/../utils/Jwt.php';

use Parlink\Core\Database;
use Parlink\Utils\Jwt;

$db = Database::connection($config);
$stmt = $db->prepare('SELECT id FROM users WHERE phone_number = :phone LIMIT 1');
$stmt->execute(['phone' => $phone]);
$userId = $stmt->fetchColumn();
if ($userId === false) {
    fwrite(STDERR, 'کاربری با این شماره پیدا نشد: ' . $phone . PHP_EOL);
    exit(1);
}

$ttl = (int) $config['jwt']['access_ttl_seconds'];
echo Jwt::encode([
    'sub' => (int) $userId,
    'type' => 'access',
    'iat' => time(),
    'exp' => time() + $ttl,
], (string) $config['jwt']['secret']) . PHP_EOL;
