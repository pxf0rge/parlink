<?php

declare(strict_types=1);

/**
 * وضعیت لایو: live (در حال برگزاری) | ended (آرشیو)
 * اجرا: php tools/migrate_rep_posts_live_status.php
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

if (!columnExists($db, 'rep_posts', 'live_status')) {
    $db->exec(
        "ALTER TABLE rep_posts
         ADD COLUMN live_status VARCHAR(16) NULL DEFAULT NULL AFTER live_duration_min"
    );
    echo "Added rep_posts.live_status\n";
} else {
    echo "rep_posts.live_status already exists\n";
}

$db->exec(
    "UPDATE rep_posts
     SET live_status = 'ended'
     WHERE kind = 'live' AND (live_status IS NULL OR live_status = '')"
);
echo "Backfilled ended status for archived lives\n";
echo "Done.\n";
