<?php

declare(strict_types=1);

$app = require dirname(__DIR__) . '/bootstrap.php';

/** @var \Parlink\Services\LawService $laws */
$laws = $app['lawService'];

try {
    $result = $laws->sync();
    $payload = [
        'success' => true,
        'pagesScanned' => $result['pagesScanned'],
        'lawsFound' => $result['lawsFound'],
        'lawsSaved' => $result['lawsSaved'],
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
