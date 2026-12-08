<?php

declare(strict_types=1);

/**
 * مهاجرت: ستون supervisor_user_id برای پیوند مسئول دفتر به نماینده.
 * ایدم‌پوتنت است.
 * اجرا: php tools/migrate_office_chief_supervisor.php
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

if (!columnExists($db, 'users', 'supervisor_user_id')) {
    $db->exec('ALTER TABLE users ADD COLUMN supervisor_user_id INT UNSIGNED NULL DEFAULT NULL AFTER role');
    echo "Added users.supervisor_user_id\n";
} else {
    echo "users.supervisor_user_id already exists\n";
}

if (!indexExists($db, 'users', 'idx_users_supervisor')) {
    $db->exec('ALTER TABLE users ADD KEY idx_users_supervisor (supervisor_user_id)');
    echo "Added idx_users_supervisor\n";
} else {
    echo "idx_users_supervisor already exists\n";
}

echo "Done.\n";
