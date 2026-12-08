<?php

declare(strict_types=1);

/**
 * مهاجرت اجتماعی مطالب نماینده: پین، سیو، کامنت، لایک/گزارش کامنت.
 * اجرا: php tools/migrate_rep_posts_social.php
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

function tableExists(PDO $db, string $table): bool
{
    $stmt = $db->prepare(
        'SELECT COUNT(*) FROM information_schema.TABLES
         WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = :t'
    );
    $stmt->execute(['t' => $table]);
    return (int) $stmt->fetchColumn() > 0;
}

function indexExists(PDO $db, string $table, string $index): bool
{
    $stmt = $db->prepare(
        'SELECT COUNT(*) FROM information_schema.STATISTICS
         WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = :t AND INDEX_NAME = :i'
    );
    $stmt->execute(['t' => $table, 'i' => $index]);
    return (int) $stmt->fetchColumn() > 0;
}

if (!columnExists($db, 'rep_posts', 'is_pinned')) {
    $db->exec('ALTER TABLE rep_posts ADD COLUMN is_pinned TINYINT(1) NOT NULL DEFAULT 0 AFTER view_count');
    echo "Added rep_posts.is_pinned\n";
}
if (!columnExists($db, 'rep_posts', 'pinned_at')) {
    $db->exec('ALTER TABLE rep_posts ADD COLUMN pinned_at DATETIME NULL DEFAULT NULL AFTER is_pinned');
    echo "Added rep_posts.pinned_at\n";
}
if (!columnExists($db, 'rep_posts', 'author_user_id')) {
    $db->exec('ALTER TABLE rep_posts ADD COLUMN author_user_id BIGINT UNSIGNED NULL DEFAULT NULL AFTER rep_user_id');
    echo "Added rep_posts.author_user_id\n";
}
if (!indexExists($db, 'rep_posts', 'idx_rep_posts_pinned')) {
    $db->exec('ALTER TABLE rep_posts ADD KEY idx_rep_posts_pinned (rep_user_id, is_pinned, id)');
    echo "Added idx_rep_posts_pinned\n";
}

$tables = [
    'rep_post_saves' => "CREATE TABLE IF NOT EXISTS rep_post_saves (
        id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
        post_id BIGINT UNSIGNED NOT NULL,
        user_id BIGINT UNSIGNED NOT NULL,
        created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
        UNIQUE KEY uq_rep_post_save (post_id, user_id),
        CONSTRAINT fk_rep_post_save_post FOREIGN KEY (post_id) REFERENCES rep_posts(id) ON DELETE CASCADE,
        CONSTRAINT fk_rep_post_save_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci",
    'rep_post_comments' => "CREATE TABLE IF NOT EXISTS rep_post_comments (
        id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
        post_id BIGINT UNSIGNED NOT NULL,
        user_id BIGINT UNSIGNED NOT NULL,
        body TEXT NOT NULL,
        like_count INT UNSIGNED NOT NULL DEFAULT 0,
        created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
        KEY idx_rep_post_comments_post (post_id, id),
        CONSTRAINT fk_rep_post_comment_post FOREIGN KEY (post_id) REFERENCES rep_posts(id) ON DELETE CASCADE,
        CONSTRAINT fk_rep_post_comment_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci",
    'rep_post_comment_likes' => "CREATE TABLE IF NOT EXISTS rep_post_comment_likes (
        id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
        comment_id BIGINT UNSIGNED NOT NULL,
        user_id BIGINT UNSIGNED NOT NULL,
        created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
        UNIQUE KEY uq_rep_comment_like (comment_id, user_id),
        CONSTRAINT fk_rep_comment_like_comment FOREIGN KEY (comment_id) REFERENCES rep_post_comments(id) ON DELETE CASCADE,
        CONSTRAINT fk_rep_comment_like_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci",
    'rep_post_comment_reports' => "CREATE TABLE IF NOT EXISTS rep_post_comment_reports (
        id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
        comment_id BIGINT UNSIGNED NOT NULL,
        user_id BIGINT UNSIGNED NOT NULL,
        reason VARCHAR(255) NULL DEFAULT NULL,
        created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
        UNIQUE KEY uq_rep_comment_report (comment_id, user_id),
        CONSTRAINT fk_rep_comment_report_comment FOREIGN KEY (comment_id) REFERENCES rep_post_comments(id) ON DELETE CASCADE,
        CONSTRAINT fk_rep_comment_report_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci",
];

foreach ($tables as $name => $sql) {
    if (!tableExists($db, $name)) {
        $db->exec($sql);
        echo "Created {$name}\n";
    } else {
        echo "{$name} already exists\n";
    }
}

echo "Done.\n";
