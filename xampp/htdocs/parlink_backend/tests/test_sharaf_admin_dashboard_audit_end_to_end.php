<?php

declare(strict_types=1);

namespace Parlink\Tests;

require_once __DIR__ . '/../core/Database.php';
require_once __DIR__ . '/../utils/Request.php';
require_once __DIR__ . '/../services/AdminDashboardService.php';
require_once __DIR__ . '/../services/AdminAuditService.php';

use Parlink\Core\Database;
use Parlink\Services\AdminAuditService;
use Parlink\Services\AdminDashboardService;
use Throwable;

$config = require __DIR__ . '/../config/config.php';
if (is_file(__DIR__ . '/../config/config.local.php')) {
    $config = array_replace_recursive($config, require __DIR__ . '/../config/config.local.php');
}

$db = Database::connection($config);

echo "==========================================================\n";
echo "   PARLINK SHARAF - ADMIN DASHBOARD & AUDIT E2E TESTS\n";
echo "==========================================================\n\n";

$passed = 0;
$failed = 0;
function assertDashAudit(string $label, bool $ok, string $detail = ''): void
{
    global $passed, $failed;
    if ($ok) {
        $passed++;
        echo "  [PASS] {$label}\n";
    } else {
        $failed++;
        echo "  [FAIL] {$label}" . ($detail !== '' ? " - {$detail}" : '') . "\n";
    }
}

$testAction = 'sharaf.e2e_test.audit_probe';
$cleanup = static function () use ($db, $testAction): void {
    $db->prepare('DELETE FROM admin_audit_logs WHERE action = ?')->execute([$testAction]);
};

set_error_handler(static function (int $severity, string $message, string $file, int $line): bool {
    throw new \ErrorException($message, 0, $severity, $file, $line);
});

try {
    $dashboard = new AdminDashboardService($db);
    $audit = new AdminAuditService($db);

    $cleanup();

    // 1. AdminDashboardService::summary exposes sharaf snapshot, queues, and sharaf roadmap modules
    $summary = $dashboard->summary();
    $sharaf = $summary['sharaf'] ?? [];
    $queues = $summary['queues'] ?? [];
    $roadmapIds = array_column($summary['roadmap'] ?? [], 'id');

    $requiredSharafKeys = [
        'membersTotal',
        'activeIssues',
        'recordsSubmittedPending',
        'studentMissionsPending',
        'pendingReviewTotal',
        'pendingCollaborations',
        'openInvitations',
        'approvedRecords',
        'parliamentPackets',
        'incorporatedPackets',
        'activeEvents',
        'workspaceMessages',
    ];
    $hasAllKeys = true;
    foreach ($requiredSharafKeys as $k) {
        if (!array_key_exists($k, $sharaf) || !is_int($sharaf[$k])) {
            $hasAllKeys = false;
            break;
        }
    }

    assertDashAudit(
        '1. AdminDashboardService::summary includes complete sharaf metrics, queues, and Sharaf roadmap entries',
        $hasAllKeys
        && array_key_exists('sharafRecordsPending', $queues)
        && array_key_exists('sharafStudentPending', $queues)
        && array_key_exists('sharafCollabsPending', $queues)
        && in_array('sharaf-members', $roadmapIds, true)
        && in_array('sharaf-parliament', $roadmapIds, true)
        && in_array('sharaf-school-missions', $roadmapIds, true)
        && in_array('sharaf-content', $roadmapIds, true),
        json_encode(['sharafKeys' => array_keys($sharaf), 'roadmapCount' => count($roadmapIds)])
    );

    // 2. AdminAuditService::record + list(['scope' => 'sharaf']) + secret masking
    $audit->record(
        ['id' => 1],
        $testAction,
        'sharaf_test_entity',
        null,
        ['note' => 'تست ممیزی شرف', 'token' => 'secret_should_be_stripped']
    );
    $sharafAuditList = $audit->list(['scope' => 'sharaf', 'q' => $testAction]);
    $allMatchingActionsSharaf = true;
    $foundProbe = null;
    foreach ($sharafAuditList['items'] ?? [] as $row) {
        if (!str_starts_with((string) ($row['action'] ?? ''), 'sharaf.')) {
            $allMatchingActionsSharaf = false;
        }
        if (($row['action'] ?? '') === $testAction) {
            $foundProbe = $row;
        }
    }

    $secOverview = $audit->securityOverview();

    assertDashAudit(
        '2. AdminAuditService logs Sharaf events, strips sensitive keys, and filters via scope=sharaf',
        $allMatchingActionsSharaf
        && $foundProbe !== null
        && (($foundProbe['meta']['note'] ?? '') === 'تست ممیزی شرف')
        && !isset($foundProbe['meta']['token'])
        && ((int) ($secOverview['auditTotal'] ?? 0)) >= 1,
        json_encode($foundProbe, JSON_UNESCAPED_UNICODE)
    );
} catch (Throwable $e) {
    $failed++;
    echo "  [FAIL] Unexpected exception: " . $e->getMessage() . "\n";
} finally {
    restore_error_handler();
    $cleanup();
}

echo "\n----------------------------------------------------------\n";
echo "Summary: Passed: {$passed}, Failed: {$failed}\n";
echo "----------------------------------------------------------\n";
exit($failed > 0 ? 1 : 0);
