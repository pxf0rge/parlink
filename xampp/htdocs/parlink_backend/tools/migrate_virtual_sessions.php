<?php

declare(strict_types=1);

/**
 * جداول جلسات مجازی (یک‌به‌چند: نماینده ↔ مردم حوزه).
 * اجرا: php tools/migrate_virtual_sessions.php
 *
 * فایل database/virtual_sessions_schema.sql را مستقیم روی اتصال PDO
 * اجرا می‌کند (چند بیانیه در یک exec) — مثل سایر migrate_* های پروژه.
 */

$app = require dirname(__DIR__) . '/bootstrap.php';
/** @var PDO $db */
$db = \Parlink\Core\Database::connection($app['config']);

$sqlFile = dirname(__DIR__) . '/database/virtual_sessions_schema.sql';
$sql = @file_get_contents($sqlFile);
if ($sql === false) {
    fwrite(STDERR, "Cannot read schema file: {$sqlFile}\n");
    exit(1);
}

$db->exec($sql);

$expected = [
    'virtual_sessions',
    'virtual_session_participants',
    'virtual_session_messages',
    'virtual_session_questions',
    'virtual_session_question_likes',
    'virtual_session_reminders',
];
$check = $db->prepare(
    'SELECT TABLE_NAME FROM information_schema.TABLES
     WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = :t'
);
foreach ($expected as $table) {
    $check->execute(['t' => $table]);
    echo ($check->fetchColumn() !== false ? 'OK   ' : 'MISS ') . $table . "\n";
}

echo "Done.\n";
