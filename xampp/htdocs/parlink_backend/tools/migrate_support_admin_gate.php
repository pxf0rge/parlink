<?php
declare(strict_types=1);

/**
 * افزودن admin_note به درخواست‌های حمایتی برای جریان:
 * شهروند → تأیید/رد ادمین → تأیید/رد نماینده → کاهش ظرفیت.
 */
require dirname(__DIR__) . '/bootstrap.php';

/** @var PDO $db */

function columnExists(PDO $db, string $table, string $column): bool
{
    $stmt = $db->prepare(
        'SELECT COUNT(*) FROM information_schema.COLUMNS
         WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = :t AND COLUMN_NAME = :c'
    );
    $stmt->execute(['t' => $table, 'c' => $column]);
    return (int) $stmt->fetchColumn() > 0;
}

if (!columnExists($db, 'support_requests', 'admin_note')) {
    $db->exec(
        'ALTER TABLE support_requests
         ADD COLUMN admin_note TEXT NULL AFTER status'
    );
    echo "Added admin_note\n";
} else {
    echo "admin_note already exists\n";
}

echo "OK\n";
