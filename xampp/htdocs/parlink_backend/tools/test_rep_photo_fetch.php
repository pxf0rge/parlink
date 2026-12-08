<?php

declare(strict_types=1);

$app = require dirname(__DIR__) . '/bootstrap.php';
$fetcher = new \Parlink\Utils\BrowserFetcher($app['config']);
try {
    $fetcher->get('https://rc.majlis.ir/fa/parliament_member?lu_period_no=36');
    $binary = $fetcher->getBinary('https://rc.majlis.ir/rc-assets/pm/1061344183.1.jpg');
    $mime = (new finfo(FILEINFO_MIME_TYPE))->buffer($binary) ?: '';
    echo 'len=' . strlen($binary) . " mime={$mime}\n";
    $path = sys_get_temp_dir() . '/rep_test.jpg';
    file_put_contents($path, $binary);
    echo "saved=$path\n";
} catch (Throwable $e) {
    fwrite(STDERR, 'ERR ' . $e->getMessage() . PHP_EOL);
    exit(1);
} finally {
    $fetcher->close();
}
