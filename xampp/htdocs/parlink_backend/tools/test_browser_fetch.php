<?php

declare(strict_types=1);

$app = require dirname(__DIR__) . '/bootstrap.php';
$fetcher = new \Parlink\Utils\BrowserFetcher($app['config']);
try {
    $html = $fetcher->get('https://rc.majlis.ir/fa/law');
    $title = preg_match('#<title>(.*?)</title>#si', $html, $m) === 1 ? trim(html_entity_decode(strip_tags($m[1]))) : '';
    $ids = preg_match_all('#/fa/law/(?:show|print_version)/(\d+)#', $html, $matches);
    echo json_encode([
        'ok' => true,
        'length' => strlen($html),
        'title' => $title,
        'lawIds' => array_values(array_unique($matches[1] ?? [])),
        'challenge' => str_contains($html, '__arcsjs'),
    ], JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES) . PHP_EOL;
} finally {
    $fetcher->close();
}
