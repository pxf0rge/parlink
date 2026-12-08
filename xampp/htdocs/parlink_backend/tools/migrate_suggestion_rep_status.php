<?php

declare(strict_types=1);

/**
 * ستون وضعیت رسیدگی نماینده روی پیشنهادهای منتشرشده.
 *
 * Usage: php tools/migrate_suggestion_rep_status.php
 */

$app = require dirname(__DIR__) . '/bootstrap.php';
/** @var PDO $db */
$db = \Parlink\Core\Database::connection($app['config']);

$exists = false;
try {
    $db->query('SELECT rep_status FROM suggestions LIMIT 1');
    $exists = true;
} catch (Throwable) {
    $exists = false;
}

if ($exists) {
    echo "rep_status already exists on suggestions\n";
    exit(0);
}

$db->exec(
    "ALTER TABLE suggestions
     ADD COLUMN rep_status VARCHAR(32) NULL DEFAULT NULL
     AFTER status"
);
echo "Added suggestions.rep_status\n";
