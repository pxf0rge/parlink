<?php

declare(strict_types=1);

/**
 * Parlink — Comprehensive Schema Verification & Auto-Migration Tool
 * Run: php tools/ensure_schemas.php
 */

if (file_exists(__DIR__ . '/../vendor/autoload.php')) {
    require_once __DIR__ . '/../vendor/autoload.php';
}

$config = require __DIR__ . '/../config/config.php';
$localConfigPath = __DIR__ . '/../config/config.local.php';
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

echo "Checking Database: {$dbname} on {$host}\n";

$schemaFiles = [
    'schema.sql',
    'admin_audit_logs_schema.sql',
    'contact_office_schema.sql',
    'executive_agencies_schema.sql',
    'home_schema.sql',
    'laws_schema.sql',
    'law_game_schema.sql',
    'media_likes_schema.sql',
    'network_schema.sql',
    'notifications_settings_schema.sql',
    'office_citizen_cases_schema.sql',
    'people_dialogue_schema.sql',
    'profile_schema.sql',
    'representatives_schema.sql',
    'rep_accounts_schema.sql',
    'rep_promises_schema.sql',
    'rep_workspace_schema.sql',
    'research_center_feedback_schema.sql',
    'user_interests_schema.sql',
    'virtual_sessions_schema.sql',
    'meetings_schema.sql',
    'city_council_schema.sql',
    'community_media_schema.sql',
    'rep_public_page_v2_schema.sql',
];

$dbDir = __DIR__ . '/../database';

foreach ($schemaFiles as $file) {
    $fullPath = $dbDir . '/' . $file;
    if (!file_exists($fullPath)) {
        echo "  [-] Missing schema file: {$file}\n";
        continue;
    }
    $sql = file_get_contents($fullPath);
    if ($sql === false || trim($sql) === '') {
        continue;
    }
    try {
        $pdo->exec($sql);
        echo "  [✓] Verified: {$file}\n";
    } catch (PDOException $e) {
        echo "  [!] Notice in {$file}: " . $e->getMessage() . "\n";
    }
}

// Check key critical tables
$criticalTables = [
    'users',
    'representatives',
    'virtual_sessions',
    'meetings',
    'councils',
    'council_members',
    'city_resolutions',
    'rep_votes_stances',
    'user_notifications',
    'reward_offers',
    'reward_redemptions',
    'suggestions',
    'laws',
];

echo "\nCritical Table Status:\n";
foreach ($criticalTables as $table) {
    try {
        $stmt = $pdo->query("SELECT COUNT(*) FROM `{$table}`");
        $count = $stmt->fetchColumn();
        echo "  - {$table}: EXISTS ({$count} rows)\n";
    } catch (PDOException) {
        echo "  - {$table}: NOT FOUND!\n";
    }
}

echo "\nDone!\n";
