<?php

declare(strict_types=1);

/**
 * صفحه عمومی نماینده v2:
 * - ساعات پاسخ‌گویی دفتر، کمیسیون، تگ علایق
 * - آرا و مواضع
 * - دسته/وضعیت/تایم‌لاین/پیوست فعالیت‌ها
 * - لایو زمان‌بندی‌شده + یادآوری
 * - اشتراک خبررسانی پیگیری
 *
 * اجرا: php tools/migrate_rep_public_page_v2.php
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

function addColumn(PDO $db, string $table, string $column, string $ddl): void
{
    if (columnExists($db, $table, $column)) {
        echo "{$table}.{$column} already exists\n";
        return;
    }
    $db->exec("ALTER TABLE {$table} ADD COLUMN {$ddl}");
    echo "Added {$table}.{$column}\n";
}

// --- workspace profile extras ---
addColumn(
    $db,
    'representative_workspace',
    'office_hours',
    "office_hours VARCHAR(255) NULL DEFAULT NULL AFTER public_intro"
);
addColumn(
    $db,
    'representative_workspace',
    'commission_label',
    "commission_label VARCHAR(120) NULL DEFAULT NULL AFTER office_hours"
);
addColumn(
    $db,
    'representative_workspace',
    'interest_tags',
    "interest_tags JSON NULL AFTER commission_label"
);
addColumn(
    $db,
    'representative_workspace',
    'cover_url',
    "cover_url VARCHAR(500) NULL DEFAULT NULL AFTER interest_tags"
);

// --- activity / live extras on posts ---
addColumn(
    $db,
    'rep_posts',
    'activity_category',
    "activity_category VARCHAR(40) NULL DEFAULT NULL AFTER channel"
);
addColumn(
    $db,
    'rep_posts',
    'activity_status',
    "activity_status VARCHAR(40) NULL DEFAULT NULL AFTER activity_category"
);
addColumn(
    $db,
    'rep_posts',
    'timeline_json',
    "timeline_json JSON NULL AFTER activity_status"
);
addColumn(
    $db,
    'rep_posts',
    'attachment_url',
    "attachment_url VARCHAR(500) NULL DEFAULT NULL AFTER timeline_json"
);
addColumn(
    $db,
    'rep_posts',
    'attachment_label',
    "attachment_label VARCHAR(220) NULL DEFAULT NULL AFTER attachment_url"
);
addColumn(
    $db,
    'rep_posts',
    'scheduled_at',
    "scheduled_at DATETIME NULL DEFAULT NULL AFTER live_status"
);
addColumn(
    $db,
    'rep_posts',
    'chapters_json',
    "chapters_json JSON NULL AFTER scheduled_at"
);

// allow scheduled upcoming lives
if (columnExists($db, 'rep_posts', 'live_status')) {
    // values: live | ended | scheduled
    echo "rep_posts.live_status ready (live|ended|scheduled)\n";
}

// --- آرا و مواضع ---
if (!tableExists($db, 'rep_votes_stances')) {
    $db->exec(
        "CREATE TABLE rep_votes_stances (
            id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
            rep_user_id BIGINT UNSIGNED NOT NULL,
            entry_type ENUM('vote','stance') NOT NULL DEFAULT 'vote',
            title VARCHAR(220) NOT NULL,
            body TEXT NULL,
            vote_result ENUM('for','against','abstain','unavailable') NULL DEFAULT NULL,
            stage_label VARCHAR(160) NULL DEFAULT NULL,
            source_label VARCHAR(220) NULL DEFAULT NULL,
            source_url VARCHAR(500) NULL DEFAULT NULL,
            action_label VARCHAR(120) NULL DEFAULT NULL,
            published_at DATETIME NULL DEFAULT NULL,
            created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
            updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
            KEY idx_rep_votes_rep (rep_user_id, entry_type, id),
            CONSTRAINT fk_rep_votes_rep FOREIGN KEY (rep_user_id) REFERENCES users(id) ON DELETE CASCADE
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci"
    );
    echo "Created rep_votes_stances\n";
} else {
    echo "rep_votes_stances already exists\n";
}

// --- یادآوری لایو ---
if (!tableExists($db, 'rep_live_reminders')) {
    $db->exec(
        "CREATE TABLE rep_live_reminders (
            id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
            post_id BIGINT UNSIGNED NOT NULL,
            user_id BIGINT UNSIGNED NOT NULL,
            created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
            UNIQUE KEY uq_rep_live_reminder (post_id, user_id),
            CONSTRAINT fk_rep_live_reminder_post FOREIGN KEY (post_id) REFERENCES rep_posts(id) ON DELETE CASCADE,
            CONSTRAINT fk_rep_live_reminder_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci"
    );
    echo "Created rep_live_reminders\n";
} else {
    echo "rep_live_reminders already exists\n";
}

// --- خبررسانی ادامه پیگیری ---
if (!tableExists($db, 'rep_followup_subscriptions')) {
    $db->exec(
        "CREATE TABLE rep_followup_subscriptions (
            id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
            post_id BIGINT UNSIGNED NOT NULL,
            user_id BIGINT UNSIGNED NOT NULL,
            created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
            UNIQUE KEY uq_rep_followup_sub (post_id, user_id),
            CONSTRAINT fk_rep_followup_post FOREIGN KEY (post_id) REFERENCES rep_posts(id) ON DELETE CASCADE,
            CONSTRAINT fk_rep_followup_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci"
    );
    echo "Created rep_followup_subscriptions\n";
} else {
    echo "rep_followup_subscriptions already exists\n";
}

echo "Done migrate_rep_public_page_v2.\n";
