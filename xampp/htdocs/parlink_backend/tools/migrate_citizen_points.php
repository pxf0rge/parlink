<?php

declare(strict_types=1);

/**
 * کیف پول امتیاز شهروندان + کاتالوگ جوایز.
 * اجرا: php tools/migrate_citizen_points.php
 */

$app = require dirname(__DIR__) . '/bootstrap.php';
/** @var PDO $db */
$db = \Parlink\Core\Database::connection($app['config']);

function tableExists(PDO $db, string $table): bool
{
    $stmt = $db->prepare(
        'SELECT COUNT(*) FROM information_schema.TABLES
         WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = :t'
    );
    $stmt->execute(['t' => $table]);
    return (int) $stmt->fetchColumn() > 0;
}

try {
    if (!tableExists($db, 'user_points')) {
        $db->exec(
            'CREATE TABLE user_points (
                user_id BIGINT UNSIGNED NOT NULL PRIMARY KEY,
                balance INT NOT NULL DEFAULT 0,
                lifetime_earned INT NOT NULL DEFAULT 0,
                lifetime_spent INT NOT NULL DEFAULT 0,
                updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
                CONSTRAINT fk_user_points_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
             ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci'
        );
        echo "OK: user_points\n";
    } else {
        echo "SKIP: user_points\n";
    }

    if (!tableExists($db, 'point_ledger')) {
        $db->exec(
            'CREATE TABLE point_ledger (
                id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
                user_id BIGINT UNSIGNED NOT NULL,
                delta INT NOT NULL,
                balance_after INT NOT NULL,
                reason VARCHAR(64) NOT NULL,
                ref_type VARCHAR(64) NULL,
                ref_id VARCHAR(64) NULL,
                meta_json JSON NULL,
                created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
                UNIQUE KEY uq_point_ledger_idem (user_id, reason, ref_type, ref_id),
                KEY idx_point_ledger_user (user_id, id),
                CONSTRAINT fk_point_ledger_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
             ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci'
        );
        echo "OK: point_ledger\n";
    } else {
        echo "SKIP: point_ledger\n";
    }

    if (!tableExists($db, 'reward_offers')) {
        $db->exec(
            'CREATE TABLE reward_offers (
                id VARCHAR(64) NOT NULL PRIMARY KEY,
                title VARCHAR(200) NOT NULL,
                subtitle VARCHAR(500) NOT NULL,
                partner_label VARCHAR(100) NOT NULL,
                partner_key VARCHAR(32) NOT NULL,
                points_cost INT UNSIGNED NOT NULL,
                badge VARCHAR(64) NOT NULL DEFAULT "",
                expires_in_days INT UNSIGNED NULL,
                available TINYINT(1) NOT NULL DEFAULT 1,
                featured TINYINT(1) NOT NULL DEFAULT 0,
                sort_order INT NOT NULL DEFAULT 0,
                created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
             ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci'
        );
        echo "OK: reward_offers\n";
    } else {
        echo "SKIP: reward_offers\n";
    }

    if (!tableExists($db, 'reward_redemptions')) {
        $db->exec(
            'CREATE TABLE reward_redemptions (
                id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
                user_id BIGINT UNSIGNED NOT NULL,
                offer_id VARCHAR(64) NOT NULL,
                points_spent INT UNSIGNED NOT NULL,
                redemption_code VARCHAR(64) NOT NULL,
                status VARCHAR(32) NOT NULL DEFAULT "issued",
                created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
                KEY idx_reward_redemptions_user (user_id, id),
                CONSTRAINT fk_reward_redemptions_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
                CONSTRAINT fk_reward_redemptions_offer FOREIGN KEY (offer_id) REFERENCES reward_offers(id)
             ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci'
        );
        echo "OK: reward_redemptions\n";
    } else {
        echo "SKIP: reward_redemptions\n";
    }

    $offers = [
        ['filimo_1m', 'کد تخفیف یک‌ماهه فیلیمو', 'اشتراک یک‌ماهه نیم‌بها برای تماشای فیلم و سریال', 'فیلیمو', 'filimo', 420, 'پرطرفدار', 14, 1, 1, 10],
        ['mci_2gb', '۲ گیگ اینترنت رایگان همراه اول', 'بسته اینترنت هدیه قابل فعال‌سازی روی خط خودتان', 'همراه اول', 'hamrahAval', 280, 'جدید', 7, 1, 1, 20],
        ['irancell_1gb', '۱ گیگ اینترنت ایرانسل', 'بسته اینترنت یک‌روزه برای خطوط ایرانسل', 'ایرانسل', 'irancell', 160, 'سریع', null, 1, 0, 30],
        ['digikala_50', 'کد تخفیف ۵۰ هزار تومانی دیجی‌کالا', 'قابل استفاده در سفارش‌های بالای ۳۰۰ هزار تومان', 'دیجی‌کالا', 'digikala', 500, 'ویژه', 21, 1, 0, 40],
        ['snapp_ride', 'کد تخفیف اسنپ', '۲۰٪ تخفیف تا سقف ۴۰ هزار تومان برای یک سفر', 'اسنپ', 'snapp', 220, 'روزانه', null, 1, 0, 50],
        ['filimo_3m', 'سه ماه فیلیمو با تخفیف ویژه', 'کد اشتراک سه‌ماهه با ۳۰٪ تخفیف', 'فیلیمو', 'filimo', 980, 'پیشنهاد ویژه', null, 0, 0, 60],
    ];

    $ins = $db->prepare(
        'INSERT IGNORE INTO reward_offers
            (id, title, subtitle, partner_label, partner_key, points_cost, badge, expires_in_days, available, featured, sort_order)
         VALUES
            (:id, :title, :subtitle, :partner_label, :partner_key, :points_cost, :badge, :expires_in_days, :available, :featured, :sort_order)'
    );
    foreach ($offers as $o) {
        $ins->execute([
            'id' => $o[0],
            'title' => $o[1],
            'subtitle' => $o[2],
            'partner_label' => $o[3],
            'partner_key' => $o[4],
            'points_cost' => $o[5],
            'badge' => $o[6],
            'expires_in_days' => $o[7],
            'available' => $o[8],
            'featured' => $o[9],
            'sort_order' => $o[10],
        ]);
    }
    echo "OK: reward catalog seeded\n";

    // یک‌بار: انتقال XP بازی قوانین به کیف پول (اگر هنوز موجودی ندارد)
    if (tableExists($db, 'user_game_stats')) {
        $imported = $db->exec(
            "INSERT INTO user_points (user_id, balance, lifetime_earned, lifetime_spent)
             SELECT ugs.user_id, ugs.total_xp, ugs.total_xp, 0
             FROM user_game_stats ugs
             WHERE ugs.total_xp > 0
               AND NOT EXISTS (SELECT 1 FROM user_points up WHERE up.user_id = ugs.user_id)"
        );
        echo "OK: imported xp wallets={$imported}\n";

        $ledger = $db->exec(
            "INSERT IGNORE INTO point_ledger (user_id, delta, balance_after, reason, ref_type, ref_id)
             SELECT up.user_id, up.balance, up.balance, 'legacy_xp_import', 'migration', 'v1'
             FROM user_points up
             WHERE up.lifetime_earned > 0"
        );
        echo "OK: legacy ledger rows={$ledger}\n";
    }

    echo "DONE: citizen points migration\n";
} catch (Throwable $e) {
    fwrite(STDERR, 'FAIL: ' . $e->getMessage() . "\n");
    exit(1);
}
