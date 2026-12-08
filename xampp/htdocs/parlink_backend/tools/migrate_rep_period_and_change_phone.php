<?php

declare(strict_types=1);

/**
 * دوره نمایندگی روی اکانت کاربر + هدف OTP تغییر شماره.
 * اجرا: php tools/migrate_rep_period_and_change_phone.php
 */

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

if (!columnExists($db, 'users', 'representation_period')) {
    $db->exec(
        "ALTER TABLE users
         ADD COLUMN representation_period VARCHAR(120) NULL DEFAULT NULL
         AFTER electoral_district"
    );
    echo "Added users.representation_period\n";
} else {
    echo "users.representation_period already exists\n";
}

// گسترش ENUM هدف OTP برای change_phone
$row = $db->query(
    "SELECT COLUMN_TYPE FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = DATABASE()
       AND TABLE_NAME = 'otp_verifications'
       AND COLUMN_NAME = 'purpose'"
)->fetch(PDO::FETCH_ASSOC);
$type = (string) ($row['COLUMN_TYPE'] ?? '');
if ($type !== '' && !str_contains($type, 'change_phone')) {
    $db->exec(
        "ALTER TABLE otp_verifications
         MODIFY COLUMN purpose ENUM('login','register','link_phone','recovery','change_phone') NOT NULL"
    );
    echo "Extended otp_verifications.purpose with change_phone\n";
} else {
    echo "otp_verifications.purpose already includes change_phone (or missing)\n";
}

echo "Done.\n";
