<?php

declare(strict_types=1);

/**
 * مایگریشن و سید ماژول شورای اسلامی شهر (City Council)
 * اجرا: php tools/migrate_city_council.php
 */

$app = require dirname(__DIR__) . '/bootstrap.php';
/** @var PDO $db */
$db = \Parlink\Core\Database::connection($app['config']);

// ۱. اجرای اسکیما
$sqlFile = dirname(__DIR__) . '/database/city_council_schema.sql';
$sql = (string) file_get_contents($sqlFile);
$sql = preg_replace('/^USE\s+\w+\s*;/mi', '', $sql) ?? $sql;
$sql = preg_replace('/--.*$/m', '', $sql) ?? $sql;

$statements = array_filter(array_map('trim', explode(';', $sql)));
foreach ($statements as $stmt) {
    if ($stmt === '') {
        continue;
    }
    try {
        $db->exec($stmt);
    } catch (Throwable $e) {
        $msg = $e->getMessage();
        if (str_contains($msg, 'already exists') || str_contains($msg, 'Duplicate')) {
            continue;
        }
        fwrite(STDERR, "Migration warning: {$msg}\n");
    }
}
echo "City Council schema migrated successfully.\n";

// ۲. یافتن شناسه شهر تهران
$cityStmt = $db->query("SELECT id, name FROM cities WHERE name LIKE '%تهران%' ORDER BY id ASC LIMIT 1");
$city = $cityStmt->fetch(PDO::FETCH_ASSOC);
$cityId = $city ? (int)$city['id'] : 1230001001576;
$cityName = $city ? $city['name'] : 'تهران';

// ۳. درج یا به‌روزرسانی شورای شهر تهران
$overview = 'شورای شهر نهاد محلی منتخب مردم است که بر مدیریت شهری نظارت می‌کند، بودجه شهرداری را بررسی می‌کند و برای خدمات شهری مصوبه می‌دهد.';

$checkCouncil = $db->prepare("SELECT id FROM councils WHERE city_id = ?");
$checkCouncil->execute([$cityId]);
$councilId = $checkCouncil->fetchColumn();

if (!$councilId) {
    $ins = $db->prepare("INSERT INTO councils (city_id, city_name, term_label, term_subtitle, overview, stats_cache) VALUES (?, ?, ?, ?, ?, NULL)");
    $ins->execute([
        $cityId,
        $cityName,
        'دوره ششم',
        'شورای اسلامی شهر تهران و مدیریت شهری',
        $overview,
    ]);
    $councilId = (int)$db->lastInsertId();
    echo "Created Tehran council with ID: {$councilId}\n";
} else {
    $councilId = (int)$councilId;
    echo "Tehran council already exists with ID: {$councilId}\n";
}

// ۴. درج کمیسیون‌های رسمی شورای شهر
$commissions = [
    ['برنامه و بودجه', 'بررسی بودجه شهرداری و گزارش‌های مالی', 1],
    ['عمران و حمل‌ونقل', 'پروژه‌های عمرانی، مترو و ترافیک', 2],
    ['فرهنگی و اجتماعی', 'فرهنگسرا، ورزش و مشارکت محلی', 3],
    ['سلامت و محیط زیست', 'پسماند، آلودگی هوا و فضای سبز', 4],
    ['حقوقی و نظارت', 'شکایات، شفافیت و نظارت بر قراردادها', 5],
];

$chkComm = $db->prepare("SELECT COUNT(*) FROM council_commissions WHERE council_id = ?");
$chkComm->execute([$councilId]);
if ((int)$chkComm->fetchColumn() === 0) {
    $insComm = $db->prepare("INSERT INTO council_commissions (council_id, title, description, sort_order) VALUES (?, ?, ?, ?)");
    foreach ($commissions as $comm) {
        $insComm->execute([$councilId, $comm[0], $comm[1], $comm[2]]);
    }
    echo "Created 5 commissions for council {$councilId}.\n";
}

echo "City Council schema and structure migrated without mock data.\n";

