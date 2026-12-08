<?php

declare(strict_types=1);

/** @var array<string, mixed> $app */
$app = require __DIR__ . '/../bootstrap.php';

/** @var \PDO $db */
$db = $app['db'];

$ddl = "
CREATE TABLE IF NOT EXISTS user_device_tokens (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT UNSIGNED NOT NULL,
    fcm_token VARCHAR(255) NOT NULL,
    platform ENUM('android', 'ios', 'web') NOT NULL DEFAULT 'android',
    device_model VARCHAR(100) NULL,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uq_user_fcm (user_id, fcm_token),
    KEY idx_user_tokens (user_id),
    CONSTRAINT fk_user_device_token FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
";

try {
    $db->exec($ddl);
    echo "user_device_tokens table created/verified successfully!\n";
} catch (PDOException $e) {
    echo "Migration error: " . $e->getMessage() . "\n";
    exit(1);
}
