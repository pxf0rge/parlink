<?php

declare(strict_types=1);

/**
 * مهاجرت ایمن و تکرارپذیر P1.1 برای پایه مدیریت کارگروه‌ها:
 * 1. افزودن ستون lead_user_id (nullable + FK) و updated_at به sharaf_workgroups بدون حذف lead_name
 * 2. ایجاد جدول sharaf_workgroup_members با قید یکتایی (workgroup_id, user_id)
 * 3. ایجاد جدول sharaf_workgroup_activity_log برای ثبت تاریخچه رویدادهای کارگروه
 *
 * این اسکریپت هیچ داده‌ای را حذف یا به صورت خودکار به کارگروه منتسب نمی‌کند.
 */

require_once __DIR__ . '/../core/Database.php';

use Parlink\Core\Database;

$config = require __DIR__ . '/../config/config.php';
if (is_file(__DIR__ . '/../config/config.local.php')) {
    $config = array_replace_recursive($config, require __DIR__ . '/../config/config.local.php');
}

$pdo = Database::connection($config);
echo "Running Sharaf P1.1 Workgroup Foundation Migration...\n";

function sharafP11ColumnExists(PDO $pdo, string $table, string $column): bool
{
    $stmt = $pdo->prepare(
        'SELECT 1 FROM INFORMATION_SCHEMA.COLUMNS
         WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = :t AND COLUMN_NAME = :c LIMIT 1'
    );
    $stmt->execute(['t' => $table, 'c' => $column]);
    return (bool) $stmt->fetchColumn();
}

function sharafP11IndexExists(PDO $pdo, string $table, string $indexName): bool
{
    $stmt = $pdo->prepare(
        'SELECT 1 FROM INFORMATION_SCHEMA.STATISTICS
         WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = :t AND INDEX_NAME = :i LIMIT 1'
    );
    $stmt->execute(['t' => $table, 'i' => $indexName]);
    return (bool) $stmt->fetchColumn();
}

function sharafP11ConstraintExists(PDO $pdo, string $table, string $constraintName): bool
{
    $stmt = $pdo->prepare(
        'SELECT 1 FROM INFORMATION_SCHEMA.TABLE_CONSTRAINTS
         WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = :t AND CONSTRAINT_NAME = :c LIMIT 1'
    );
    $stmt->execute(['t' => $table, 'c' => $constraintName]);
    return (bool) $stmt->fetchColumn();
}

// 1. Extend sharaf_workgroups safely
if (!sharafP11ColumnExists($pdo, 'sharaf_workgroups', 'lead_user_id')) {
    $pdo->exec('ALTER TABLE sharaf_workgroups ADD COLUMN lead_user_id BIGINT UNSIGNED NULL AFTER lead_name');
    echo "  + Added column sharaf_workgroups.lead_user_id\n";
}
if (!sharafP11ColumnExists($pdo, 'sharaf_workgroups', 'updated_at')) {
    $pdo->exec('ALTER TABLE sharaf_workgroups ADD COLUMN updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP AFTER created_at');
    echo "  + Added column sharaf_workgroups.updated_at\n";
}
if (!sharafP11IndexExists($pdo, 'sharaf_workgroups', 'idx_sharaf_wg_lead')) {
    $pdo->exec('ALTER TABLE sharaf_workgroups ADD INDEX idx_sharaf_wg_lead (lead_user_id)');
    echo "  + Added index sharaf_workgroups.idx_sharaf_wg_lead\n";
}
if (!sharafP11ConstraintExists($pdo, 'sharaf_workgroups', 'fk_sharaf_wg_lead')) {
    $pdo->exec(
        'ALTER TABLE sharaf_workgroups
         ADD CONSTRAINT fk_sharaf_wg_lead
         FOREIGN KEY (lead_user_id) REFERENCES sharaf_users (id) ON DELETE SET NULL'
    );
    echo "  + Added foreign key sharaf_workgroups.fk_sharaf_wg_lead\n";
}

// 2. Create sharaf_workgroup_members
$pdo->exec(
    'CREATE TABLE IF NOT EXISTS `sharaf_workgroup_members` (
        `id` BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
        `workgroup_id` BIGINT UNSIGNED NOT NULL,
        `user_id` BIGINT UNSIGNED NOT NULL,
        `role` ENUM("lead", "reviewer", "member", "observer") NOT NULL DEFAULT "member",
        `status` ENUM("active", "suspended", "removed", "left") NOT NULL DEFAULT "active",
        `joined_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
        `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
        `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
        UNIQUE KEY `uk_sharaf_wg_member` (`workgroup_id`, `user_id`),
        INDEX `idx_wg_mem_user` (`user_id`),
        INDEX `idx_wg_mem_status` (`workgroup_id`, `status`),
        CONSTRAINT `fk_sharaf_wgm_wg` FOREIGN KEY (`workgroup_id`) REFERENCES `sharaf_workgroups` (`id`) ON DELETE CASCADE,
        CONSTRAINT `fk_sharaf_wgm_user` FOREIGN KEY (`user_id`) REFERENCES `sharaf_users` (`id`) ON DELETE CASCADE
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;'
);
echo "  + Verified table sharaf_workgroup_members\n";

// 3. Create sharaf_workgroup_activity_log
$pdo->exec(
    'CREATE TABLE IF NOT EXISTS `sharaf_workgroup_activity_log` (
        `id` BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
        `workgroup_id` BIGINT UNSIGNED NOT NULL,
        `actor_user_id` BIGINT UNSIGNED NULL,
        `event_type` VARCHAR(64) NOT NULL,
        `target_user_id` BIGINT UNSIGNED NULL,
        `metadata_json` JSON NULL,
        `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
        INDEX `idx_wg_act_wg_time` (`workgroup_id`, `created_at`),
        INDEX `idx_wg_act_actor` (`actor_user_id`),
        INDEX `idx_wg_act_target` (`target_user_id`),
        CONSTRAINT `fk_sharaf_wgal_wg` FOREIGN KEY (`workgroup_id`) REFERENCES `sharaf_workgroups` (`id`) ON DELETE CASCADE,
        CONSTRAINT `fk_sharaf_wgal_actor` FOREIGN KEY (`actor_user_id`) REFERENCES `sharaf_users` (`id`) ON DELETE SET NULL,
        CONSTRAINT `fk_sharaf_wgal_target` FOREIGN KEY (`target_user_id`) REFERENCES `sharaf_users` (`id`) ON DELETE SET NULL
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;'
);
echo "  + Verified table sharaf_workgroup_activity_log\n";

$wgCount = (int) $pdo->query('SELECT COUNT(*) FROM sharaf_workgroups')->fetchColumn();
$memCount = (int) $pdo->query('SELECT COUNT(*) FROM sharaf_workgroup_members')->fetchColumn();
$actCount = (int) $pdo->query('SELECT COUNT(*) FROM sharaf_workgroup_activity_log')->fetchColumn();
echo "Sharaf P1.1 Migration completed safely. workgroups={$wgCount}, members={$memCount}, activity_log={$actCount}\n";
