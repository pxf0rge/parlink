<?php

declare(strict_types=1);

$app = require dirname(__DIR__) . '/bootstrap.php';
$fetcher = new \Parlink\Utils\BrowserFetcher($app['config']);
$path = sys_get_temp_dir() . DIRECTORY_SEPARATOR . 'parlink_law_list.html';
try {
    $html = $fetcher->get('https://rc.majlis.ir/fa/law');
    file_put_contents($path, $html);
    echo 'len=' . strlen($html) . " path=$path\n";
} finally {
    $fetcher->close();
}
