<?php

declare(strict_types=1);

/** Apply network_schema.sql idempotently. */
$app = require dirname(__DIR__) . '/bootstrap.php';
$db = \Parlink\Core\Database::connection($app['config']);
$sql = (string) file_get_contents(dirname(__DIR__) . '/database/network_schema.sql');
$sql = preg_replace('/^USE\s+\w+\s*;/mi', '', $sql) ?? $sql;
$sql = preg_replace('/^\s*--.*$/m', '', $sql) ?? $sql;
foreach (array_filter(array_map('trim', explode(';', $sql))) as $statement) {
    if ($statement === '') {
        continue;
    }
    try {
        $db->exec($statement);
        echo 'OK: ' . substr(preg_replace('/\s+/', ' ', $statement) ?? $statement, 0, 70) . "\n";
    } catch (Throwable $e) {
        echo 'SKIP: ' . $e->getMessage() . "\n";
    }
}
echo "migrate_network: done\n";
