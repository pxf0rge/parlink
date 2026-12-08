<?php

declare(strict_types=1);

/**
 * خالی‌کردن دیتابیس با حفظ اسکیما و فقط اکانت ادمین.
 * - همه جداول داده truncate می‌شوند
 * - حفظ می‌شود: provinces/cities/villages، laws (+ جداول مرتبط قوانین)، users ادمین
 * - همه کاربران غیر ادمین حذف می‌شوند
 * - در پایان ensure_admin_password اجرا می‌شود
 *
 * Usage:
 *   php tools/reset_db_keep_admin.php
 *   php tools/reset_db_keep_admin.php --also-geo   # حتی استان/شهر را هم خالی کند
 */

$alsoGeo = in_array('--also-geo', $argv ?? [], true);

$app = require dirname(__DIR__) . '/bootstrap.php';
/** @var PDO $pdo */
$pdo = \Parlink\Core\Database::connection($app['config']);
$pdo->exec('SET NAMES utf8mb4');

function tableExists(PDO $pdo, string $table): bool
{
    $stmt = $pdo->prepare(
        'SELECT COUNT(*) FROM information_schema.tables
         WHERE table_schema = DATABASE() AND table_name = ?'
    );
    $stmt->execute([$table]);
    return (int) $stmt->fetchColumn() > 0;
}

function truncateIfExists(PDO $pdo, string $table): void
{
    if (!tableExists($pdo, $table)) {
        echo "skip (missing): {$table}\n";
        return;
    }
    $pdo->exec("TRUNCATE TABLE `{$table}`");
    echo "truncated: {$table}\n";
}

// جداول مرجع که نباید خالی شوند
$keepTables = [
    // قوانین — محتوایی، نه mock
    'laws',
    'law_sync_runs',
    'law_history_cache',
    // بازی قوانین — محتوای آموزشی
    'law_game_categories',
    'law_game_levels',
    'law_game_questions',
    'law_game_question_options',
    'law_game_daily_laws',
    'law_game_answer_keys',
    'law_game_badges',
];
if (!$alsoGeo) {
    $keepTables = array_merge($keepTables, ['provinces', 'cities', 'villages']);
}

// همه جداول موجود در دیتابیس فعلی
$allTables = $pdo->query('SHOW TABLES')->fetchAll(PDO::FETCH_COLUMN);
$allTables = array_map('strval', $allTables);

// users را truncate نمی‌کنیم — فقط غیر‌ادمین را حذف می‌کنیم
$skipTruncate = array_merge($keepTables, ['users']);

echo "Database: " . (string) $pdo->query('SELECT DATABASE()')->fetchColumn() . "\n";
echo "Tables found: " . count($allTables) . "\n";

$pdo->exec('SET FOREIGN_KEY_CHECKS = 0');

foreach ($allTables as $table) {
    if (in_array($table, $skipTruncate, true)) {
        echo "keep: {$table}\n";
        continue;
    }
    try {
        truncateIfExists($pdo, $table);
    } catch (Throwable $e) {
        echo "error truncating {$table}: {$e->getMessage()}\n";
    }
}

if (tableExists($pdo, 'users')) {
    // نگه داشتن فقط نقش admin
    $deleted = $pdo->exec(
        "DELETE FROM users
         WHERE role <> 'admin'
            OR role IS NULL"
    );
    echo "deleted non-admin users: {$deleted}\n";

    // پاک‌سازی soft-deletedها و هر ردیف اضافه
    $pdo->exec('DELETE FROM users WHERE deleted_at IS NOT NULL AND role <> \'admin\'');

    $admins = (int) $pdo->query(
        "SELECT COUNT(*) FROM users WHERE role = 'admin' AND deleted_at IS NULL"
    )->fetchColumn();
    echo "admin users remaining: {$admins}\n";
}

$pdo->exec('SET FOREIGN_KEY_CHECKS = 1');

// اطمینان از وجود ادمین با رمز پیش‌فرض پنل
passthru(
    PHP_BINARY . ' ' . escapeshellarg(__DIR__ . '/ensure_admin_password.php'),
    $code
);
if ($code !== 0) {
    fwrite(STDERR, "ensure_admin_password failed with code {$code}\n");
    exit($code);
}

echo "\n--- remaining counts ---\n";
foreach (['users', 'provinces', 'cities', 'laws', 'representatives', 'suggestions', 'media_organizations', 'contact_requests', 'otp_verifications', 'refresh_tokens'] as $t) {
    if (!tableExists($pdo, $t)) {
        continue;
    }
    $n = (int) $pdo->query("SELECT COUNT(*) FROM `{$t}`")->fetchColumn();
    echo "count {$t} = {$n}\n";
}

if (tableExists($pdo, 'users')) {
    $rows = $pdo->query(
        "SELECT id, username, role, phone_number, first_name, last_name
         FROM users WHERE deleted_at IS NULL ORDER BY id"
    )->fetchAll(PDO::FETCH_ASSOC);
    echo "users: " . json_encode($rows, JSON_UNESCAPED_UNICODE) . "\n";
}

echo "DONE — schema kept; laws preserved; only admin account remains.\n";
echo "Admin login: username=admin  password=Admin@12345\n";
