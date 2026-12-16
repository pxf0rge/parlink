<?php

declare(strict_types=1);

/**
 * مهاجرت ایمن و تکرارپذیر P1.3 برای سیستم دعوت‌نامه هدفمند کارگروه:
 * ایجاد جدول sharaf_workgroup_invitations با قید یکتایی دعوت‌نامه‌های pending.
 * این اسکریپت هیچ داده‌ای را حذف یا به صورت خودکار مهاجرت نمی‌کند.
 */

require_once __DIR__ . '/../core/Database.php';

use Parlink\Core\Database;

$config = require __DIR__ . '/../config/config.php';
if (is_file(__DIR__ . '/../config/config.local.php')) {
    $config = array_replace_recursive($config, require __DIR__ . '/../config/config.local.php');
}

$pdo = Database::connection($config);
echo "Running Sharaf P1.3 Workgroup Invitations Migration...\n";

$pdo->exec(
    'CREATE TABLE IF NOT EXISTS `sharaf_workgroup_invitations` (
        `id` BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
        `workgroup_id` BIGINT UNSIGNED NOT NULL,
        `inviter_user_id` BIGINT UNSIGNED NOT NULL,
        `target_user_id` BIGINT UNSIGNED NOT NULL,
        `target_role` ENUM("member", "reviewer", "observer") NOT NULL DEFAULT "member",
        `pending_target_user_id` BIGINT UNSIGNED GENERATED ALWAYS AS (CASE WHEN `status` = "pending" THEN `target_user_id` ELSE NULL END) VIRTUAL,
        `message` TEXT NULL,
        `status` ENUM("pending", "accepted", "declined", "expired", "revoked") NOT NULL DEFAULT "pending",
        `expires_at` DATETIME NOT NULL,
        `responded_at` DATETIME NULL,
        `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
        `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
        UNIQUE KEY `uk_sharaf_wg_pending_inv` (`workgroup_id`, `pending_target_user_id`),
        INDEX `idx_wgi_wg_status` (`workgroup_id`, `status`, `created_at`),
        INDEX `idx_wgi_target` (`target_user_id`, `status`, `expires_at`),
        INDEX `idx_wgi_inviter` (`inviter_user_id`),
        CONSTRAINT `fk_sharaf_wgi_wg` FOREIGN KEY (`workgroup_id`) REFERENCES `sharaf_workgroups` (`id`) ON DELETE CASCADE,
        CONSTRAINT `fk_sharaf_wgi_inviter` FOREIGN KEY (`inviter_user_id`) REFERENCES `sharaf_users` (`id`) ON DELETE CASCADE,
        CONSTRAINT `fk_sharaf_wgi_target` FOREIGN KEY (`target_user_id`) REFERENCES `sharaf_users` (`id`) ON DELETE CASCADE
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;'
);
echo "  + Verified table sharaf_workgroup_invitations\n";

$cnt = (int) $pdo->query('SELECT COUNT(*) FROM sharaf_workgroup_invitations')->fetchColumn();
echo "Sharaf P1.3 Migration completed safely. workgroup_invitations={$cnt}\n";
