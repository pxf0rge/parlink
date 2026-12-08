<?php

declare(strict_types=1);

/**
 * Migration: افزودن فیلدهای تفکیک شورای شهر به جلسات مجازی و گفتگوی محله
 *
 * ۱. افزودن scope, council_id, council_member_id, city_id به جدول virtual_sessions
 *    و نال‌پذیر کردن rep_user_id برای پشتیبانی از اعضای شورای شهر.
 * ۲. افزودن scope, city_id, council_id, linked_resolution_id, linked_council_suggestion_id به people_posts.
 * ۳. افزودن scope به people_topics و افزودن تاپیک‌های اختصاصی شهری.
 * ۴. افزودن council_member_id به people_post_replies.
 */

$app = require dirname(__DIR__) . '/bootstrap.php';
/** @var \PDO $db */
$db = \Parlink\Core\Database::connection($app['config']);

echo "Starting migration for council sessions and dialogue...\n";

// ۱. به‌روزرسانی virtual_sessions
try {
    // تغییر rep_user_id به نال‌پذیر
    $db->exec("ALTER TABLE virtual_sessions MODIFY rep_user_id BIGINT UNSIGNED NULL");
    echo "virtual_sessions: rep_user_id modified to NULL.\n";
} catch (\Throwable $e) {
    echo "virtual_sessions MODIFY rep_user_id: " . $e->getMessage() . "\n";
}

$vsColumns = [
    'scope' => "VARCHAR(32) NOT NULL DEFAULT 'parliament'",
    'council_id' => "BIGINT UNSIGNED NULL",
    'council_member_id' => "BIGINT UNSIGNED NULL",
    'city_id' => "BIGINT UNSIGNED NULL",
];

foreach ($vsColumns as $col => $type) {
    try {
        $check = $db->query("SHOW COLUMNS FROM virtual_sessions LIKE '{$col}'")->fetch();
        if (!$check) {
            $db->exec("ALTER TABLE virtual_sessions ADD COLUMN {$col} {$type}");
            echo "virtual_sessions: Added column {$col}\n";
        }
    } catch (\Throwable $e) {
        echo "virtual_sessions col {$col} error: " . $e->getMessage() . "\n";
    }
}

try {
    $db->exec("CREATE INDEX idx_vs_scope_city ON virtual_sessions (scope, city_id)");
    echo "virtual_sessions: Created index idx_vs_scope_city\n";
} catch (\Throwable $e) {
    // Already exists
}

// ۲. به‌روزرسانی people_posts
$ppColumns = [
    'scope' => "VARCHAR(32) NOT NULL DEFAULT 'parliament'",
    'city_id' => "BIGINT UNSIGNED NULL",
    'council_id' => "BIGINT UNSIGNED NULL",
    'linked_resolution_id' => "BIGINT UNSIGNED NULL",
    'linked_council_suggestion_id' => "BIGINT UNSIGNED NULL",
];

foreach ($ppColumns as $col => $type) {
    try {
        $check = $db->query("SHOW COLUMNS FROM people_posts LIKE '{$col}'")->fetch();
        if (!$check) {
            $db->exec("ALTER TABLE people_posts ADD COLUMN {$col} {$type}");
            echo "people_posts: Added column {$col}\n";
        }
    } catch (\Throwable $e) {
        echo "people_posts col {$col} error: " . $e->getMessage() . "\n";
    }
}

try {
    $db->exec("CREATE INDEX idx_pp_scope_city ON people_posts (scope, city_id)");
    echo "people_posts: Created index idx_pp_scope_city\n";
} catch (\Throwable $e) {
    // Already exists
}

// ۳. به‌روزرسانی people_topics
try {
    $check = $db->query("SHOW COLUMNS FROM people_topics LIKE 'scope'")->fetch();
    if (!$check) {
        $db->exec("ALTER TABLE people_topics ADD COLUMN scope VARCHAR(32) NOT NULL DEFAULT 'both'");
        echo "people_topics: Added column scope\n";
    }
} catch (\Throwable $e) {
    echo "people_topics scope col error: " . $e->getMessage() . "\n";
}

// ثبت موضوعات شورای شهر
$councilTopics = [
    ['slug' => 'urban-transit', 'title' => 'عمران و حمل‌ونقل شهری', 'icon_key' => 'transit', 'sort' => 10],
    ['slug' => 'green-environment', 'title' => 'فضای سبز و محیط زیست', 'icon_key' => 'leaf', 'sort' => 20],
    ['slug' => 'waste-services', 'title' => 'خدمات شهری و پسماند', 'icon_key' => 'sparkles', 'sort' => 30],
    ['slug' => 'neighborhood-culture', 'title' => 'فرهنگی و ورزشی محلات', 'icon_key' => 'community', 'sort' => 40],
    ['slug' => 'architecture-zoning', 'title' => 'شهرسازی، بافت و معماری', 'icon_key' => 'house', 'sort' => 50],
    ['slug' => 'safety-health', 'title' => 'بهداشت و ایمنی شهری', 'icon_key' => 'shield', 'sort' => 60],
];

$insTopic = $db->prepare("
    INSERT INTO people_topics (slug, title, icon_key, sort_order, scope, is_active)
    VALUES (?, ?, ?, ?, 'council', 1)
    ON DUPLICATE KEY UPDATE title = VALUES(title), icon_key = VALUES(icon_key), scope = 'council'
");

foreach ($councilTopics as $t) {
    $insTopic->execute([$t['slug'], $t['title'], $t['icon_key'], $t['sort']]);
}
echo "people_topics: Seeded council topics.\n";

// ۴. به‌روزرسانی people_post_replies
try {
    $check = $db->query("SHOW COLUMNS FROM people_post_replies LIKE 'council_member_id'")->fetch();
    if (!$check) {
        $db->exec("ALTER TABLE people_post_replies ADD COLUMN council_member_id BIGINT UNSIGNED NULL");
        echo "people_post_replies: Added column council_member_id\n";
    }
} catch (\Throwable $e) {
    echo "people_post_replies col error: " . $e->getMessage() . "\n";
}

echo "Migration finished successfully!\n";
