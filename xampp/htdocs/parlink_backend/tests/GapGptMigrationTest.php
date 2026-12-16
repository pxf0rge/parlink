<?php

declare(strict_types=1);

/**
 * GapGPT-Only Migration & Feature Verification Test Suite (P0.5).
 *
 * Tests:
 * 1. Valid GapGPT authentication & JSON output via GapGptClient
 * 2. Invalid authentication (401)
 * 3. Missing credentials (503 GAPGPT_API_KEY_NOT_CONFIGURED)
 * 4. Invalid model handling (4xx, no fallback to another provider)
 * 5. SharafAiService::generate() with live GapGPT ('engine' => 'gapgpt')
 * 6. SharafAiService::generate() explicit error when GapGPT key missing (no fabricated fallback)
 * 7. GapGptClient::chatComplete() backward-compatibility wrapper for Law/Rep services
 */

require_once __DIR__ . '/../core/Database.php';
require_once __DIR__ . '/../services/GapGptClient.php';
require_once __DIR__ . '/../services/SharafAiService.php';
require_once __DIR__ . '/../services/LawTextRewriter.php';
require_once __DIR__ . '/../services/ReportTextRewriter.php';

use Parlink\Core\Database;
use Parlink\Services\GapGptClient;
use Parlink\Services\SharafAiService;
use Parlink\Services\LawTextRewriter;
use Parlink\Services\ReportTextRewriter;

final class GapGptTestFailure extends RuntimeException {}

function gAssert(bool $cond, string $msg): void
{
    if (!$cond) {
        throw new GapGptTestFailure($msg);
    }
}

$config = require __DIR__ . '/../config/config.php';
if (is_file(__DIR__ . '/../config/config.local.php')) {
    $config = array_replace_recursive($config, require __DIR__ . '/../config/config.local.php');
}

$passed = 0;
$failed = 0;
$results = [];

$run = static function (string $name, callable $fn) use (&$passed, &$failed, &$results): void {
    try {
        $fn();
        $passed++;
        $results[] = "[PASS] {$name}";
    } catch (Throwable $e) {
        $failed++;
        $results[] = "[FAIL] {$name}: " . $e->getMessage();
    }
};

$run('GapGptClient: Valid authentication & Persian JSON output', function () use ($config) {
    $client = new GapGptClient($config);
    $raw = $client->chat([
        ['role' => 'system', 'content' => 'Return valid JSON only with key "status" = "ok".'],
        ['role' => 'user', 'content' => 'Ping'],
    ], 'gpt-4o-mini', 64);

    $clean = preg_replace('/^```(?:json)?\s*/i', '', trim($raw));
    $clean = preg_replace('/\s*```$/', '', (string) $clean);
    $decoded = json_decode((string) $clean, true);
    gAssert(is_array($decoded) && ($decoded['status'] ?? '') === 'ok', 'Expected JSON {"status":"ok"}, got: ' . $raw);
});

$run('GapGptClient: Invalid authentication throws 401/403 without fallback', function () use ($config) {
    $badCfg = $config;
    $badCfg['ai']['api_key'] = 'sk-invalid-audit-key-0000';
    $badCfg['ai']['max_retries'] = 0;
    putenv('GAPGPT_API_KEY=');
    unset($_ENV['GAPGPT_API_KEY']);

    $client = new GapGptClient($badCfg);
    $threw = false;
    try {
        $client->chat([['role' => 'user', 'content' => 'ping']], null, 16);
    } catch (RuntimeException $e) {
        $threw = str_contains($e->getMessage(), 'GAPGPT_AUTH_FAILED');
    }
    gAssert($threw, 'Expected GAPGPT_AUTH_FAILED for invalid key');
});

$run('GapGptClient: Missing credentials throws 503 GAPGPT_API_KEY_NOT_CONFIGURED', function () use ($config) {
    $emptyCfg = $config;
    $emptyCfg['ai']['api_key'] = '';
    putenv('GAPGPT_API_KEY=');
    unset($_ENV['GAPGPT_API_KEY']);

    $client = new GapGptClient($emptyCfg);
    $threw = false;
    try {
        $client->chat([['role' => 'user', 'content' => 'ping']], null, 16);
    } catch (RuntimeException $e) {
        $threw = $e->getMessage() === 'GAPGPT_API_KEY_NOT_CONFIGURED' && $e->getCode() === 503;
    }
    gAssert($threw, 'Expected GAPGPT_API_KEY_NOT_CONFIGURED (503)');
});

