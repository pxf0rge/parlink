<?php

declare(strict_types=1);

$app = require dirname(__DIR__) . '/bootstrap.php';
/** @var PDO $db */
$db = \Parlink\Core\Database::connection($app['config']);

$sqlFile = dirname(__DIR__) . '/database/representatives_schema.sql';
$sql = (string) file_get_contents($sqlFile);
$sql = preg_replace('/^USE\s+\w+\s*;/mi', '', $sql) ?? $sql;

$statements = array_filter(array_map('trim', explode(';', $sql)));
foreach ($statements as $statement) {
    if ($statement === '' || str_starts_with($statement, '--')) {
        continue;
    }
    try {
        $db->exec($statement);
        echo 'OK: ' . substr(preg_replace('/\s+/', ' ', $statement) ?? $statement, 0, 80) . "…\n";
    } catch (Throwable $e) {
        $msg = $e->getMessage();
        if (str_contains($msg, 'already exists') || str_contains($msg, 'Duplicate')) {
            echo "SKIP: {$msg}\n";
            continue;
        }
        fwrite(STDERR, "FAIL: {$msg}\nStatement: {$statement}\n");
        exit(1);
    }
}

$uploads = dirname(__DIR__) . '/uploads/representatives';
if (!is_dir($uploads) && !mkdir($uploads, 0775, true) && !is_dir($uploads)) {
    fwrite(STDERR, "WARN: could not create uploads/representatives\n");
} else {
    echo "OK: uploads/representatives ready\n";
}

echo "Representatives migration complete.\n";
