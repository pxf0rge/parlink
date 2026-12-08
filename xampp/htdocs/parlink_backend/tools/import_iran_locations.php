<?php

declare(strict_types=1);

/**
 * Import clean cities + villages from data/iran/*.json
 * Usage: php tools/import_iran_locations.php
 */

$root = dirname(__DIR__);
$config = require $root . '/config/config.php';
$local = $root . '/config/config.local.php';
if (is_file($local)) {
    $config = array_replace_recursive($config, require $local);
}

$provincesPath = $root . '/data/iran/provinces.json';
$citiesPath = $root . '/data/iran/cities.json';
$villagesPath = $root . '/data/iran/villages.json';

foreach ([$provincesPath, $citiesPath] as $p) {
    if (!is_file($p)) {
        fwrite(STDERR, "Missing {$p}\n");
        exit(1);
    }
}

$provinces = json_decode((string) file_get_contents($provincesPath), true, 512, JSON_THROW_ON_ERROR);
$cities = json_decode((string) file_get_contents($citiesPath), true, 512, JSON_THROW_ON_ERROR);
$villages = is_file($villagesPath)
    ? json_decode((string) file_get_contents($villagesPath), true, 512, JSON_THROW_ON_ERROR)
    : [];

if (!is_array($provinces) || !is_array($cities) || !is_array($villages)) {
    fwrite(STDERR, "Invalid JSON\n");
    exit(1);
}

$dbCfg = $config['database'];
$dsn = sprintf(
    'mysql:host=%s;port=%d;dbname=%s;charset=%s',
    $dbCfg['host'],
    (int) $dbCfg['port'],
    $dbCfg['name'],
    $dbCfg['charset'] ?? 'utf8mb4'
);
$pdo = new PDO($dsn, $dbCfg['username'], $dbCfg['password'], [
    PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
    PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
]);
$pdo->exec('SET NAMES utf8mb4');

$pdo->beginTransaction();
try {
    $provinceStmt = $pdo->prepare(
        'INSERT INTO provinces (id, name, slug, tel_prefix, is_active)
         VALUES (:id, :name, :slug, :tel_prefix, 1)
         ON DUPLICATE KEY UPDATE
            name = VALUES(name),
            slug = VALUES(slug),
            tel_prefix = VALUES(tel_prefix),
            is_active = 1'
    );
    foreach ($provinces as $province) {
        $provinceStmt->execute([
            'id' => (int) $province['id'],
            'name' => (string) $province['name'],
            'slug' => (string) ($province['slug'] ?? $province['name']),
            'tel_prefix' => isset($province['tel_prefix']) ? (string) $province['tel_prefix'] : null,
        ]);
    }

    // همه شهرها را موقتاً غیرفعال کن؛ فقط لیست تمیز فعال می‌ماند
    $pdo->exec('UPDATE cities SET is_active = 0');

    $cityStmt = $pdo->prepare(
        'INSERT INTO cities (id, province_id, name, slug, county_id, electoral_district, is_active, sort_order)
         VALUES (:id, :province_id, :name, :slug, :county_id, NULL, 1, :sort_order)
         ON DUPLICATE KEY UPDATE
            province_id = VALUES(province_id),
            name = VALUES(name),
            slug = VALUES(slug),
            county_id = VALUES(county_id),
            is_active = 1,
            sort_order = VALUES(sort_order)'
    );
    foreach ($cities as $index => $city) {
        $cityStmt->execute([
            'id' => (int) $city['id'],
            'province_id' => (int) $city['province_id'],
            'name' => (string) $city['name'],
            'slug' => (string) ($city['slug'] ?? $city['name']),
            'county_id' => isset($city['county_id']) ? (int) $city['county_id'] : null,
            'sort_order' => $index + 1,
        ]);
    }

    // اگر جدول روستا هست، خالی و پر کن
    $hasVillages = (int) $pdo->query(
        "SELECT COUNT(*) FROM information_schema.TABLES
         WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'villages'"
    )->fetchColumn() > 0;

    if ($hasVillages) {
        $pdo->exec('DELETE FROM villages');
        $villageStmt = $pdo->prepare(
            'INSERT INTO villages (id, province_id, city_id, name, slug, is_active)
             VALUES (:id, :province_id, :city_id, :name, :slug, 1)
             ON DUPLICATE KEY UPDATE
                province_id = VALUES(province_id),
                city_id = VALUES(city_id),
                name = VALUES(name),
                slug = VALUES(slug),
                is_active = 1'
        );
        foreach ($villages as $v) {
            $villageStmt->execute([
                'id' => (int) $v['id'],
                'province_id' => (int) $v['province_id'],
                'city_id' => (int) $v['city_id'],
                'name' => (string) $v['name'],
                'slug' => (string) ($v['slug'] ?? $v['name']),
            ]);
        }
    }

    // کاربران روی شهر غیرفعال → انتقال به شهر هم‌نام پایه در همان استان (اگر پیدا شد)
    $pdo->exec(
        "UPDATE users u
         INNER JOIN cities dead ON dead.id = u.city_id AND dead.is_active = 0
         INNER JOIN cities live ON live.province_id = dead.province_id
            AND live.is_active = 1
            AND live.name = TRIM(REGEXP_REPLACE(dead.name, '[0-9۰-۹]+$', ''))
         SET u.city_id = live.id"
    );

    $pdo->commit();
} catch (Throwable $e) {
    $pdo->rollBack();
    fwrite(STDERR, 'Import failed: ' . $e->getMessage() . PHP_EOL);
    exit(1);
}

$provinceCount = (int) $pdo->query('SELECT COUNT(*) FROM provinces WHERE is_active = 1')->fetchColumn();
$cityCount = (int) $pdo->query('SELECT COUNT(*) FROM cities WHERE is_active = 1')->fetchColumn();
$villageCount = $hasVillages
    ? (int) $pdo->query('SELECT COUNT(*) FROM villages WHERE is_active = 1')->fetchColumn()
    : 0;

echo "Imported provinces={$provinceCount}, cities={$cityCount}, villages={$villageCount}\n";
