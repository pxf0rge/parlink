<?php

declare(strict_types=1);

/**
 * جدول روستاها + پاک‌سازی شهرهای شماره‌دار (مناطق شهرداری).
 * اجرا: php tools/migrate_iran_villages.php
 */

$app = require dirname(__DIR__) . '/bootstrap.php';
/** @var array $app */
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

if (!tableExists($db, 'villages')) {
    $db->exec(
        "CREATE TABLE villages (
            id BIGINT UNSIGNED NOT NULL PRIMARY KEY,
            province_id INT UNSIGNED NOT NULL,
            city_id BIGINT UNSIGNED NOT NULL,
            name VARCHAR(160) NOT NULL,
            slug VARCHAR(180) NOT NULL,
            is_active TINYINT(1) NOT NULL DEFAULT 1,
            created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
            KEY idx_villages_city (city_id),
            KEY idx_villages_province (province_id),
            KEY idx_villages_name (name),
            UNIQUE KEY uq_villages_city_name (city_id, name),
            CONSTRAINT fk_villages_province FOREIGN KEY (province_id) REFERENCES provinces(id),
            CONSTRAINT fk_villages_city FOREIGN KEY (city_id) REFERENCES cities(id)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci"
    );
    echo "Created villages table\n";
} else {
    echo "villages table already exists\n";
}

// غیرفعال کردن شهرهایی که نام‌شان «شهر + عدد» است (منطقه شهرداری)
$updated = $db->exec(
    "UPDATE cities
     SET is_active = 0
     WHERE is_active = 1
       AND name REGEXP '[0-9۰-۹]+$'"
);
echo "Deactivated numbered city rows: {$updated}\n";
echo "Done.\n";
