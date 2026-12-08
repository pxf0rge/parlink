<?php

declare(strict_types=1);

require dirname(__DIR__) . '/bootstrap.php';
$config = $GLOBALS['config'];
$db = \Parlink\Core\Database::connection($config);

$sql = <<<SQL
CREATE TABLE IF NOT EXISTS suggestion_saves (
    suggestion_id BIGINT UNSIGNED NOT NULL,
    user_id BIGINT UNSIGNED NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (suggestion_id, user_id),
    INDEX idx_suggestion_saves_user (user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
SQL;

$db->exec($sql);
echo "Table suggestion_saves checked/created successfully.\n";
