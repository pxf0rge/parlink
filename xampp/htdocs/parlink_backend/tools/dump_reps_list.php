<?php

declare(strict_types=1);

$app = require dirname(__DIR__) . '/bootstrap.php';
$fetcher = new \Parlink\Utils\BrowserFetcher($app['config']);
$url = 'https://rc.majlis.ir/fa/parliament_member?keyword=&lu_period_no=36&lu_province=';
$path = sys_get_temp_dir() . DIRECTORY_SEPARATOR . 'parlink_reps_list.html';
try {
    $html = $fetcher->get($url);
    file_put_contents($path, $html);
    echo 'len=' . strlen($html) . " path=$path\n";
} finally {
    $fetcher->close();
}
