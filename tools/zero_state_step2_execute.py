import sys
import os
import json
import urllib.request
import ssl

sys.path.insert(0, r"c:\Parlink")
import tools.deploy_backend as d

sys.stdout.reconfigure(encoding="utf-8")

c = d.connect()

php_script = """<?php
$config = require '/var/www/parlinkapp/parlink_backend/config/config.php';
$localConfigPath = '/var/www/parlinkapp/parlink_backend/config/config.local.php';
if (is_file($localConfigPath)) {
    $config = array_replace_recursive($config, require $localConfigPath);
}
$dbConfig = $config['database'] ?? $config['db'] ?? [];
$host = $dbConfig['host'] ?? '127.0.0.1';
$port = (int)($dbConfig['port'] ?? 3306);
$dbname = $dbConfig['name'] ?? 'parlink';
$user = $dbConfig['username'] ?? $dbConfig['user'] ?? 'root';
$pass = $dbConfig['password'] ?? $dbConfig['pass'] ?? '';
$charset = $dbConfig['charset'] ?? 'utf8mb4';

$dsn = "mysql:host={$host};port={$port};dbname={$dbname};charset={$charset}";
$pdo = new PDO($dsn, $user, $pass, [
    PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
    PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
]);

// 1. Verify laws count before touch
$lawsBefore = (int)$pdo->query("SELECT COUNT(*) FROM laws")->fetchColumn();
if ($lawsBefore !== 61263) {
    echo json_encode(['status' => 'abort', 'message' => "Laws count before wipe is {$lawsBefore}, expected 61263"]);
    exit(1);
}

// 2. Identify admin account(s) to preserve
$adminRows = $pdo->query("SELECT id, username, role FROM users WHERE role = 'admin'")->fetchAll();
if (empty($adminRows)) {
    echo json_encode(['status' => 'abort', 'message' => "No admin account found in users table!"]);
    exit(1);
}
$adminIds = array_column($adminRows, 'id');
$adminIdsList = implode(',', array_map('intval', $adminIds));

// 3. Disable foreign key checks
$pdo->exec("SET FOREIGN_KEY_CHECKS = 0");

$tablesToTruncate = [
    // Rep catalog & work
    'representative_workspace',
    'representative_sync_runs',
    'representatives',
    'rep_posts',
    'rep_page_followers',
    'rep_hot_topic_confirmations',
    'rep_hot_topics',
    'rep_app_settings',
    'rep_followup_subscriptions',
    'rep_live_reminders',
    'rep_post_comment_likes',
    'rep_post_comment_reports',
    'rep_post_comments',
    'rep_post_likes',
    'rep_post_saves',
    'rep_promises',
    'rep_votes_stances',

    // Citizen suggestions & support
    'suggestions',
    'suggestion_supports',
    'support_requests',
    'credit_profiles',

    // Agency / Media / Office
    'executive_agency_messages',
    'media_interview_requests',
    'research_center_feedback',
    'office_training_progress',
    'office_trainings',
    'office_chat_messages',
    'office_citizen_cases',

    // Network & Chat
    'network_messages',
    'network_message_reactions',
    'network_poll_votes',
    'network_poll_options',
    'network_polls',
    'network_rooms',

    // Virtual sessions & meetings
    'virtual_sessions',
    'virtual_session_messages',
    'virtual_session_participants',
    'virtual_session_questions',
    'virtual_session_question_likes',
    'virtual_session_reminders',
    'meetings',
    'meeting_logs',

    // User state & tokens
    'user_notifications',
    'user_points',
    'point_ledger',
    'user_feed_preferences',
    'refresh_tokens',
    'registration_sessions',
    'otp_verifications',

    // Content / Mock News / Rewards / Misc
    'contact_requests',
    'field_news',
    'civic_updates',
    'home_banners',
    'home_quick_access',
    'media_posts',
    'media_post_likes',
    'media_organizations',
    'loan_programs',
    'reward_offers',
    'reward_redemptions',
    'support_resources',

    // People posts
    'people_posts',
    'people_post_appeals',
    'people_post_follows',
    'people_post_replies',
    'people_post_reports',
    'people_post_saves',
    'people_topics',
    'people_topic_follows',

    // User game attempts & stats (keep content intact)
    'law_game_attempts',
    'user_law_game_progress',
    'user_law_game_badges',
    'user_game_stats',

    // Council follows
    'council_member_follows',
];

$truncated = [];
foreach ($tablesToTruncate as $t) {
    try {
        $pdo->exec("TRUNCATE TABLE `{$t}`");
        $truncated[] = $t;
    } catch (Exception $e) {
        $truncated[] = "{$t}:ERR:{$e->getMessage()}";
    }
}

// Delete non-admin users
$delUsersStmt = $pdo->prepare("DELETE FROM users WHERE id NOT IN ({$adminIdsList})");
$delUsersStmt->execute();
$deletedUsersCount = $delUsersStmt->rowCount();

// Re-enable foreign key checks
$pdo->exec("SET FOREIGN_KEY_CHECKS = 1");

// 4. Verify post-wipe stats
$lawsAfter = (int)$pdo->query("SELECT COUNT(*) FROM laws")->fetchColumn();
$usersAfter = (int)$pdo->query("SELECT COUNT(*) FROM users")->fetchColumn();
$survivingAdmins = $pdo->query("SELECT id, username, role, phone_number, is_active FROM users")->fetchAll();
$repsAfter = (int)$pdo->query("SELECT COUNT(*) FROM representatives")->fetchColumn();
$suggestionsAfter = (int)$pdo->query("SELECT COUNT(*) FROM suggestions")->fetchColumn();
$councilsAfter = (int)$pdo->query("SELECT COUNT(*) FROM councils")->fetchColumn();
$councilMembersAfter = (int)$pdo->query("SELECT COUNT(*) FROM council_members")->fetchColumn();

// 5. Clean uploads subdirectories while keeping directory tree
$uploadDirs = [
    '/var/www/parlinkapp/parlink_backend/uploads/avatars',
    '/var/www/parlinkapp/parlink_backend/uploads/contact-attachments',
    '/var/www/parlinkapp/parlink_backend/uploads/network',
    '/var/www/parlinkapp/parlink_backend/uploads/rep-posts',
    '/var/www/parlinkapp/parlink_backend/uploads/representatives',
];

$cleanedDirs = [];
foreach ($uploadDirs as $dir) {
    if (is_dir($dir)) {
        exec("rm -rf " . escapeshellarg($dir) . "/* 2>/dev/null");
        $cleanedDirs[] = $dir;
    }
}

echo json_encode([
    'status' => 'success',
    'lawsBefore' => $lawsBefore,
    'lawsAfter' => $lawsAfter,
    'deletedUsersCount' => $deletedUsersCount,
    'usersAfter' => $usersAfter,
    'survivingAdmins' => $survivingAdmins,
    'repsAfter' => $repsAfter,
    'suggestionsAfter' => $suggestionsAfter,
    'councilsAfter' => $councilsAfter,
    'councilMembersAfter' => $councilMembersAfter,
    'truncatedTablesCount' => count($truncated),
    'cleanedUploadDirs' => $cleanedDirs,
], JSON_UNESCAPED_UNICODE | JSON_PRETTY_PRINT);
"""

sftp = c.open_sftp()
with sftp.file('/tmp/zero_state_step2.php', 'w') as f:
    f.write(php_script)
sftp.close()

res = d.run(c, "php /tmp/zero_state_step2.php")
d.run(c, "rm -f /tmp/zero_state_step2.php")
print("RESULT FROM SERVER:")
print(res)

c.close()
