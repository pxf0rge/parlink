<?php

declare(strict_types=1);

/**
 * جداول ملاقات‌ها (شهروند ↔ دفتر نماینده).
 * اجرا: php tools/migrate_meetings.php
 */

$app = require dirname(__DIR__) . '/bootstrap.php';
/** @var PDO $db */
$db = \Parlink\Core\Database::connection($app['config']);

$sqlFile = dirname(__DIR__) . '/database/meetings_schema.sql';
$sql = @file_get_contents($sqlFile);
if ($sql === false) {
    fwrite(STDERR, "Cannot read schema file: {$sqlFile}\n");
    exit(1);
}

$db->exec($sql);
echo "Meetings migration completed successfully.\n";
