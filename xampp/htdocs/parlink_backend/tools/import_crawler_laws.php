<?php

declare(strict_types=1);

/**
 * ایمپورت مقاوم قوانین از JSON کراولر.
 * - رد کردن source_idهای موجود
 * - افزایش max_allowed_packet
 * - reconnect در صورت MySQL gone away
 *
 *   php tools/import_crawler_laws.php --dir=C:\Parlink\majlis-laws-json
 */

$config = require dirname(__DIR__) . '/config/config.php';
$local = dirname(__DIR__) . '/config/config.local.php';
if (is_file($local)) {
    $config = array_replace_recursive($config, require $local);
}

require dirname(__DIR__) . '/utils/Jalali.php';
require dirname(__DIR__) . '/models/Law.php';

use Parlink\Models\Law;
use Parlink\Utils\Jalali;

$opts = getopt('', ['dir::', 'limit::', 'batch::']);
$dir = (string) ($opts['dir'] ?? 'C:\\Parlink\\majlis-laws-json');
$limit = isset($opts['limit']) ? max(0, (int) $opts['limit']) : 0;
$batchSize = isset($opts['batch']) ? max(20, (int) $opts['batch']) : 100;

if (!is_dir($dir)) {
    fwrite(STDERR, "DIR_NOT_FOUND: {$dir}\n");
    exit(1);
}

function connectPdo(array $config): PDO
{
    $db = $config['database'];
    $dsn = sprintf(
        'mysql:host=%s;port=%d;dbname=%s;charset=%s',
        $db['host'],
        $db['port'],
        $db['name'],
        $db['charset']
    );
    $pdo = new PDO($dsn, $db['username'], $db['password'], [
        PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
        PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
        PDO::ATTR_EMULATE_PREPARES => false,
        PDO::ATTR_TIMEOUT => 60,
    ]);
    $pdo->exec('SET NAMES utf8mb4 COLLATE utf8mb4_unicode_ci');
    try {
        $pdo->exec('SET SESSION max_allowed_packet = 67108864');
    } catch (Throwable) {
        // ignore if not permitted; GLOBAL may still help
    }
    try {
        $pdo->exec('SET GLOBAL max_allowed_packet = 67108864');
    } catch (Throwable) {
    }
    return $pdo;
}

function isGoneAway(Throwable $e): bool
{
    $m = $e->getMessage();
    return str_contains($m, '2006')
        || str_contains($m, 'gone away')
        || str_contains($m, 'Lost connection')
        || str_contains($m, 'server has gone away');
}

$pdo = connectPdo($config);
$laws = new Law($pdo);

echo "Loading existing source_ids...\n";
$existing = [];
$stmt = $pdo->query('SELECT source_id FROM laws');
while ($row = $stmt->fetch(PDO::FETCH_NUM)) {
    $existing[(string) $row[0]] = true;
}
echo 'existing=' . count($existing) . "\n";

$files = glob(rtrim($dir, '\\/') . DIRECTORY_SEPARATOR . '*.json') ?: [];
sort($files, SORT_STRING);
$totalFiles = count($files);
echo "files_total={$totalFiles}\n";

$ok = 0;
$skip = 0;
$fail = 0;
$started = microtime(true);
$inBatch = 0;
$pdo->beginTransaction();

