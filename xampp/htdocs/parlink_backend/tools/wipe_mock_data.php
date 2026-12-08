<?php

declare(strict_types=1);

/**
 * Wipe mock/demo data. KEEP: laws, representatives (+ sync runs),
 * provinces/cities, home_quick_access, home_banners, rep_domains,
 * law_history_cache, law_game CMS content (educational).
 *
 * Usage: php tools/wipe_mock_data.php
 */

$config = require __DIR__ . '/../config/config.php';
$localConfigPath = __DIR__ . '/../config/config.local.php';
if (is_file($localConfigPath)) {
    $config = array_replace_recursive($config, require $localConfigPath);
}
require_once __DIR__ . '/../core/Database.php';

use Parlink\Core\Database;

$pdo = Database::connection($config);
$pdo->exec('SET NAMES utf8mb4');

function tableExists(PDO $pdo, string $table): bool
{
    $stmt = $pdo->prepare(
        'SELECT COUNT(*) FROM information_schema.tables
         WHERE table_schema = DATABASE() AND table_name = ?'
    );
    $stmt->execute([$table]);
    return (int) $stmt->fetchColumn() > 0;
}

function truncateIfExists(PDO $pdo, string $table): void
{
    if (!tableExists($pdo, $table)) {
        echo "skip (missing): $table\n";
        return;
    }
    $pdo->exec("TRUNCATE TABLE `$table`");
    echo "truncated: $table\n";
}

$truncate = [
    'otp_verifications',
    'refresh_tokens',
    'registration_sessions',
    'suggestion_supports',
    'media_posts',
    'media_interview_requests',
    'media_organizations',
    'suggestions',
    'rep_post_likes',
    'rep_page_followers',
    'rep_posts',
    'rep_hot_topic_confirmations',
    'rep_hot_topics',
    'representative_workspace',
    'research_reports',
    'field_news',
    'office_training_progress',
    'office_trainings',
    'support_requests',
    'credit_profiles',
    'support_resources',
    'loan_programs',
    'civic_updates',
    'user_feed_preferences',
    'network_message_reactions',
    'network_messages',
    'network_poll_votes',
    'network_poll_options',
    'network_polls',
    'network_rooms',
    'law_game_attempts',
    'user_law_game_badges',
    'user_law_game_progress',
    'user_game_stats',
    'admin_audit_logs',
    'council_suggestion_supports',
    'council_suggestions',
    'city_resolutions',
    'council_member_follows',
    'council_members',
];

$pdo->exec('SET FOREIGN_KEY_CHECKS = 0');
foreach ($truncate as $table) {
    try {
        truncateIfExists($pdo, $table);
    } catch (Throwable $e) {
        echo "error truncating $table: {$e->getMessage()}\n";
    }
}
if (tableExists($pdo, 'councils')) {
    $pdo->exec('UPDATE councils SET stats_cache = NULL');
}
$pdo->exec('SET FOREIGN_KEY_CHECKS = 1');

if (tableExists($pdo, 'users')) {
    $deleted = $pdo->exec(
        "DELETE FROM users
         WHERE phone_number LIKE '0915%'
            OR phone_number IN (
                 '09120000001',
                 '09120000011',
                 '09120000012',
                 '09125556677'
            )"
    );
    echo "deleted demo users: $deleted\n";
}

foreach (['laws', 'representatives', 'suggestions', 'media_organizations', 'users', 'support_resources', 'civic_updates'] as $t) {
    if (!tableExists($pdo, $t)) {
        continue;
    }
    $n = (int) $pdo->query("SELECT COUNT(*) FROM `$t`")->fetchColumn();
    echo "count $t = $n\n";
}

echo "DONE — laws & representatives preserved.\n";
