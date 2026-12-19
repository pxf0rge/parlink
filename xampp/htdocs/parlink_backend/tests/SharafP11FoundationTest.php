<?php

declare(strict_types=1);

/**
 * Automated P1.1 Workgroup Foundation & Security Remediation Test Suite.
 *
 * Usage: php tests/SharafP11FoundationTest.php
 */

require_once __DIR__ . '/../core/Database.php';
require_once __DIR__ . '/../core/Response.php';
require_once __DIR__ . '/../models/SharafUser.php';
require_once __DIR__ . '/../models/SharafIssue.php';
require_once __DIR__ . '/../models/SharafInvitation.php';
require_once __DIR__ . '/../models/SharafCollaboration.php';
require_once __DIR__ . '/../models/SharafRecord.php';
require_once __DIR__ . '/../models/SharafFeedback.php';
require_once __DIR__ . '/../services/SharafInvitationService.php';
require_once __DIR__ . '/../services/SharafIssueService.php';

use Parlink\Core\Database;
use Parlink\Services\SharafInvitationService;
use Parlink\Services\SharafIssueService;

final class P11TestFailure extends RuntimeException {}

function p11Assert(bool $cond, string $msg): void
{
    if (!$cond) {
        throw new P11TestFailure($msg);
    }
}

function runPromoteSubprocess(array $actorUser, array $payload): array
{
    $backendRoot = realpath(__DIR__ . '/..');
    if ($backendRoot === false) {
        throw new P11TestFailure('Could not resolve backend root directory from ' . __DIR__);
    }
    $requiredFiles = [
        '/core/Database.php',
        '/core/Response.php',
        '/models/SharafUser.php',
        '/models/SharafPortfolioWork.php',
        '/models/SharafPost.php',
        '/models/SharafRecord.php',
        '/models/SharafCollaboration.php',
        '/services/SharafProfileService.php',
        '/api/sharaf/SharafProfileController.php',
        '/config/config.php',
    ];
    foreach ($requiredFiles as $rel) {
        if (!is_file($backendRoot . $rel)) {
            throw new P11TestFailure('Missing required backend file: ' . $backendRoot . $rel);
        }
    }
    if (!defined('PHP_BINARY') || PHP_BINARY === '' || !is_file(PHP_BINARY)) {
        throw new P11TestFailure('PHP_BINARY is not available for subprocess test');
    }
    $scriptTemplate = <<<'PHP'
namespace Parlink\Utils {
    final class Request {
        private static array $body = [];
        public static function setBody(array $b): void { self::$body = $b; }
        public static function jsonBody(): array { return self::$body; }
        public static function query(?string $key = null, mixed $default = null): mixed { return $default; }
    }
}
namespace {
    $base = __BACKEND_ROOT__;
    require $base . '/core/Database.php';
    require $base . '/core/Response.php';
    require $base . '/models/SharafUser.php';
    require $base . '/models/SharafPortfolioWork.php';
    require $base . '/models/SharafPost.php';
    require $base . '/models/SharafRecord.php';
    require $base . '/models/SharafCollaboration.php';
    require $base . '/services/SharafProfileService.php';
    require $base . '/api/sharaf/SharafProfileController.php';
    register_shutdown_function(static function (): void {
        echo "\nHTTP_STATUS=" . http_response_code();
    });
    $actor = json_decode(base64_decode($argv[1]), true);
    $body = json_decode(base64_decode($argv[2]), true);
    \Parlink\Utils\Request::setBody($body);
    $cfg = require $base . '/config/config.php';
    if (is_file($base . '/config/config.local.php')) {
        $cfg = array_replace_recursive($cfg, require $base . '/config/config.local.php');
    }
    $pdo = \Parlink\Core\Database::connection($cfg);
    $ctrl = new \Parlink\Api\Sharaf\SharafProfileController($pdo, $cfg);
    $ctrl->promoteRole($actor);
}
PHP;
    $script = str_replace('__BACKEND_ROOT__', var_export($backendRoot, true), $scriptTemplate);
    $tmp = tempnam(sys_get_temp_dir(), 'p11_');
    if ($tmp === false) {
        throw new P11TestFailure('Could not create temporary subprocess script');
    }
    file_put_contents($tmp, "<?php\n" . $script);
    $cmd = escapeshellarg(PHP_BINARY) . ' ' . escapeshellarg($tmp)
        . ' ' . escapeshellarg(base64_encode(json_encode($actorUser)))
        . ' ' . escapeshellarg(base64_encode(json_encode($payload)));
    $out = (string) shell_exec($cmd);
    @unlink($tmp);
    $lines = explode("\n", trim($out));
    $statusLine = array_pop($lines);
    $jsonOut = implode("\n", $lines);
    $status = str_starts_with((string) $statusLine, 'HTTP_STATUS=')
        ? (int) substr((string) $statusLine, 12)
        : 0;
    return [
        'status' => $status,
        'body' => json_decode($jsonOut, true) ?: [],
        'raw' => $out,
    ];
}

