<?php

declare(strict_types=1);

$app = require dirname(__DIR__) . '/bootstrap.php';

/** @var \Parlink\Services\ResearchReportService $reports */
$reports = $app['reportService'];

$maxPages = isset($argv[1]) ? (int) $argv[1] : 2;

echo "Starting Research Center reports sync (max pages: {$maxPages})..." . PHP_EOL;

try {
    $result = $reports->sync($maxPages);
    echo json_encode([
        'success' => true,
        'pagesScanned' => $result['pagesScanned'] ?? 0,
        'reportsFound' => $result['reportsFound'] ?? 0,
        'reportsSaved' => $result['reportsSaved'] ?? 0,
    ], JSON_UNESCAPED_UNICODE | JSON_PRETTY_PRINT) . PHP_EOL;
    exit(0);
} catch (Throwable $e) {
    fwrite(STDERR, "Sync error: " . $e->getMessage() . PHP_EOL);
    echo json_encode([
        'success' => false,
        'error' => $e->getMessage(),
    ], JSON_UNESCAPED_UNICODE) . PHP_EOL;
    exit(1);
}
