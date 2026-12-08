<?php
/**
 * اتاق‌های جدا برای شبکه نمایندگان (جدا از شبکه افراد شهروندان).
 * اجرا: php tools/migrate_rep_network_rooms.php
 */
declare(strict_types=1);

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

if (!columnExists($db, 'network_rooms', 'audience')) {
    $db->exec(
        "ALTER TABLE network_rooms
         ADD COLUMN audience ENUM('citizen','representative') NOT NULL DEFAULT 'citizen'
         AFTER province_id"
    );
    echo "Added network_rooms.audience\n";
} else {
    echo "network_rooms.audience already exists\n";
}

// FK روی province_id به ایندکس نیاز دارد؛ قبل از حذف UNIQUE یک ایندکس معمولی بگذار.
if (!indexExists($db, 'network_rooms', 'idx_network_rooms_province')) {
    $db->exec('ALTER TABLE network_rooms ADD KEY idx_network_rooms_province (province_id)');
    echo "Added idx_network_rooms_province\n";
}

if (indexExists($db, 'network_rooms', 'uq_network_rooms_province')) {
    $db->exec('ALTER TABLE network_rooms DROP INDEX uq_network_rooms_province');
    echo "Dropped uq_network_rooms_province\n";
}

if (!indexExists($db, 'network_rooms', 'uq_network_rooms_province_audience')) {
    $db->exec(
        'ALTER TABLE network_rooms
         ADD UNIQUE KEY uq_network_rooms_province_audience (province_id, audience)'
    );
    echo "Added uq_network_rooms_province_audience\n";
} else {
    echo "uq_network_rooms_province_audience already exists\n";
}

$db->exec("UPDATE network_rooms SET audience = 'citizen' WHERE audience IS NULL OR audience = ''");
echo "Done.\n";
