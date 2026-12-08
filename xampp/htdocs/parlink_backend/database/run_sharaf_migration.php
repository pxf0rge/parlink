<?php

declare(strict_types=1);

require_once __DIR__ . '/../core/Database.php';

use Parlink\Core\Database;

$config = require __DIR__ . '/../config/config.php';
if (file_exists(__DIR__ . '/../config/config.local.php')) {
    $local = require __DIR__ . '/../config/config.local.php';
    $config = array_replace_recursive($config, $local);
}

try {
    $pdo = Database::connection($config);
    echo "Connecting to MySQL ({$config['database']['host']}:{$config['database']['name']})...\n";

    $sql = file_get_contents(__DIR__ . '/sharaf_schema.sql');
    if (!$sql) {
        throw new RuntimeException("Could not read sharaf_schema.sql");
    }

    $pdo->exec($sql);
    echo "Migration executed successfully!\n";

    // Verify tables
    $stmt = $pdo->query("SHOW TABLES LIKE 'sharaf_%'");
    $tables = $stmt->fetchAll(PDO::FETCH_COLUMN);
    echo "Created Sharaf tables count: " . count($tables) . "\n";
    foreach ($tables as $t) {
        echo " - {$t}\n";
    }

    // Verify seeded roles
    $rolesCount = $pdo->query("SELECT COUNT(*) FROM sharaf_roles")->fetchColumn();
    echo "Seeded roles count: {$rolesCount}\n";

    // Verify seeded issues
    $issuesCount = $pdo->query("SELECT COUNT(*) FROM sharaf_issues")->fetchColumn();
    echo "Seeded issues count: {$issuesCount}\n";

    // Verify seeded badges
    $badgesCount = $pdo->query("SELECT COUNT(*) FROM sharaf_badges")->fetchColumn();
    echo "Seeded badges count: {$badgesCount}\n";

    $studentTasksCount = $pdo->query("SELECT COUNT(*) FROM sharaf_student_tasks")->fetchColumn();
    echo "Seeded student tasks count: {$studentTasksCount}\n";

    $schoolObsCount = $pdo->query("SELECT COUNT(*) FROM sharaf_school_observations")->fetchColumn();
    echo "Seeded school observations count: {$schoolObsCount}\n";

} catch (Throwable $e) {
    echo "Migration failed: " . $e->getMessage() . "\n";
    exit(1);
}
