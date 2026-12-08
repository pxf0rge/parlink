<?php

declare(strict_types=1);

$app = require dirname(__DIR__) . '/bootstrap.php';

/** @var \Parlink\Services\LawTextRewriter $rewriter */
$rewriter = $app['lawTextRewriter'];

if (!$rewriter->isEnabled()) {
    fwrite(STDERR, "AI is not configured. Set ai.api_key in config.local.php\n");
    exit(1);
}

$sampleTitle = 'قانون نمونه';
$sampleBody = <<<'TEXT'
ماده ۱ - دولت مکلف است ظرف مدت شش ماه از تاریخ لازم‌الاجرا شدن این قانون، آیین‌نامه اجرایی آن را تهیه و ابلاغ نماید.
ماده ۲ - وزارت تعاون، کار و رفاه اجتماعی موظف است گزارش اجرای این قانون را هر سال به مجلس ارائه دهد.
TEXT;

try {
    $rewritten = $rewriter->rewrite($sampleTitle, $sampleBody);
    $summary = $rewriter->extractSummary($rewritten);
    echo json_encode([
        'success' => true,
        'summary' => $summary,
        'rewrittenPreview' => mb_substr($rewritten, 0, 600),
        'rewrittenLength' => mb_strlen($rewritten),
    ], JSON_UNESCAPED_UNICODE | JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES) . PHP_EOL;
    exit(0);
} catch (Throwable $e) {
    fwrite(STDERR, $e->getMessage() . PHP_EOL);
    echo json_encode([
        'success' => false,
        'error' => $e->getMessage(),
    ], JSON_UNESCAPED_UNICODE) . PHP_EOL;
    exit(1);
}
