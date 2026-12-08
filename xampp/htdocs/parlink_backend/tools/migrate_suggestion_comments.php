<?php

declare(strict_types=1);

/**
 * Migration to create suggestion_comments table.
 *
 * Usage: php tools/migrate_suggestion_comments.php
 */

require dirname(__DIR__) . '/bootstrap.php';
$config = $GLOBALS['config'];
$db = \Parlink\Core\Database::connection($config);

$sql = <<<SQL
CREATE TABLE IF NOT EXISTS suggestion_comments (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    suggestion_id BIGINT UNSIGNED NOT NULL,
    author_id BIGINT UNSIGNED NOT NULL,
    parent_comment_id BIGINT UNSIGNED NULL DEFAULT NULL,
    body TEXT NOT NULL,
    is_office TINYINT(1) NOT NULL DEFAULT 0,
    office_title VARCHAR(160) NULL DEFAULT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NULL DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
    deleted_at DATETIME NULL DEFAULT NULL,
    INDEX idx_suggestion_comments_sugg (suggestion_id),
    INDEX idx_suggestion_comments_author (author_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
SQL;

$db->exec($sql);
echo "Table suggestion_comments checked/created successfully.\n";
