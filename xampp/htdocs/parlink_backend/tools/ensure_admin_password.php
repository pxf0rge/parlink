<?php

declare(strict_types=1);

/**
 * تنظیم یوزرنیم/رمز حساب ادمین برای ورود پنل.
 * اجرا: php tools/ensure_admin_password.php
 *
 * پیش‌فرض: username=admin  password=Admin@12345
 * قابل‌تغییر با آرگومان: php tools/ensure_admin_password.php myuser mypass
 */

$app = require dirname(__DIR__) . '/bootstrap.php';
/** @var PDO $db */
$db = \Parlink\Core\Database::connection($app['config']);

$username = $argv[1] ?? 'admin';
$password = $argv[2] ?? 'Admin@12345';
$username = strtolower(trim($username));

if ($username === '' || strlen($password) < 6) {
    fwrite(STDERR, "Usage: php tools/ensure_admin_password.php [username] [password>=6]\n");
    exit(1);
}

$users = new \Parlink\Models\User($db);
$existingByUser = $users->findByUsername($username);
$admin = $db->query(
    "SELECT * FROM users WHERE role = 'admin' AND deleted_at IS NULL ORDER BY id ASC LIMIT 1"
)->fetch(PDO::FETCH_ASSOC);

if (!$admin) {
    // ساخت ادمین جدید اگر هیچ ادمینی نیست
    $hash = password_hash($password, PASSWORD_DEFAULT);
    $stmt = $db->prepare(
        'INSERT INTO users (first_name, last_name, phone_number, username, password_hash, role, is_active, profile_completed)
         VALUES (:fn, :ln, :phone, :username, :password_hash, \'admin\', 1, 1)'
    );
    $stmt->execute([
        'fn' => 'مدیر',
        'ln' => 'سامانه',
        'phone' => '09121111111',
        'username' => $username,
        'password_hash' => $hash,
    ]);
    echo "CREATED admin id=" . $db->lastInsertId() . " username={$username}\n";
    exit(0);
}

if ($existingByUser && (int) $existingByUser['id'] !== (int) $admin['id']) {
    fwrite(STDERR, "FAIL: username '{$username}' already used by user #{$existingByUser['id']}\n");
    exit(1);
}

$hash = password_hash($password, PASSWORD_DEFAULT);
$users->setUsernamePassword((int) $admin['id'], $username, $hash);
echo "OK admin_id={$admin['id']} username={$username} password_set=1\n";