foreach ($files as $path) {
    if ($limit > 0 && ($ok + $skip) >= $limit) {
        break;
    }

    $base = basename($path);
    $sourceId = pathinfo($base, PATHINFO_FILENAME);
    if (isset($existing[$sourceId])) {
        $skip++;
        continue;
    }

    $attempts = 0;
    while (true) {
        $attempts++;
        try {
            $raw = file_get_contents($path);
            if ($raw === false || $raw === '') {
                throw new RuntimeException('empty file');
            }
            // Drop extremely huge payloads that exceed packet even after bump
            if (strlen($raw) > 50 * 1024 * 1024) {
                throw new RuntimeException('file too large >50MB');
            }
            $json = json_decode($raw, true);
            if (!is_array($json) || empty($json['sourceId'])) {
                throw new RuntimeException('bad json');
            }

            $sid = (string) $json['sourceId'];
            if (isset($existing[$sid])) {
                $skip++;
                break;
            }

            $approvalJalali = null;
            if (!empty($json['approvalDateJalali'])) {
                $approvalJalali = Jalali::normalize((string) $json['approvalDateJalali']);
            }
            $announceJalali = null;
            if (!empty($json['announcementDateJalali'])) {
                $announceJalali = Jalali::normalize((string) $json['announcementDateJalali']);
            }

            $body = $json['bodyText'] ?? null;
            $bodyRaw = $json['bodyTextRaw'] ?? $body;
            // Soft-cap bodies to stay under packet limits (keep official text truncated note)
            $maxBody = 8 * 1024 * 1024;
            if (is_string($body) && strlen($body) > $maxBody) {
                $body = substr($body, 0, $maxBody) . "\n\n[…متن کامل کوتاه شد برای ذخیره…]";
            }
            if (is_string($bodyRaw) && strlen($bodyRaw) > $maxBody) {
                $bodyRaw = substr($bodyRaw, 0, $maxBody) . "\n\n[…متن کامل کوتاه شد برای ذخیره…]";
            }

            $row = [
                'sourceId' => $sid,
                'title' => (string) ($json['title'] ?? ''),
                'titleRaw' => $json['titleRaw'] ?? ($json['title'] ?? null),
                'subject' => $json['subject'] ?? null,
                'approvalDateJalali' => $approvalJalali,
                'approvalDateGregorian' => $approvalJalali !== null
                    ? Jalali::toGregorianDate($approvalJalali)
                    : null,
                'announcementDateJalali' => $announceJalali,
                'announcementNumber' => $json['announcementNumber'] ?? null,
                'gazetteNumber' => $json['gazetteNumber'] ?? null,
                'approvingAuthority' => $json['approvingAuthority'] ?? null,
                'status' => $json['status'] ?? null,
                'summary' => $json['summary'] ?? null,
                'bodyText' => $body,
                'bodyTextRaw' => $bodyRaw,
                'textRewrittenAt' => null,
                'sourceUrl' => (string) ($json['sourceUrl'] ?? ''),
                'printUrl' => (string) ($json['printUrl'] ?? ''),
                'scrapedAt' => (string) ($json['scrapedAt'] ?? date('Y-m-d H:i:s')),
            ];
            if ($row['title'] === '' && is_string($row['titleRaw'])) {
                $row['title'] = $row['titleRaw'];
            }
            if ($row['sourceUrl'] === '') {
                $row['sourceUrl'] = 'https://rc.majlis.ir/fa/law/show/' . $sid;
            }

            $laws->upsert($row);
            $existing[$sid] = true;
            $ok++;
            $inBatch++;

            if ($inBatch >= $batchSize) {
                $pdo->commit();
                $pdo->beginTransaction();
                $inBatch = 0;
                $elapsed = max(0.001, microtime(true) - $started);
                echo sprintf(
                    "progress ok=%d skip=%d fail=%d rate=%d/s file=%s\n",
                    $ok,
                    $skip,
                    $fail,
                    (int) round($ok / $elapsed),
                    $base
                );
            }
            break;
        } catch (Throwable $e) {
            if (isGoneAway($e) && $attempts < 3) {
                fwrite(STDERR, "RECONNECT after: {$e->getMessage()}\n");
                try {
                    if ($pdo->inTransaction()) {
                        $pdo->rollBack();
                    }
                } catch (Throwable) {
                }
                sleep(2);
                $pdo = connectPdo($config);
                $laws = new Law($pdo);
                $pdo->beginTransaction();
                $inBatch = 0;
                continue;
            }
            $fail++;
            fwrite(STDERR, "FAIL {$base}: {$e->getMessage()}\n");
            try {
                if (!$pdo->inTransaction()) {
                    $pdo->beginTransaction();
                    $inBatch = 0;
                }
            } catch (Throwable) {
                $pdo = connectPdo($config);
                $laws = new Law($pdo);
                $pdo->beginTransaction();
                $inBatch = 0;
            }
            break;
        }
    }
}

try {
    if ($pdo->inTransaction()) {
        $pdo->commit();
    }
} catch (Throwable $e) {
    fwrite(STDERR, 'FINAL_COMMIT: ' . $e->getMessage() . "\n");
    $pdo = connectPdo($config);
}

$count = (int) $pdo->query('SELECT COUNT(*) FROM laws')->fetchColumn();
echo sprintf(
    "DONE ok=%d skip=%d fail=%d elapsed=%.1fs db_laws_total=%d\n",
    $ok,
    $skip,
    $fail,
    microtime(true) - $started,
    $count
);
