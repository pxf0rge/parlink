<?php

declare(strict_types=1);

$app = require dirname(__DIR__) . '/bootstrap.php';

/** @var \Parlink\Services\RepresentativeService $reps */
$reps = $app['representativeService'];

try {
    $result = $reps->sync();
    $payload = [
        'success' => true,
        'pagesScanned' => $result['pagesScanned'],
        'repsFound' => $result['repsFound'],
        'repsSaved' => $result['repsSaved'],
        'photosSaved' => $result['photosSaved'],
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
