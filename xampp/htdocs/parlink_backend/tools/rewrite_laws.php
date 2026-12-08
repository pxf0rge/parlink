<?php

declare(strict_types=1);

$app = require dirname(__DIR__) . '/bootstrap.php';

/** @var \Parlink\Models\Law $lawModel */
$lawModel = $app['lawModel'];
/** @var \Parlink\Services\LawTextRewriter $rewriter */
$rewriter = $app['lawTextRewriter'];
/** @var array $config */
$config = $app['config'];

$limit = 1;
foreach ($argv as $arg) {
    if (str_starts_with($arg, '--limit=')) {
        $limit = max(1, (int) substr($arg, 8));
    }
}

if (!$rewriter->isEnabled()) {
    fwrite(STDERR, "AI is not configured. Set ai.api_key in config.local.php\n");
    exit(1);
}

$pending = $lawModel->countPendingRewrite();
if ($pending === 0) {
    echo json_encode([
        'success' => true,
        'message' => 'No laws pending rewrite.',
        'processed' => 0,
        'remaining' => 0,
    ], JSON_UNESCAPED_UNICODE) . PHP_EOL;
    exit(0);
}

$batch = $lawModel->findPendingRewrite($limit);
$delayMs = max(0, (int) ($config['ai']['request_delay_ms'] ?? 1500));
$processed = 0;
$errors = [];

foreach ($batch as $law) {
    $id = (int) $law['id'];
    $officialTitle = trim((string) ($law['titleRaw'] ?? ''));
    if ($officialTitle === '') {
        $officialTitle = (string) $law['title'];
    }
    $raw = trim((string) ($law['bodyTextRaw'] ?? ''));
    if ($raw === '') {
        $raw = trim((string) ($law['bodyText'] ?? ''));
    }
    if ($raw === '') {
        $errors[] = ['id' => $id, 'error' => 'EMPTY_BODY'];
        continue;
    }

    try {
        $rewritten = $rewriter->rewrite($officialTitle, $raw);
        $simpleTitle = $rewriter->extractTitle($rewritten, $officialTitle) ?? $officialTitle;
        $lawModel->saveRewritten($id, [
            'title' => $simpleTitle,
            'titleRaw' => $officialTitle,
            'summary' => $rewriter->extractSummary($rewritten),
            'bodyText' => $rewritten,
            'bodyTextRaw' => $raw,
            'textRewrittenAt' => date('Y-m-d H:i:s'),
        ]);
        $processed++;
        fwrite(STDERR, "Rewrote law #{$id}: {$simpleTitle}\n");
    } catch (Throwable $e) {
        $errors[] = ['id' => $id, 'title' => $officialTitle, 'error' => $e->getMessage()];
        fwrite(STDERR, "Failed law #{$id}: {$e->getMessage()}\n");
    }

    if ($delayMs > 0 && $processed < count($batch)) {
        usleep($delayMs * 1000);
    }
}

$remaining = $lawModel->countPendingRewrite();
echo json_encode([
    'success' => $errors === [],
    'processed' => $processed,
    'remaining' => $remaining,
    'errors' => $errors,
], JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES) . PHP_EOL;

exit($errors === [] ? 0 : 1);
