<?php

declare(strict_types=1);

/**
 * کانال مطالب: feed | activity | report
 * اجرا: php tools/migrate_rep_posts_channel.php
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

if (!columnExists($db, 'rep_posts', 'channel')) {
    $db->exec(
        "ALTER TABLE rep_posts
         ADD COLUMN channel VARCHAR(20) NOT NULL DEFAULT 'feed' AFTER scope"
    );
    echo "Added rep_posts.channel\n";
} else {
    echo "rep_posts.channel already exists\n";
}

if (!indexExists($db, 'rep_posts', 'idx_rep_posts_channel')) {
    $db->exec('ALTER TABLE rep_posts ADD KEY idx_rep_posts_channel (rep_user_id, channel, id)');
    echo "Added idx_rep_posts_channel\n";
}

$dir = dirname(__DIR__) . '/uploads/rep-posts';
if (!is_dir($dir)) {
    mkdir($dir, 0775, true);
}
echo "Done.\n";
