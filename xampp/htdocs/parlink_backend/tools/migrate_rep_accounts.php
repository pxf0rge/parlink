<?php

declare(strict_types=1);

/**
 * مهاجرت حساب ورود نمایندگان: ستون‌های username و password_hash.
 * ایدم‌پوتنت است.
 * اجرا: php tools/migrate_rep_accounts.php
 */

$app = require dirname(__DIR__) . '/bootstrap.php';
/** @var PDO $db */
$db = \Parlink\Core\Database::connection($app['config']);

function columnExists(PDO $db, string $table, string $column): bool
{
    $stmt = $db->prepare(
        'SELECT COUNT(*) FROM information_schema.COLUMNS
         WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = :t AND COLUMN_NAME = :c'
    );
    $stmt->execute(['t' => $table, 'c' => $column]);
    return (int) $stmt->fetchColumn() > 0;
}

function indexExists(PDO $db, string $table, string $index): bool
{
    $stmt = $db->prepare(
        'SELECT COUNT(*) FROM information_schema.STATISTICS
         WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = :t AND INDEX_NAME = :i'
    );
    $stmt->execute(['t' => $table, 'i' => $index]);
    return (int) $stmt->fetchColumn() > 0;
}

try {
    if (!columnExists($db, 'users', 'username')) {
        $db->exec('ALTER TABLE users ADD COLUMN username VARCHAR(64) NULL DEFAULT NULL AFTER phone_number');
        echo "OK: added users.username\n";
    } else {
        echo "SKIP: users.username exists\n";
    }

    if (!columnExists($db, 'users', 'password_hash')) {
        $after = columnExists($db, 'users', 'username') ? 'AFTER username' : 'AFTER phone_number';
        $db->exec("ALTER TABLE users ADD COLUMN password_hash VARCHAR(255) NULL DEFAULT NULL {$after}");
        echo "OK: added users.password_hash\n";
    } else {
        echo "SKIP: users.password_hash exists\n";
    }

    if (!indexExists($db, 'users', 'uq_users_username')) {
        $db->exec('ALTER TABLE users ADD UNIQUE KEY uq_users_username (username)');
        echo "OK: added uq_users_username\n";
    } else {
        echo "SKIP: uq_users_username exists\n";
    }

    echo "DONE: rep accounts migration\n";
} catch (Throwable $e) {
    fwrite(STDERR, 'FAIL: ' . $e->getMessage() . "\n");
    exit(1);
}
