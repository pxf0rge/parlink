#!/usr/bin/env php
<?php

declare(strict_types=1);

/**
 * Import provinces + cities from data/iran/*.json (sajaddp/list-of-cities-in-Iran).
 *
 * Usage: php tools/import_iran_cities.php
 */

$root = dirname(__DIR__);
$config = require $root . '/config/config.php';
$local = $root . '/config/config.local.php';
if (is_file($local)) {
    $config = array_replace_recursive($config, require $local);
}

$provincesPath = $root . '/data/iran/provinces.json';
$citiesPath = $root . '/data/iran/cities.json';

if (!is_file($provincesPath) || !is_file($citiesPath)) {
    fwrite(STDERR, "Missing data/iran/provinces.json or cities.json\n");
    exit(1);
}

$provinces = json_decode((string) file_get_contents($provincesPath), true, 512, JSON_THROW_ON_ERROR);
$cities = json_decode((string) file_get_contents($citiesPath), true, 512, JSON_THROW_ON_ERROR);

if (!is_array($provinces) || !is_array($cities)) {
    fwrite(STDERR, "Invalid JSON structure\n");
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

    foreach ($provinces as $index => $province) {
        $provinceStmt->execute([
            'id' => (int) $province['id'],
            'name' => (string) $province['name'],
            'slug' => (string) ($province['slug'] ?? $province['name']),
            'tel_prefix' => isset($province['tel_prefix']) ? (string) $province['tel_prefix'] : null,
        ]);
    }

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

    $pdo->commit();
} catch (Throwable $e) {
    $pdo->rollBack();
    fwrite(STDERR, 'Import failed: ' . $e->getMessage() . PHP_EOL);
    exit(1);
}

$provinceCount = (int) $pdo->query('SELECT COUNT(*) FROM provinces')->fetchColumn();
$cityCount = (int) $pdo->query('SELECT COUNT(*) FROM cities')->fetchColumn();

echo "Imported provinces={$provinceCount}, cities={$cityCount}\n";