$run('GapGptClient: Invalid model throws explicit GapGPT error without fallback', function () use ($config) {
    $badModelCfg = $config;
    $badModelCfg['ai']['max_retries'] = 0;
    $client = new GapGptClient($badModelCfg);
    $threw = false;
    try {
        $client->chat([['role' => 'user', 'content' => 'ping']], 'nonexistent-gapgpt-model-xyz', 16);
    } catch (RuntimeException $e) {
        $threw = str_contains($e->getMessage(), 'GAPGPT_');
    }
    gAssert($threw, 'Expected explicit GAPGPT_* error for invalid model');
});

$run('GapGptClient: chatComplete() wrapper works for Law/Rep services', function () use ($config) {
    $client = new GapGptClient($config);
    $reply = $client->chatComplete([['role' => 'user', 'content' => 'Reply with OK only.']], ['max_tokens' => 16]);
    gAssert(is_string($reply) && trim($reply) !== '', 'Expected non-empty reply from chatComplete()');
});

$pdo = Database::connection($config);
$suffix = bin2hex(random_bytes(4));
$testUserId = 0;
try {
    $pdo->prepare(
        'INSERT INTO sharaf_users (phone, role_id, full_name, organization, job_title, focus_area, impact_score)
         VALUES (:p, "academia", "تست GapGPT", "دانشگاه تست", "استاد", "آب", 0)'
    )->execute(['p' => '0998111' . $suffix]);
    $testUserId = (int) $pdo->lastInsertId();

    $run('SharafAiService: generate() uses GapGPT and returns structured JSON (engine=gapgpt)', function () use ($pdo, $config, $testUserId) {
        $svc = new SharafAiService($pdo, $config);
        $res = $svc->generate($testUserId, [
            'issue_id' => 'water',
            'mode' => 0,
            'topic' => 'مدیریت مصرف آب مدارس',
            'text' => 'فرسودگی شیرآلات در مدارس باعث هدررفت روزانه آب می‌شود و نیاز به نصب تجهیزات کاهنده فشار دارد.',
            'role_id' => 'academia',
        ]);
        gAssert(($res['success'] ?? false) === true, 'Expected success=true');
        gAssert(($res['result']['engine'] ?? '') === 'gapgpt', 'Expected engine=gapgpt');
        gAssert(!empty($res['result']['structured_title']), 'Expected non-empty structured_title');
        gAssert(!empty($res['result']['key_points']) && is_array($res['result']['key_points']), 'Expected key_points array');
    });

    $run('SharafAiService: Missing GapGPT key throws explicit error (no fabricated fallback)', function () use ($pdo, $config, $testUserId) {
        $emptyCfg = $config;
        $emptyCfg['ai']['api_key'] = '';
        putenv('GAPGPT_API_KEY=');
        unset($_ENV['GAPGPT_API_KEY']);
        $svc = new SharafAiService($pdo, $emptyCfg);
        $threw = false;
        try {
            $svc->generate($testUserId, [
                'issue_id' => 'water',
                'mode' => 0,
                'topic' => 'تست نبود کلید',
                'text' => 'متن تست برای بررسی عدم تولید پاسخ ساختگی.',
            ]);
        } catch (RuntimeException $e) {
            $threw = $e->getCode() === 503;
        }
        gAssert($threw, 'Expected RuntimeException (503) instead of fabricated heuristic fallback');
    });

    $run('SharafAiController: Propagates HTTP 503 AI_SERVICE_UNAVAILABLE when GapGPT unconfigured', function () use ($testUserId) {
        $script = <<<'PHP'
namespace Parlink\Utils {
    final class Request {
        public static function jsonBody(): array {
            return ['topic' => 'تست', 'text' => 'متن تست برای ۵۰۳'];
        }
    }
}
namespace {
    require 'c:/Parlink/xampp/htdocs/parlink_backend/core/Database.php';
    require 'c:/Parlink/xampp/htdocs/parlink_backend/core/Response.php';
    require 'c:/Parlink/xampp/htdocs/parlink_backend/services/GapGptClient.php';
    require 'c:/Parlink/xampp/htdocs/parlink_backend/services/SharafAiService.php';
    require 'c:/Parlink/xampp/htdocs/parlink_backend/api/Sharaf/SharafAiController.php';
    register_shutdown_function(static function (): void {
        echo "\nHTTP_STATUS=" . http_response_code();
    });
    $cfg = require 'c:/Parlink/xampp/htdocs/parlink_backend/config/config.php';
    $cfg['ai']['api_key'] = '';
    putenv('GAPGPT_API_KEY=');
    unset($_ENV['GAPGPT_API_KEY']);
    $pdo = \Parlink\Core\Database::connection($cfg);
    $ctrl = new \Parlink\Api\Sharaf\SharafAiController($pdo, $cfg);
    $ctrl->generate(['id' => (int) $argv[1], 'role_id' => 'academia']);
}
PHP;
        $tmpFile = tempnam(sys_get_temp_dir(), 'p061_');
        file_put_contents($tmpFile, "<?php\n" . $script);
        $cmd = escapeshellarg(PHP_BINARY) . ' ' . escapeshellarg($tmpFile) . ' ' . $testUserId;
        $out = (string) shell_exec($cmd);
        @unlink($tmpFile);
        $lines = explode("\n", trim($out));
        $jsonLine = $lines[0] ?? '';
        $statusLine = $lines[1] ?? '';
        $decoded = json_decode($jsonLine, true);
        gAssert(is_array($decoded) && ($decoded['code'] ?? '') === 'AI_SERVICE_UNAVAILABLE', 'Expected AI_SERVICE_UNAVAILABLE JSON, got: ' . $out);
        gAssert($statusLine === 'HTTP_STATUS=503', 'Expected HTTP_STATUS=503, got: ' . $statusLine);
    });

    $run('Rewriters: Centralized GAPGPT_API_KEY env resolution & missing key behavior', function () use ($config) {
        $emptyCfg = $config;
        $emptyCfg['ai']['api_key'] = '';
        putenv('GAPGPT_API_KEY=');
        unset($_ENV['GAPGPT_API_KEY']);

        $clientMissing = new GapGptClient($emptyCfg);
        $lawMissing = new LawTextRewriter($emptyCfg, $clientMissing);
        $repMissing = new ReportTextRewriter($emptyCfg, $clientMissing);
        gAssert(!$lawMissing->isEnabled(), 'LawTextRewriter must be disabled when key missing');
        gAssert(!$repMissing->isEnabled(), 'ReportTextRewriter must be disabled when key missing');

        $lawThrew = false;
        try {
            $lawMissing->rewrite('عنوان', 'متن قانون');
        } catch (RuntimeException $e) {
            $lawThrew = $e->getMessage() === 'AI_NOT_CONFIGURED';
        }
        gAssert($lawThrew, 'LawTextRewriter must throw AI_NOT_CONFIGURED when disabled');

        putenv('GAPGPT_API_KEY=sk-env-resolution-test-only');
        $clientEnv = new GapGptClient($emptyCfg);
        $lawEnv = new LawTextRewriter($emptyCfg, $clientEnv);
        $repEnv = new ReportTextRewriter($emptyCfg, $clientEnv);
        gAssert($lawEnv->isEnabled(), 'LawTextRewriter must detect GAPGPT_API_KEY from env');
        gAssert($repEnv->isEnabled(), 'ReportTextRewriter must detect GAPGPT_API_KEY from env');
        putenv('GAPGPT_API_KEY=');
    });
} finally {
    if ($testUserId > 0) {
        $pdo->prepare('DELETE FROM sharaf_ai_drafts WHERE user_id = :u')->execute(['u' => $testUserId]);
        $pdo->prepare('DELETE FROM sharaf_users WHERE id = :u')->execute(['u' => $testUserId]);
    }
}

foreach ($results as $line) {
    echo $line . "\n";
}
echo "\nSummary: {$passed} passed, {$failed} failed.\n";
exit($failed > 0 ? 1 : 0);
