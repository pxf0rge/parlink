<?php

declare(strict_types=1);

/**
 * مهاجرت ایمن و تکرارپذیر P0 برای پارلینک شرف:
 * 1. ایجاد جدول sharaf_user_quests با کلید یکتا (user_id, quest_id) برای جلوگیری از دریافت تکراری امتیاز
 * 2. اطمینان از وجود ستون‌های تکمیلی جدول sharaf_issues مطابق اسکیما مرجع
 *
 * این اسکریپت هیچ داده‌ای را حذف یا بازنشانی نمی‌کند و اجرای مجدد آن بی‌خطر است.
 */

require_once __DIR__ . '/../core/Database.php';

use Parlink\Core\Database;

$config = require __DIR__ . '/../config/config.php';
if (is_file(__DIR__ . '/../config/config.local.php')) {
    $config = array_replace_recursive($config, require __DIR__ . '/../config/config.local.php');
}

$pdo = Database::connection($config);
echo "Running Sharaf P0 Stabilization Migration...\n";

// 1. Create sharaf_user_quests if missing
$pdo->exec(
    'CREATE TABLE IF NOT EXISTS `sharaf_user_quests` (
        `id` BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
        `user_id` BIGINT UNSIGNED NOT NULL,
        `quest_id` VARCHAR(64) NOT NULL,
        `points_awarded` INT UNSIGNED NOT NULL DEFAULT 0,
        `claimed_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
        UNIQUE KEY `uk_sharaf_user_quest` (`user_id`, `quest_id`),
        INDEX `idx_suq_user` (`user_id`),
        CONSTRAINT `fk_sharaf_suq_user` FOREIGN KEY (`user_id`) REFERENCES `sharaf_users` (`id`) ON DELETE CASCADE
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;'
);
echo "  + Verified table sharaf_user_quests (UNIQUE uk_sharaf_user_quest).\n";

// 2. Ensure sharaf_issues columns match canonical schema
function sharafP0ColumnExists(PDO $pdo, string $table, string $column): bool
{
    $stmt = $pdo->prepare(
        'SELECT 1 FROM INFORMATION_SCHEMA.COLUMNS
         WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = :t AND COLUMN_NAME = :c LIMIT 1'
    );
    $stmt->execute(['t' => $table, 'c' => $column]);
    return (bool) $stmt->fetchColumn();
}

$issueColumns = [
    'summary_fa' => 'ALTER TABLE sharaf_issues ADD COLUMN summary_fa TEXT NULL AFTER subtitle_fa',
    'expected_output_fa' => 'ALTER TABLE sharaf_issues ADD COLUMN expected_output_fa VARCHAR(255) NULL AFTER description_fa',
    'owner_name_fa' => 'ALTER TABLE sharaf_issues ADD COLUMN owner_name_fa VARCHAR(150) NULL AFTER expected_output_fa',
    'visibility_note_fa' => 'ALTER TABLE sharaf_issues ADD COLUMN visibility_note_fa VARCHAR(255) NULL AFTER owner_name_fa',
    'timeframe_fa' => 'ALTER TABLE sharaf_issues ADD COLUMN timeframe_fa VARCHAR(120) NULL AFTER visibility_note_fa',
    'skills_json' => 'ALTER TABLE sharaf_issues ADD COLUMN skills_json JSON NULL AFTER timeframe_fa',
    'role_reasons_json' => 'ALTER TABLE sharaf_issues ADD COLUMN role_reasons_json JSON NULL AFTER skills_json',
    'sort_order' => 'ALTER TABLE sharaf_issues ADD COLUMN sort_order INT NOT NULL DEFAULT 100 AFTER is_active',
    'updated_at' => 'ALTER TABLE sharaf_issues ADD COLUMN updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP AFTER created_at',
];

foreach ($issueColumns as $col => $sql) {
    if (!sharafP0ColumnExists($pdo, 'sharaf_issues', $col)) {
        $pdo->exec($sql);
        echo "  + Added column sharaf_issues.{$col}\n";
    }
}

$userCount = (int) $pdo->query('SELECT COUNT(*) FROM sharaf_users')->fetchColumn();
$questClaimsCount = (int) $pdo->query('SELECT COUNT(*) FROM sharaf_user_quests')->fetchColumn();
echo "Sharaf P0 Migration completed safely. sharaf_users={$userCount}, sharaf_user_quests={$questClaimsCount}\n";
