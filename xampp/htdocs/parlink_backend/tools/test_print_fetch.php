<?php

declare(strict_types=1);

$app = require dirname(__DIR__) . '/bootstrap.php';
$config = $app['config'];
$fetcher = new \Parlink\Utils\BrowserFetcher($config);
try {
    $html = $fetcher->get('https://rc.majlis.ir/fa/law/print_version/1859503');
    $scraper = new ReflectionClass(\Parlink\Services\MajlisLawScraper::class);
    echo json_encode([
        'length' => strlen($html),
        'challenge' => str_contains($html, '__arcsjs'),
        'hasApprove' => (bool) preg_match('/تاریخ تصویب/u', $html),
        'snippet' => mb_substr(trim(html_entity_decode(strip_tags($html))), 0, 400),
    ], JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES) . PHP_EOL;
} finally {
    $fetcher->close();
}
