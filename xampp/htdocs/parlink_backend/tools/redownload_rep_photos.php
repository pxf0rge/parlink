<?php

declare(strict_types=1);

/**
 * Re-download representative photos via browser (Cloudflare-safe).
 * Fixes HTML challenge pages that were previously saved as .jpg.
 */
$app = require dirname(__DIR__) . '/bootstrap.php';
$config = $app['config'];
$db = \Parlink\Core\Database::connection($config);

$rows = $db->query(
    'SELECT id, source_id, photo_source_url, photo_url
     FROM representatives
     WHERE photo_source_url IS NOT NULL AND photo_source_url <> ""
     ORDER BY id ASC'
)->fetchAll(PDO::FETCH_ASSOC);

$uploadDir = dirname(__DIR__) . '/uploads/representatives';
if (!is_dir($uploadDir) && !mkdir($uploadDir, 0775, true) && !is_dir($uploadDir)) {
    fwrite(STDERR, "Cannot create upload dir\n");
    exit(1);
}

$baseUrl = rtrim((string) ($config['public']['base_url'] ?? ''), '/');
$fetcher = new \Parlink\Utils\BrowserFetcher($config);

$ok = 0;
$fail = 0;
$total = count($rows);

try {
    // Warm Cloudflare cookies on the listing page first.
    $period = (int) ($config['representatives']['period_no'] ?? 36);
    $fetcher->get('https://rc.majlis.ir/fa/parliament_member?lu_period_no=' . $period);

    foreach ($rows as $i => $row) {
        $n = $i + 1;
        $sourceId = (string) $row['source_id'];
        $url = (string) $row['photo_source_url'];
        echo "[{$n}/{$total}] {$sourceId} … ";

        try {
            $binary = $fetcher->getBinary($url);
        } catch (Throwable $e) {
            echo 'FAIL ' . $e->getMessage() . PHP_EOL;
            $fail++;
            continue;
        }

        if ($binary === '' || str_starts_with(ltrim($binary), '<')) {
            echo "FAIL not-image\n";
            $fail++;
            continue;
        }

        $finfo = new finfo(FILEINFO_MIME_TYPE);
        $mime = $finfo->buffer($binary) ?: '';
        if (!str_starts_with($mime, 'image/')) {
            echo "FAIL mime={$mime}\n";
            $fail++;
            continue;
        }

        $ext = match ($mime) {
            'image/jpeg' => 'jpg',
            'image/png' => 'png',
            'image/webp' => 'webp',
            'image/gif' => 'gif',
            default => null,
        };
        if ($ext === null) {
            echo "FAIL unsupported={$mime}\n";
            $fail++;
            continue;
        }

        $filename = 'rep_' . preg_replace('/\D+/', '', $sourceId) . '.' . $ext;
        $target = $uploadDir . DIRECTORY_SEPARATOR . $filename;
        if (file_put_contents($target, $binary) === false) {
            echo "FAIL write\n";
            $fail++;
            continue;
        }

        $photoUrl = $baseUrl . '/uploads/representatives/' . $filename;
        $stmt = $db->prepare('UPDATE representatives SET photo_url = :u WHERE id = :id');
        $stmt->execute(['u' => $photoUrl, 'id' => $row['id']]);

        echo 'OK ' . strlen($binary) . " bytes\n";
        $ok++;
        usleep(250000);
    }
} finally {
    $fetcher->close();
}

echo json_encode([
    'success' => $fail === 0,
    'ok' => $ok,
    'fail' => $fail,
    'total' => $total,
], JSON_UNESCAPED_UNICODE) . PHP_EOL;
exit($fail > 0 && $ok === 0 ? 1 : 0);
