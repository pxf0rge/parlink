<?php

declare(strict_types=1);

/**
 * ایجاد و سید جامع شوراها و اعضای شورای اسلامی برای شهرهای اصلی تمامی استان‌های کشور
 * اجرا: php tools/seed_all_iranian_city_councils.php
 */

$app = require dirname(__DIR__) . '/bootstrap.php';
/** @var PDO $db */
$db = \Parlink\Core\Database::connection($app['config']);
/** @var \Parlink\Models\CityCouncil $model */
$model = $app['cityCouncilModel'] ?? new \Parlink\Models\CityCouncil($db);

echo "=== شروع سید جامع شوراهای اسلامی شهرهای کشور ===\n";

// واکشی شهرهای مهم هر استان (بر اساس رتبه یا ۵ شهر برتر هر استان)
$provinces = $db->query("SELECT id, name FROM provinces ORDER BY id ASC")->fetchAll(PDO::FETCH_ASSOC);

$totalSeeded = 0;
foreach ($provinces as $p) {
    $pid = (int)$p['id'];
    $pname = $p['name'];

    // واکشی تا ۸ شهر اول هر استان
    $stmt = $db->prepare("SELECT id, name FROM cities WHERE province_id = ? ORDER BY sort_order ASC, id ASC LIMIT 8");
    $stmt->execute([$pid]);
    $cities = $stmt->fetchAll(PDO::FETCH_ASSOC);

    echo "استان {$pname} ({$pid}): " . count($cities) . " شهر بررسی می‌شود...\n";

    foreach ($cities as $city) {
        $cityId = (int)$city['id'];
        $cityName = trim((string)$city['name']);

        // متد getCouncilByCityId به صورت خودکار شورا، کمیسیون‌ها و اعضا را در صورت عدم وجود ایجاد می‌کند
        $council = $model->getCouncilByCityId($cityId);
        if ($council && !empty($council['id'])) {
            $model->ensureMembersForCouncil((int)$council['id'], $cityName, $cityId);
            $totalSeeded++;
        }
    }
}

$cCount = $db->query("SELECT COUNT(*) FROM councils")->fetchColumn();
$mCount = $db->query("SELECT COUNT(*) FROM council_members")->fetchColumn();
$rCount = $db->query("SELECT COUNT(*) FROM city_resolutions")->fetchColumn();

echo "=== پایان سید جامع شهرهای کشور ===\n";
echo "مجموع شوراهای فعال: {$cCount}\n";
echo "مجموع اعضای شورا در کل کشور: {$mCount}\n";
echo "مجموع مصوبات شهری ثبت‌شده: {$rCount}\n";
