<?php

declare(strict_types=1);

/**
 * ستون media_url برای ویدیو/رسانه مطالب نماینده.
 * اجرا: php tools/migrate_rep_posts_media.php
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

if (!columnExists($db, 'rep_posts', 'media_url')) {
    $db->exec('ALTER TABLE rep_posts ADD COLUMN media_url VARCHAR(500) NULL DEFAULT NULL AFTER media_label');
    echo "Added rep_posts.media_url\n";
} else {
    echo "rep_posts.media_url already exists\n";
}

$dir = dirname(__DIR__) . '/uploads/rep-posts';
if (!is_dir($dir) && !mkdir($dir, 0775, true) && !is_dir($dir)) {
    fwrite(STDERR, "WARN: could not create uploads/rep-posts\n");
} else {
    echo "OK: uploads/rep-posts ready\n";
}

echo "Done.\n";
