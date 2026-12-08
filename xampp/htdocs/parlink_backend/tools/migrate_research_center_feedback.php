<?php

declare(strict_types=1);

/**
 * ساخت جدول «ارتباط با مرکز پژوهش» + چند ردیف نمونه ایدم‌پوتنت.
 * اجرا: php tools/migrate_research_center_feedback.php
 */

$app = require dirname(__DIR__) . '/bootstrap.php';
/** @var PDO $db */
$db = \Parlink\Core\Database::connection($app['config']);

$sqlFile = dirname(__DIR__) . '/database/research_center_feedback_schema.sql';
$sql = (string) file_get_contents($sqlFile);
$sql = preg_replace('/^USE\s+\w+\s*;/mi', '', $sql) ?? $sql;
$sql = preg_replace('/^\s*--.*$/m', '', $sql) ?? $sql;

foreach (array_filter(array_map('trim', explode(';', $sql))) as $statement) {
    if ($statement === '') {
        continue;
    }
    try {
        $db->exec($statement);
        echo 'OK: ' . substr(preg_replace('/\s+/', ' ', $statement) ?? $statement, 0, 72) . "…\n";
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

// نماینده دمو برای seed
$repId = null;
$stmt = $db->prepare(
    "SELECT id FROM users WHERE role IN ('representative','admin') AND deleted_at IS NULL ORDER BY id ASC LIMIT 1"
);
$stmt->execute();
$repId = $stmt->fetchColumn();
if ($repId === false) {
    echo "No user for seed — table ready.\n";
    exit(0);
}
$repId = (int) $repId;

$exists = $db->prepare('SELECT COUNT(*) FROM research_center_feedback WHERE subject = :s');
$insert = $db->prepare(
    'INSERT INTO research_center_feedback (user_id, domain_key, kind, subject, body, status)
     VALUES (:uid, :domain, :kind, :subject, :body, :status)'
);

$samples = [
    [
        'domain' => 'energy',
        'kind' => 'suggestion',
        'subject' => 'نیاز به گزارش مقایسه‌ای تعرفه‌های برق روستایی',
        'body' => 'پیشنهاد می‌شود مرکز پژوهش‌ها گزارشی درباره اثر اصلاح تعرفه برق روستایی بر معیشت دهک‌های پایین تهیه کند تا در کمیسیون انرژی قابل استناد باشد.',
        'status' => 'new',
    ],
    [
        'domain' => 'economy',
        'kind' => 'criticism',
        'subject' => 'تأخیر در به‌روزرسانی گزارش تعهدات ارزی',
        'body' => 'گزارش قبلی مرکز درباره تعهدات ارزی بیش از یک سال به‌روز نشده و نمایندگان حوزه‌های صنعتی به داده‌های تازه نیاز دارند.',
        'status' => 'seen',
    ],
];

foreach ($samples as $row) {
    $exists->execute(['s' => $row['subject']]);
    if ((int) $exists->fetchColumn() > 0) {
        echo "SKIP seed: {$row['subject']}\n";
        continue;
    }
    $insert->execute([
        'uid' => $repId,
        'domain' => $row['domain'],
        'kind' => $row['kind'],
        'subject' => $row['subject'],
        'body' => $row['body'],
        'status' => $row['status'],
    ]);
    echo "OK seed: {$row['subject']}\n";
}

$count = (int) $db->query('SELECT COUNT(*) FROM research_center_feedback')->fetchColumn();
echo "DONE total={$count}\n";
