<?php

declare(strict_types=1);

/**
 * ایجاد / ارتقای کاربر ادمین برای پنل مدیریت بازی قوانین.
 * استفاده:
 *   php tools/ensure_admin_user.php
 *   php tools/ensure_admin_user.php 09120000000
 */

$app = require dirname(__DIR__) . '/bootstrap.php';
$config = $app['config'];

$phoneArg = $argv[1] ?? '09121111111';
$phone = preg_replace('/\D+/', '', $phoneArg) ?? '';
if (str_starts_with($phone, '98') && strlen($phone) === 12) {
    $phone = '0' . substr($phone, 2);
}
if (!preg_match('/^09\d{9}$/', $phone)) {
    fwrite(STDERR, "شماره موبایل نامعتبر: {$phoneArg}\n");
    exit(1);
}

/** @var PDO $db */
$db = (static function () use ($config): PDO {
    $dsn = sprintf(
        'mysql:host=%s;port=%d;dbname=%s;charset=utf8mb4',
        $config['database']['host'],
        (int) $config['database']['port'],
        $config['database']['name'],
    );
    return new PDO($dsn, (string) $config['database']['username'], (string) $config['database']['password'], [
        PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
        PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
    ]);
})();

$stmt = $db->prepare('SELECT id, role, profile_completed FROM users WHERE phone_number = :p LIMIT 1');
$stmt->execute(['p' => $phone]);
$row = $stmt->fetch();

if ($row) {
    $db->prepare(
        'UPDATE users SET role = :role, profile_completed = 1, is_active = 1,
         first_name = COALESCE(NULLIF(first_name, \'\'), :fn),
         last_name = COALESCE(NULLIF(last_name, \'\'), :ln)
         WHERE id = :id'
    )->execute([
        'role' => 'admin',
        'fn' => 'مدیر',
        'ln' => 'سامانه',
        'id' => (int) $row['id'],
    ]);
    $id = (int) $row['id'];
    echo "کاربر موجود ارتقا یافت به admin — id={$id} phone={$phone}\n";
} else {
    $db->prepare(
        'INSERT INTO users (first_name, last_name, phone_number, role, profile_completed, is_active)
         VALUES (:fn, :ln, :p, :role, 1, 1)'
    )->execute([
        'fn' => 'مدیر',
        'ln' => 'سامانه',
        'p' => $phone,
        'role' => 'admin',
    ]);
    $id = (int) $db->lastInsertId();
    echo "کاربر admin ساخته شد — id={$id} phone={$phone}\n";
}

echo "ورود پنل: OTP با همین شماره (در لوکال کد در پاسخ API می‌آید).\n";
