<?php

declare(strict_types=1);

$app = require dirname(__DIR__) . '/bootstrap.php';
$fetcher = new \Parlink\Utils\BrowserFetcher($app['config']);
$dir = sys_get_temp_dir();
try {
    foreach ([
        'print' => 'https://rc.majlis.ir/fa/law/print_version/1859503',
        'show' => 'https://rc.majlis.ir/fa/law/show/1859503',
    ] as $name => $url) {
        $html = $fetcher->get($url);
        file_put_contents($dir . DIRECTORY_SEPARATOR . "parlink_law_$name.html", $html);
        echo $name . ' len=' . strlen($html) . ' file=' . $dir . DIRECTORY_SEPARATOR . "parlink_law_$name.html" . PHP_EOL;
    }
} finally {
    $fetcher->close();
}
