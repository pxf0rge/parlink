<?php
declare(strict_types=1);

require_once __DIR__ . '/../bootstrap.php';

try {
    $sql = file_get_contents(__DIR__ . '/../database/research_reports_schema.sql');
    $db->exec($sql);
    echo "Successfully migrated research_reports and report_sync_runs!" . PHP_EOL;
} catch (Throwable $e) {
    echo "Migration failed: " . $e->getMessage() . PHP_EOL;
}
