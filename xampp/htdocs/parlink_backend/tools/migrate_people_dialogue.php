<?php

declare(strict_types=1);

/**
 * مهاجرت گفتگوی مردم + seed موضوعات پایه.
 * اجرا: php tools/migrate_people_dialogue.php
 */

$app = require dirname(__DIR__) . '/bootstrap.php';
/** @var PDO $db */
$db = \Parlink\Core\Database::connection($app['config']);

$sqlFile = dirname(__DIR__) . '/database/people_dialogue_schema.sql';
$sql = (string) file_get_contents($sqlFile);
$sql = preg_replace('/^USE\s+\w+\s*;/mi', '', $sql) ?? $sql;
$sql = preg_replace('/^\s*--.*$/m', '', $sql) ?? $sql;

foreach (array_filter(array_map('trim', explode(';', $sql))) as $statement) {
    if ($statement === '') {
        continue;
    }
    try {
        $db->exec($statement);
        echo 'OK: ' . substr(preg_replace('/\s+/', ' ', $statement) ?? $statement, 0, 70) . "…\n";
    } catch (Throwable $e) {
        $msg = $e->getMessage();
        if (str_contains($msg, 'already exists') || str_contains($msg, 'Duplicate')) {
            echo "SKIP: {$msg}\n";
            continue;
        }
        fwrite(STDERR, "FAIL: {$msg}\n");
        exit(1);
    }
}

$topics = [
    ['education', 'آموزش و مهارت', 'education', 10],
    ['housing', 'مسکن و شهر', 'housing', 20],
    ['health', 'سلامت', 'health', 30],
    ['economy', 'اقتصاد و کار', 'economy', 40],
    ['transport', 'حمل‌ونقل', 'transport', 50],
    ['environment', 'محیط‌زیست', 'environment', 60],
    ['law', 'قانون و شفافیت', 'law', 70],
    ['other', 'سایر', 'other', 90],
];

$insert = $db->prepare(
    'INSERT INTO people_topics (slug, title, icon_key, sort_order)
     VALUES (:slug, :title, :icon_key, :sort_order)
     ON DUPLICATE KEY UPDATE title = VALUES(title), icon_key = VALUES(icon_key), sort_order = VALUES(sort_order)'
);
foreach ($topics as [$slug, $title, $icon, $order]) {
    $insert->execute([
        'slug' => $slug,
        'title' => $title,
        'icon_key' => $icon,
        'sort_order' => $order,
    ]);
    echo "topic: {$slug}\n";
}

echo "DONE migrate_people_dialogue\n";