// 1. Run idempotent P1.1 migration
require_once __DIR__ . '/../database/run_sharaf_p1_1_migration.php';
echo "\n--- Running Sharaf P1.1 Foundation & Security Tests ---\n";

$config = require __DIR__ . '/../config/config.php';
if (is_file(__DIR__ . '/../config/config.local.php')) {
    $config = array_replace_recursive($config, require __DIR__ . '/../config/config.local.php');
}
$pdo = Database::connection($config);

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

$suffix = bin2hex(random_bytes(4));
$testIssueId = 'p11_issue_' . $suffix;
$wgId1 = 0;
$wgId2 = 0;
$leadUserId = 0;
$memberUserId = 0;
$studentUserId = 0;
$invOpenId = 0;
$invClosedId = 0;
$invExpiredId = 0;

try {
    $pdo->prepare(
        'INSERT INTO sharaf_issues (id, title_fa, subtitle_fa, commission_name, description_fa, priority_level, is_active)
         VALUES (:id, "مسئله تست P1.1", "زیرعنوان", "کمیسیون", "توضیحات", "high", 1)'
    )->execute(['id' => $testIssueId]);

    $insUser = $pdo->prepare(
        'INSERT INTO sharaf_users (phone, role_id, full_name, organization, job_title, focus_area, impact_score)
         VALUES (:p, :r, :n, "تست", "سمت", "آب", 0)'
    );
    $insUser->execute(['p' => '0997101' . $suffix, 'r' => 'workgroup_lead', 'n' => 'سرگروه تست']);
    $leadUserId = (int) $pdo->lastInsertId();

    $insUser->execute(['p' => '0997102' . $suffix, 'r' => 'university_prof', 'n' => 'استاد تست']);
    $memberUserId = (int) $pdo->lastInsertId();

    $insUser->execute(['p' => '0997103' . $suffix, 'r' => 'student', 'n' => 'دانشجو تست']);
    $studentUserId = (int) $pdo->lastInsertId();

    $insInv = $pdo->prepare(
        'INSERT INTO sharaf_invitations (issue_id, target_role_id, title_fa, task_description_fa, required_skills, status, expires_at)
         VALUES (:i, :r, :t, "شرح", "مهارت", :s, :e)'
    );
    $insInv->execute(['i' => $testIssueId, 'r' => 'academia', 't' => 'دعوت باز', 's' => 'open', 'e' => null]);
    $invOpenId = (int) $pdo->lastInsertId();

    $insInv->execute(['i' => $testIssueId, 'r' => 'academia', 't' => 'دعوت بسته', 's' => 'closed', 'e' => null]);
    $invClosedId = (int) $pdo->lastInsertId();

    $insInv->execute(['i' => $testIssueId, 'r' => 'academia', 't' => 'دعوت منقضی', 's' => 'open', 'e' => '2020-01-01 00:00:00']);
    $invExpiredId = (int) $pdo->lastInsertId();

    // =========================================================================
    // A. SECURITY TESTS — GLOBAL ROLE ESCALATION
    // =========================================================================
    $run('Security: workgroup_lead cannot modify global roles (HTTP 403)', function () use ($leadUserId, $memberUserId) {
        $res = runPromoteSubprocess(
            ['id' => $leadUserId, 'role_id' => 'workgroup_lead'],
            ['user_id' => $memberUserId, 'role_id' => 'workgroup_lead']
        );
        p11Assert($res['status'] === 403, 'Expected HTTP 403, got ' . $res['status'] . ' raw=' . $res['raw']);
        p11Assert(($res['body']['code'] ?? '') === 'FORBIDDEN', 'Expected FORBIDDEN code');
    });

    $run('Security: Normal member cannot modify global roles (HTTP 403)', function () use ($memberUserId, $studentUserId) {
        $res = runPromoteSubprocess(
            ['id' => $memberUserId, 'role_id' => 'university_prof'],
            ['user_id' => $studentUserId, 'role_id' => 'workgroup_lead']
        );
        p11Assert($res['status'] === 403, 'Expected HTTP 403');
    });

    $run('Security: Authorized admin retains legitimate global promoteRole (HTTP 200)', function () use ($pdo, $studentUserId) {
        $res = runPromoteSubprocess(
            ['id' => 1, 'role_id' => 'admin'],
            ['user_id' => $studentUserId, 'role_id' => 'specialist']
        );
        p11Assert($res['status'] === 200 && ($res['body']['success'] ?? false) === true, 'Expected HTTP 200 for admin');
        $roleStmt = $pdo->prepare('SELECT role_id FROM sharaf_users WHERE id = :id');
        $roleStmt->execute(['id' => $studentUserId]);
        p11Assert($roleStmt->fetchColumn() === 'specialist', 'Expected role updated to specialist');
        // Restore student role for subsequent invitation role mismatch test
        $pdo->prepare('UPDATE sharaf_users SET role_id = "student" WHERE id = :id')->execute(['id' => $studentUserId]);
    });

    // =========================================================================
    // B. SECURITY TESTS — INVITATION VALIDATION & ATOMICITY
    // =========================================================================
    $invService = new SharafInvitationService($pdo);

    $run('Invitation: Closed invitation cannot be accepted (409)', function () use ($invService, $memberUserId, $invClosedId) {
        $code = 0;
        try {
            $invService->respond($memberUserId, $invClosedId, 'accept');
        } catch (RuntimeException $e) {
            $code = (int) $e->getCode();
        }
        p11Assert($code === 409, 'Expected 409 for closed invitation, got ' . $code);
    });

    $run('Invitation: Expired invitation cannot be accepted (410)', function () use ($invService, $memberUserId, $invExpiredId) {
        $code = 0;
        try {
            $invService->respond($memberUserId, $invExpiredId, 'accept');
        } catch (RuntimeException $e) {
            $code = (int) $e->getCode();
        }
        p11Assert($code === 410, 'Expected 410 for expired invitation, got ' . $code);
    });

    $run('Invitation: Incompatible role cannot accept invitation (403)', function () use ($invService, $studentUserId, $invOpenId) {
        $code = 0;
        try {
            $invService->respond($studentUserId, $invOpenId, 'accept');
        } catch (RuntimeException $e) {
            $code = (int) $e->getCode();
        }
        p11Assert($code === 403, 'Expected 403 for role mismatch, got ' . $code);
    });

    $run('Invitation: Valid acceptance succeeds once and rejects repeat without double points', function () use ($invService, $pdo, $memberUserId, $invOpenId) {
        $res = $invService->respond($memberUserId, $invOpenId, 'accept');
        p11Assert(($res['success'] ?? false) === true && ($res['join_status'] ?? '') === 'accepted', 'Expected accepted');
        p11Assert((int) ($res['points_awarded'] ?? 0) === 10, 'Expected +10 points');

        $dupCode = 0;
        try {
            $invService->respond($memberUserId, $invOpenId, 'accept');
        } catch (RuntimeException $e) {
            $dupCode = (int) $e->getCode();
        }
        p11Assert($dupCode === 409, 'Expected 409 on repeat acceptance, got ' . $dupCode);

        $scoreStmt = $pdo->prepare('SELECT impact_score FROM sharaf_users WHERE id = :id');
        $scoreStmt->execute(['id' => $memberUserId]);
        p11Assert((int) $scoreStmt->fetchColumn() === 10, 'Impact score must stay 10 after repeat attempt');
    });

    // =========================================================================
    // C. DATABASE FOUNDATION TESTS
    // =========================================================================
    $run('Database: Workgroup owner FK works & NULL owner supported; invalid FK rejected', function () use ($pdo, $testIssueId, $leadUserId, &$wgId1, &$wgId2) {
        $stmt = $pdo->prepare(
            'INSERT INTO sharaf_workgroups (issue_id, name_fa, lead_name, lead_user_id, status)
             VALUES (:i, :n, :ln, :lu, "active")'
        );
        $stmt->execute(['i' => $testIssueId, 'n' => 'کارگروه ۱', 'ln' => 'سرگروه تست', 'lu' => $leadUserId]);
        $wgId1 = (int) $pdo->lastInsertId();

        $stmt->execute(['i' => $testIssueId, 'n' => 'کارگروه ۲ (بدون مالک)', 'ln' => 'نامشخص', 'lu' => null]);
        $wgId2 = (int) $pdo->lastInsertId();
        p11Assert($wgId1 > 0 && $wgId2 > 0, 'Both owned and unowned workgroups should insert');

        $fkRejected = false;
        try {
            $stmt->execute(['i' => $testIssueId, 'n' => 'کارگروه نامعتبر', 'ln' => 'خطا', 'lu' => 999999999]);
        } catch (PDOException) {
            $fkRejected = true;
        }
        p11Assert($fkRejected, 'Invalid lead_user_id FK must be rejected');
    });

    $run('Database: sharaf_workgroup_members prevents duplicates & supports independent workgroups', function () use ($pdo, &$wgId1, &$wgId2, $memberUserId) {
        $ins = $pdo->prepare(
            'INSERT INTO sharaf_workgroup_members (workgroup_id, user_id, role, status)
             VALUES (:w, :u, :r, :s)'
        );
        $ins->execute(['w' => $wgId1, 'u' => $memberUserId, 'r' => 'member', 's' => 'active']);
        $ins->execute(['w' => $wgId2, 'u' => $memberUserId, 'r' => 'reviewer', 's' => 'suspended']);

        $dupRejected = false;
        try {
            $ins->execute(['w' => $wgId1, 'u' => $memberUserId, 'r' => 'lead', 's' => 'active']);
        } catch (PDOException $e) {
            $dupRejected = str_starts_with((string) $e->getCode(), '23');
        }
        p11Assert($dupRejected, 'Duplicate membership in same workgroup must fail with SQLSTATE 23000');
    });

    $run('Database: sharaf_workgroup_activity_log records events & enforces FK', function () use ($pdo, &$wgId1, $leadUserId, $memberUserId) {
        $ins = $pdo->prepare(
            'INSERT INTO sharaf_workgroup_activity_log (workgroup_id, actor_user_id, event_type, target_user_id, metadata_json)
             VALUES (:w, :a, :e, :t, :m)'
        );
        $ins->execute([
            'w' => $wgId1,
            'a' => $leadUserId,
            'e' => 'member_added',
            't' => $memberUserId,
            'm' => json_encode(['role' => 'member']),
        ]);
        p11Assert((int) $pdo->lastInsertId() > 0, 'Activity event should insert cleanly');

        $fkRejected = false;
        try {
            $ins->execute(['w' => 999999999, 'a' => $leadUserId, 'e' => 'invalid', 't' => null, 'm' => null]);
        } catch (PDOException) {
            $fkRejected = true;
        }
        p11Assert($fkRejected, 'Invalid workgroup_id FK in activity log must be rejected');
    });

    $run('Compatibility: Existing issue-level collaboration workflow remains functional', function () use ($pdo, $studentUserId, $testIssueId) {
        $issueSvc = new SharafIssueService($pdo);
        $res = $issueSvc->applyForIssue($studentUserId, $testIssueId);
        p11Assert(($res['success'] ?? false) === true && ($res['join_status'] ?? '') === 'pending', 'Expected pending collaboration');
    });
} finally {
    if ($testIssueId !== '') {
        $pdo->prepare('DELETE FROM sharaf_issues WHERE id = :id')->execute(['id' => $testIssueId]);
    }
    foreach ([$leadUserId, $memberUserId, $studentUserId] as $uid) {
        if ($uid > 0) {
            $pdo->prepare('DELETE FROM sharaf_users WHERE id = :id')->execute(['id' => $uid]);
        }
    }
}

foreach ($results as $line) {
    echo $line . "\n";
}
echo "\nSummary: {$passed} passed, {$failed} failed.\n";
exit($failed > 0 ? 1 : 0);
