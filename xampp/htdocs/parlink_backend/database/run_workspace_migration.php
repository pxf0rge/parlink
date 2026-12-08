<?php

declare(strict_types=1);

require_once __DIR__ . '/../core/Database.php';

use Parlink\Core\Database;

$config = require __DIR__ . '/../config/config.php';
if (file_exists(__DIR__ . '/../config/config.local.php')) {
    $local = require __DIR__ . '/../config/config.local.php';
    $config = array_replace_recursive($config, $local);
}

try {
    $pdo = Database::connection($config);

    // 1. Create sharaf_workspace_messages table
    $pdo->exec('CREATE TABLE IF NOT EXISTS `sharaf_workspace_messages` (
        `id` BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
        `issue_id` VARCHAR(64) NOT NULL,
        `user_id` BIGINT UNSIGNED NOT NULL,
        `author_name` VARCHAR(150) NOT NULL,
        `author_role` VARCHAR(100) NOT NULL,
        `message_text` TEXT NOT NULL,
        `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
        INDEX `idx_wm_issue` (`issue_id`),
        CONSTRAINT `fk_sharaf_wm_issue` FOREIGN KEY (`issue_id`) REFERENCES `sharaf_issues` (`id`) ON DELETE CASCADE
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;');

    // 2. Add extra real strategic issues if not exist
    $stmt = $pdo->prepare('INSERT INTO `sharaf_issues` (`id`, `title_fa`, `subtitle_fa`, `commission_name`, `description_fa`, `priority_level`, `icon`) VALUES
(\'access\', \'دسترسی عادلانه به فضاهای عمومی و توسعه شهری\', \'بهسازی معابر، رفع موانع توان‌یابان و ارتقای خدمات شهری\', \'کمیسیون عمران\', \'شناخت تجربه استفاده از فضای عمومی، رفع موانع ترددی معلولان و سالمندان و ارائه پیشنهادهای قابل‌ارزیابی برای توسعه زیرساخت‌های شهری.\', \'normal\', \'target\'),
(\'innovation\', \'موانع تجاری‌سازی و اجرای راهکارهای نوآورانه\', \'تسهیل ورود شرکت‌های دانش‌بنیان به زنجیره تأمین ملی\', \'کمیسیون صنایع و معادن\', \'بررسی موانع مقرراتی و اعطای مجوز به شرکت‌های دانش‌بنیان و نوآور، اصلاح نظام مالیاتی و گمرکی، و تسریع در قراردادهای دولتی.\', \'high\', \'bulb\')
ON DUPLICATE KEY UPDATE `title_fa` = VALUES(`title_fa`), `subtitle_fa` = VALUES(`subtitle_fa`), `commission_name` = VALUES(`commission_name`), `description_fa` = VALUES(`description_fa`);');
    $stmt->execute();

    // 3. Add workgroups for the new issues
    $pdo->exec('INSERT INTO `sharaf_workgroups` (`id`, `issue_id`, `name_fa`, `lead_name`, `target_role`, `status`) VALUES
(6, \'access\', \'کارگروه مناسب‌سازی معابر و فضاهای شهری\', \'دکتر سمیرا قاسمی\', \'ngo\', \'active\'),
(7, \'innovation\', \'کارگروه تسهیل مجوزها و توسعه دانش‌بنیان\', \'مهندس روزبه کمالی\', \'innovation\', \'active\')
ON DUPLICATE KEY UPDATE `name_fa` = VALUES(`name_fa`), `lead_name` = VALUES(`lead_name`);');

    echo "Backend DB migration completed successfully!\n";
} catch (Throwable $e) {
    echo "Migration failed: " . $e->getMessage() . "\n";
    exit(1);
}
