<?php

declare(strict_types=1);

$app = require dirname(__DIR__) . '/bootstrap.php';
/** @var PDO $db */
$db = \Parlink\Core\Database::connection($app['config']);

function columnExists(PDO $db, string $table, string $column): bool
{
    $stmt = $db->prepare(
        'SELECT 1 FROM information_schema.columns
         WHERE table_schema = DATABASE() AND table_name = :t AND column_name = :c LIMIT 1'
    );
    $stmt->execute(['t' => $table, 'c' => $column]);
    return (bool) $stmt->fetchColumn();
}

if (!columnExists($db, 'user_feed_preferences', 'interest_topics_json')) {
    $db->exec(
        'ALTER TABLE user_feed_preferences
         ADD COLUMN interest_topics_json JSON NULL AFTER show_hot_suggestions'
    );
    echo "OK: added interest_topics_json\n";
} else {
    echo "SKIP: interest_topics_json already exists\n";
}

$uploadDir = dirname(__DIR__) . '/uploads/contact-attachments';
if (!is_dir($uploadDir) && !mkdir($uploadDir, 0775, true) && !is_dir($uploadDir)) {
    fwrite(STDERR, "FAIL: cannot create uploads/contact-attachments\n");
    exit(1);
}
echo "OK: uploads/contact-attachments ready\n";
echo "DONE migrate_user_interests_attachments\n";
