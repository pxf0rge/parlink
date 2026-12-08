<?php

declare(strict_types=1);

/**
 * مایگریشن پیگیری مصوبات شورا (گزارش‌ها، روند کار و پیشرفت)
 * اجرا: php tools/migrate_resolution_tracking.php
 */

$app = require dirname(__DIR__) . '/bootstrap.php';
/** @var PDO $db */
$db = \Parlink\Core\Database::connection($app['config']);

echo "Starting resolution tracking migration...\n";

// 1. Add columns to city_resolutions
$colsToAdd = [
    'progress_percent' => 'INT NOT NULL DEFAULT 0 AFTER status',
    'executive_body' => 'VARCHAR(255) NULL AFTER category',
    'budget' => 'VARCHAR(100) NULL AFTER executive_body',
];

$existingCols = [];
$colStmt = $db->query("SHOW COLUMNS FROM city_resolutions");
foreach ($colStmt->fetchAll(PDO::FETCH_ASSOC) as $col) {
    $existingCols[] = $col['Field'];
}

foreach ($colsToAdd as $col => $definition) {
    if (!in_array($col, $existingCols, true)) {
        try {
            $db->exec("ALTER TABLE city_resolutions ADD COLUMN {$col} {$definition}");
            echo "Added column {$col} to city_resolutions.\n";
        } catch (Throwable $e) {
            echo "Notice adding {$col}: " . $e->getMessage() . "\n";
        }
    } else {
        echo "Column {$col} already exists.\n";
    }
}

// 2. Create city_resolution_timeline table
$db->exec("
    CREATE TABLE IF NOT EXISTS city_resolution_timeline (
        id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
        resolution_id BIGINT UNSIGNED NOT NULL,
        step_title VARCHAR(255) NOT NULL,
        step_date VARCHAR(50) NULL,
        status VARCHAR(50) NOT NULL DEFAULT 'completed',
        description TEXT NULL,
        order_index INT NOT NULL DEFAULT 0,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        INDEX idx_res_timeline (resolution_id)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
");
echo "Table city_resolution_timeline is ready.\n";

// 3. Create city_resolution_reports table
$db->exec("
    CREATE TABLE IF NOT EXISTS city_resolution_reports (
        id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
        resolution_id BIGINT UNSIGNED NOT NULL,
        title VARCHAR(255) NOT NULL,
        reporter_name VARCHAR(150) NULL,
        progress_percent INT DEFAULT NULL,
        report_text TEXT NOT NULL,
        attachment_url VARCHAR(500) NULL,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        INDEX idx_res_reports (resolution_id)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
");
echo "Table city_resolution_reports is ready.\n";

echo "Migration completed successfully!\n";
