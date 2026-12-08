<?php

declare(strict_types=1);

$app = require dirname(__DIR__) . '/bootstrap.php';
/** @var PDO $db */
$db = \Parlink\Core\Database::connection($app['config']);

function tableExists(PDO $db, string $table): bool
{
    $stmt = $db->prepare(
        'SELECT COUNT(*) FROM information_schema.TABLES
         WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = :t'
    );
    $stmt->execute(['t' => $table]);
    return (int) $stmt->fetchColumn() > 0;
}

echo "Migrating admin_audit_logs...\n";
if (!tableExists($db, 'admin_audit_logs')) {
    $sql = file_get_contents(dirname(__DIR__) . '/database/admin_audit_logs_schema.sql');
    if ($sql === false) {
        fwrite(STDERR, "Schema file missing\n");
        exit(1);
    }
    $db->exec($sql);
    echo "  + created admin_audit_logs\n";
} else {
    echo "  = already exists\n";
}
echo "Done.\n";
