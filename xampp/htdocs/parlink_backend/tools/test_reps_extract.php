<?php

declare(strict_types=1);

$app = require dirname(__DIR__) . '/bootstrap.php';
$html = file_get_contents(sys_get_temp_dir() . '/parlink_reps_list.html');
$scraper = new ReflectionClass(Parlink\Services\MajlisRepresentativeScraper::class);
$method = $scraper->getMethod('extractListItems');
$method->setAccessible(true);
$instance = new Parlink\Services\MajlisRepresentativeScraper(
    $app['config'],
    new Parlink\Models\Representative(Parlink\Core\Database::connection($app['config'])),
    new Parlink\Models\RepresentativeSyncRun(Parlink\Core\Database::connection($app['config'])),
);
$items = $method->invoke($instance, $html);
echo 'count=' . count($items) . PHP_EOL;
echo json_encode(array_slice($items, 0, 3), JSON_UNESCAPED_UNICODE | JSON_PRETTY_PRINT) . PHP_EOL;
