<?php

declare(strict_types=1);

/**
 * مهاجرت ایمن و تکرارپذیر P1.2 برای مدیریت درخواست‌های عضویت کارگروه:
 * 1. به‌روزرسانی قید یکتایی sharaf_workgroup_members به active_user_id (حفظ سوابق left/removed و جلوگیری از عضویت فعال تکراری)
 * 2. ایجاد جدول sharaf_workgroup_applications با قید یکتایی درخواست‌های pending
 *
 * این اسکریپت هیچ داده‌ای را حذف یا به صورت خودکار مهاجرت نمی‌کند.
 */

require_once __DIR__ . '/../core/Database.php';

use Parlink\Core\Database;

$config = require __DIR__ . '/../config/config.php';
if (is_file(__DIR__ . '/../config/config.local.php')) {
    $config = array_replace_recursive($config, require __DIR__ . '/../config/config.local.php');
}

$pdo = Database::connection($config);
echo "Running Sharaf P1.2 Workgroup Applications Migration...\n";

function sharafP12ColumnExists(PDO $pdo, string $table, string $column): bool
{
    $stmt = $pdo->prepare(
        'SELECT 1 FROM INFORMATION_SCHEMA.COLUMNS
         WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = :t AND COLUMN_NAME = :c LIMIT 1'
    );
    $stmt->execute(['t' => $table, 'c' => $column]);
    return (bool) $stmt->fetchColumn();
}

function sharafP12IndexExists(PDO $pdo, string $table, string $indexName): bool
{
    $stmt = $pdo->prepare(
        'SELECT 1 FROM INFORMATION_SCHEMA.STATISTICS
         WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = :t AND INDEX_NAME = :i LIMIT 1'
    );
    $stmt->execute(['t' => $table, 'i' => $indexName]);
    return (bool) $stmt->fetchColumn();
}

// 1. Ensure sharaf_workgroup_members preserves historical rows while enforcing unique active membership
if (!sharafP12IndexExists($pdo, 'sharaf_workgroup_members', 'idx_wg_mem_wg')) {
    $pdo->exec('ALTER TABLE sharaf_workgroup_members ADD INDEX idx_wg_mem_wg (workgroup_id)');
    echo "  + Added index sharaf_workgroup_members.idx_wg_mem_wg\n";
}
if (!sharafP12ColumnExists($pdo, 'sharaf_workgroup_members', 'active_user_id')) {
    $pdo->exec(
        'ALTER TABLE sharaf_workgroup_members
         ADD COLUMN active_user_id BIGINT UNSIGNED
         GENERATED ALWAYS AS (CASE WHEN status = "active" THEN user_id ELSE NULL END) VIRTUAL AFTER user_id'
    );
    echo "  + Added virtual column sharaf_workgroup_members.active_user_id\n";
}
if (!sharafP12IndexExists($pdo, 'sharaf_workgroup_members', 'uk_sharaf_wg_active_member')) {
    $pdo->exec('ALTER TABLE sharaf_workgroup_members ADD UNIQUE KEY uk_sharaf_wg_active_member (workgroup_id, active_user_id)');
    echo "  + Added unique key sharaf_workgroup_members.uk_sharaf_wg_active_member\n";
}
if (sharafP12IndexExists($pdo, 'sharaf_workgroup_members', 'uk_sharaf_wg_member')) {
    $pdo->exec('ALTER TABLE sharaf_workgroup_members DROP INDEX uk_sharaf_wg_member');
    echo "  + Dropped legacy unique key sharaf_workgroup_members.uk_sharaf_wg_member (historical rows preserved)\n";
}

// 2. Create sharaf_workgroup_applications
$pdo->exec(
    'CREATE TABLE IF NOT EXISTS `sharaf_workgroup_applications` (
        `id` BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
        `workgroup_id` BIGINT UNSIGNED NOT NULL,
        `user_id` BIGINT UNSIGNED NOT NULL,
        `message` TEXT NULL,
        `status` ENUM("pending", "approved", "rejected", "cancelled") NOT NULL DEFAULT "pending",
        `pending_user_id` BIGINT UNSIGNED GENERATED ALWAYS AS (CASE WHEN `status` = "pending" THEN `user_id` ELSE NULL END) VIRTUAL,
        `reviewed_by` BIGINT UNSIGNED NULL,
        `reviewed_at` DATETIME NULL,
        `rejection_reason` VARCHAR(500) NULL,
        `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
        `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
        UNIQUE KEY `uk_sharaf_wg_pending_app` (`workgroup_id`, `pending_user_id`),
        INDEX `idx_wga_wg_status` (`workgroup_id`, `status`, `created_at`),
        INDEX `idx_wga_user` (`user_id`, `status`),
        CONSTRAINT `fk_sharaf_wga_wg` FOREIGN KEY (`workgroup_id`) REFERENCES `sharaf_workgroups` (`id`) ON DELETE CASCADE,
        CONSTRAINT `fk_sharaf_wga_user` FOREIGN KEY (`user_id`) REFERENCES `sharaf_users` (`id`) ON DELETE CASCADE,
        CONSTRAINT `fk_sharaf_wga_reviewer` FOREIGN KEY (`reviewed_by`) REFERENCES `sharaf_users` (`id`) ON DELETE SET NULL
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;'
);
echo "  + Verified table sharaf_workgroup_applications\n";

$appCount = (int) $pdo->query('SELECT COUNT(*) FROM sharaf_workgroup_applications')->fetchColumn();
$memCount = (int) $pdo->query('SELECT COUNT(*) FROM sharaf_workgroup_members')->fetchColumn();
echo "Sharaf P1.2 Migration completed safely. applications={$appCount}, members={$memCount}\n";
