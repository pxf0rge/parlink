<?php

declare(strict_types=1);

$app = require dirname(__DIR__) . '/bootstrap.php';

/** @var \Parlink\Services\LawService $laws */
$laws = $app['lawService'];

$triggerType = 'cron';
$maxScanIds = null;
foreach ($argv as $arg) {
    if (str_starts_with($arg, '--trigger=')) {
        $triggerType = substr($arg, 10) ?: 'cron';
    } elseif (str_starts_with($arg, '--max-scan=')) {
        $maxScanIds = max(1, (int) substr($arg, 11));
    }
}

try {
    $result = $laws->sync($triggerType, $maxScanIds);
    $payload = [
        'success' => true,
        'triggerType' => $triggerType,
        'startSourceId' => $result['startSourceId'] ?? null,
        'endSourceId' => $result['endSourceId'] ?? null,
        'pagesScanned' => $result['pagesScanned'],
        'lawsFound' => $result['lawsFound'],
        'lawsSaved' => $result['lawsSaved'],
        'aiRewrittenCount' => $result['aiRewrittenCount'] ?? 0,
    ];
    echo json_encode($payload, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES) . PHP_EOL;
    exit(0);
} catch (Throwable $e) {
    fwrite(STDERR, $e->getMessage() . PHP_EOL);
    echo json_encode([
        'success' => false,
        'code' => $e->getMessage(),
        'message' => $e->getMessage(),
    ], JSON_UNESCAPED_UNICODE) . PHP_EOL;
    exit(1);
}
