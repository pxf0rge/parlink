<?php

declare(strict_types=1);

use Parlink\Core\Database;

$config = require __DIR__ . '/../config/config.php';
$localConfigPath = __DIR__ . '/../config/config.local.php';
if (is_file($localConfigPath)) {
    $config = array_replace_recursive($config, require $localConfigPath);
}

require __DIR__ . '/../core/Database.php';

$cities = [
    [1, 'تهران', 'تهران', 'تهران، ری، تجریش و اسلامشهر'],
    [2, 'مشهد', 'خراسان رضوی', 'مشهد و کلات'],
    [3, 'اصفهان', 'اصفهان', 'اصفهان'],
    [4, 'شیراز', 'فارس', 'شیراز'],
    [5, 'تبریز', 'آذربایجان شرقی', 'تبریز، آذرشهر و اسکو'],
    [6, 'کرج', 'البرز', 'کرج، فردیس، اشتهارد و چهارباغ'],
    [7, 'اهواز', 'خوزستان', 'اهواز، باوی، حمیدیه و آغاجاری'],
    [8, 'قم', 'قم', 'قم'],
    [9, 'کرمانشاه', 'کرمانشاه', 'کرمانشاه'],
    [10, 'رشت', 'گیلان', 'رشت'],
    [11, 'یزد', 'یزد', 'یزد'],
    [12, 'ارومیه', 'آذربایجان غربی', 'ارومیه'],
    [13, 'زاهدان', 'سیستان و بلوچستان', 'زاهدان'],
    [14, 'کرمان', 'کرمان', 'کرمان'],
    [15, 'همدان', 'همدان', 'همدان'],
    [16, 'اراک', 'مرکزی', 'اراک، کمیجان و فراهان'],
    [17, 'بندرعباس', 'هرمزگان', 'بندرعباس، قشم و جزایر غرب هرمزگان'],
    [18, 'گرگان', 'گلستان', 'گرگان'],
    [19, 'ساری', 'مازندران', 'ساری و میاندورود'],
    [20, 'خرم‌آباد', 'لرستان', 'خرم‌آباد'],
];

$db = Database::connection($config);

$stmt = $db->prepare(
    'UPDATE cities
     SET name = :name, province = :province, electoral_district = :district
     WHERE id = :id'
);

foreach ($cities as [$id, $name, $province, $district]) {
    $stmt->execute([
        'id' => $id,
        'name' => $name,
        'province' => $province,
        'district' => $district,
    ]);
}

header('Content-Type: application/json; charset=utf-8');
echo json_encode([
    'success' => true,
    'updated' => count($cities),
    'sample' => $db->query('SELECT id, name, province FROM cities WHERE id = 1')->fetch(PDO::FETCH_ASSOC),
], JSON_UNESCAPED_UNICODE);
