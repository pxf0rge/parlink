<?php

declare(strict_types=1);

/**
 * Automated P1.2 Workgroup Membership Application Test Suite.
 *
 * Usage: c:\Parlink\xampp\php\php.exe c:\Parlink\xampp\htdocs\parlink_backend\tests\SharafP12ApplicationTest.php
 */

require_once __DIR__ . '/../core/Database.php';
require_once __DIR__ . '/../services/SharafWorkgroupApplicationService.php';
require_once __DIR__ . '/../services/SharafIssueService.php';
require_once __DIR__ . '/../models/SharafIssue.php';
require_once __DIR__ . '/../models/SharafCollaboration.php';
require_once __DIR__ . '/../models/SharafInvitation.php';
require_once __DIR__ . '/../models/SharafRecord.php';
require_once __DIR__ . '/../models/SharafFeedback.php';

use Parlink\Core\Database;
use Parlink\Services\SharafWorkgroupApplicationService;
use Parlink\Services\SharafIssueService;

final class P12TestFailure extends RuntimeException {}

function p12Assert(bool $cond, string $msg): void
{
    if (!$cond) {
        throw new P12TestFailure($msg);
    }
}

// 1. Run idempotent P1.2 migration
require_once __DIR__ . '/../database/run_sharaf_p1_2_migration.php';
echo "\n--- Running Sharaf P1.2 Workgroup Application Tests ---\n";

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
$testIssueId = 'p12_issue_' . $suffix;
$wgActiveId = 0;
$wgOtherId = 0;
$wgArchivedId = 0;
$lead1Id = 0;
$lead2Id = 0;
$adminUserId = 0;
$applicant1Id = 0;
$applicant2Id = 0;

try {
    $pdo->prepare(
        'INSERT INTO sharaf_issues (id, title_fa, subtitle_fa, commission_name, description_fa, priority_level, is_active)
         VALUES (:id, "مسئله تست P1.2", "زیرعنوان", "کمیسیون", "توضیحات", "high", 1)'
    )->execute(['id' => $testIssueId]);

    $insUser = $pdo->prepare(
        'INSERT INTO sharaf_users (phone, role_id, full_name, organization, job_title, focus_area, impact_score)
         VALUES (:p, :r, :n, "تست", "سمت", "آب", 0)'
    );
    $insUser->execute(['p' => '0996201' . $suffix, 'r' => 'workgroup_lead', 'n' => 'سرگروه ۱']);
    $lead1Id = (int) $pdo->lastInsertId();

    $insUser->execute(['p' => '0996202' . $suffix, 'r' => 'workgroup_lead', 'n' => 'سرگروه ۲']);
    $lead2Id = (int) $pdo->lastInsertId();

    $insUser->execute(['p' => '0996205' . $suffix, 'r' => 'network_secretary', 'n' => 'دبیر شبکه تست']);
    $adminUserId = (int) $pdo->lastInsertId();

    $insUser->execute(['p' => '0996203' . $suffix, 'r' => 'academia', 'n' => 'متقاضی ۱']);
    $applicant1Id = (int) $pdo->lastInsertId();

    $insUser->execute(['p' => '0996204' . $suffix, 'r' => 'expert', 'n' => 'متقاضی ۲']);
    $applicant2Id = (int) $pdo->lastInsertId();

    $insWg = $pdo->prepare(
        'INSERT INTO sharaf_workgroups (issue_id, name_fa, lead_name, lead_user_id, status)
         VALUES (:i, :n, :ln, :lu, :s)'
    );
    $insWg->execute(['i' => $testIssueId, 'n' => 'کارگروه فعال ۱', 'ln' => 'سرگروه ۱', 'lu' => $lead1Id, 's' => 'active']);
    $wgActiveId = (int) $pdo->lastInsertId();

    $insWg->execute(['i' => $testIssueId, 'n' => 'کارگروه فعال ۲', 'ln' => 'سرگروه ۲', 'lu' => $lead2Id, 's' => 'active']);
    $wgOtherId = (int) $pdo->lastInsertId();

    $insWg->execute(['i' => $testIssueId, 'n' => 'کارگروه بایگانی', 'ln' => 'سرگروه ۱', 'lu' => $lead1Id, 's' => 'archived']);
    $wgArchivedId = (int) $pdo->lastInsertId();

    $svc = new SharafWorkgroupApplicationService($pdo);

    // =========================================================================
    // SUBMISSION TESTS
    // =========================================================================
    $run('Submission: Route requires sharafAuthMiddleware & service rejects unauthenticated (401)', function () use ($svc, $wgActiveId) {
        $idx = file_get_contents(__DIR__ . '/../index.php');
        p12Assert($idx !== false && str_contains($idx, "/api/sharaf/workgroups/{workgroup_id}/apply', static fn (array \$params) => \$sharafAuthMiddleware->handle"), 'Apply route must require auth');

        $code = 0;
        try {
            $svc->submitApplication([], $wgActiveId, ['message' => 'hi']);
        } catch (RuntimeException $e) {
            $code = (int) $e->getCode();
        }
        p12Assert($code === 401, 'Expected 401 for unauthenticated user');
    });

    $run('Submission: Nonexistent (404) & archived workgroup (422) rejected', function () use ($svc, $applicant1Id, $wgArchivedId) {
        $c404 = 0;
        try {
            $svc->submitApplication(['id' => $applicant1Id], 99999999, ['message' => 'test']);
        } catch (RuntimeException $e) {
            $c404 = (int) $e->getCode();
        }
        p12Assert($c404 === 404, 'Expected 404 for nonexistent workgroup');

        $c422 = 0;
        try {
            $svc->submitApplication(['id' => $applicant1Id], $wgArchivedId, ['message' => 'test']);
        } catch (RuntimeException $e) {
            $c422 = (int) $e->getCode();
        }
        p12Assert($c422 === 422, 'Expected 422 for archived workgroup');
    });

    $run('Submission: Rejects invalid input & attempt to submit for another user (403)', function () use ($svc, $applicant1Id, $applicant2Id, $wgActiveId) {
        $c403 = 0;
        try {
            $svc->submitApplication(['id' => $applicant1Id], $wgActiveId, ['user_id' => $applicant2Id, 'message' => 'spoof']);
        } catch (RuntimeException $e) {
            $c403 = (int) $e->getCode();
        }
        p12Assert($c403 === 403, 'Expected 403 when user_id != authenticated user');

        $threwInvalid = false;
        try {
            $svc->submitApplication(['id' => $applicant1Id], $wgActiveId, ['message' => ['array_not_allowed']]);
        } catch (InvalidArgumentException) {
            $threwInvalid = true;
        }
        p12Assert($threwInvalid, 'Expected InvalidArgumentException for non-string message');
    });

    $app1Id = 0;
    $run('Submission: Valid application succeeds & blocks duplicate pending application (409)', function () use ($svc, $applicant1Id, $wgActiveId, &$app1Id) {
        $app = $svc->submitApplication(['id' => $applicant1Id], $wgActiveId, ['message' => 'علاقه‌مند به همکاری پژوهشی هستم.']);
        $app1Id = (int) ($app['id'] ?? 0);
        p12Assert($app1Id > 0 && ($app['status'] ?? '') === 'pending', 'Expected pending application created');

        $dupCode = 0;
        try {
            $svc->submitApplication(['id' => $applicant1Id], $wgActiveId, ['message' => 'تکراری']);
        } catch (RuntimeException $e) {
            $dupCode = (int) $e->getCode();
        }
        p12Assert($dupCode === 409, 'Expected 409 on duplicate pending application');
    });

    // =========================================================================
    // REVIEW & AUTHORIZATION TESTS
    // =========================================================================
    $run('Review: Unauthorized member & leader of another workgroup rejected (403)', function () use ($svc, $applicant2Id, $lead2Id, $wgActiveId, &$app1Id) {
        $cMember = 0;
        try {
            $svc->listWorkgroupApplications(['id' => $applicant2Id, 'role_id' => 'expert'], $wgActiveId);
        } catch (RuntimeException $e) {
            $cMember = (int) $e->getCode();
        }
        p12Assert($cMember === 403, 'Expected 403 for ordinary member');

        $cOtherLead = 0;
        try {
            $svc->approveApplication(['id' => $lead2Id, 'role_id' => 'workgroup_lead'], $app1Id);
        } catch (RuntimeException $e) {
            $cOtherLead = (int) $e->getCode();
        }
        p12Assert($cOtherLead === 403, 'Expected 403 for leader of another workgroup (despite workgroup_lead role)');
    });

    $run('Review: Assigned leader approves application atomically; duplicate approve/reject rejected (409)', function () use ($svc, $pdo, $lead1Id, $applicant1Id, $wgActiveId, &$app1Id) {
        $res = $svc->approveApplication(['id' => $lead1Id, 'role_id' => 'workgroup_lead'], $app1Id);
        p12Assert(($res['application']['status'] ?? '') === 'approved', 'Expected approved status');
        p12Assert(($res['role'] ?? '') === 'member', 'Expected default role=member');

        // Duplicate approve -> 409
        $dupApprove = 0;
        try {
            $svc->approveApplication(['id' => $lead1Id, 'role_id' => 'workgroup_lead'], $app1Id);
        } catch (RuntimeException $e) {
            $dupApprove = (int) $e->getCode();
        }
        p12Assert($dupApprove === 409, 'Expected 409 on duplicate approval');

        // Duplicate reject -> 409
        $dupReject = 0;
        try {
            $svc->rejectApplication(['id' => $lead1Id, 'role_id' => 'workgroup_lead'], $app1Id, 'late');
        } catch (RuntimeException $e) {
            $dupReject = (int) $e->getCode();
        }
        p12Assert($dupReject === 409, 'Expected 409 on rejecting already approved application');

        // Active member cannot reapply -> 409
        $reapplyActive = 0;
        try {
            $svc->submitApplication(['id' => $applicant1Id], $wgActiveId, ['message' => 'دوباره']);
        } catch (RuntimeException $e) {
            $reapplyActive = (int) $e->getCode();
        }
        p12Assert($reapplyActive === 409, 'Expected 409 when active member applies again');

        // Exactly 1 active membership row
        $cntStmt = $pdo->prepare('SELECT COUNT(*) FROM sharaf_workgroup_members WHERE workgroup_id = :w AND user_id = :u AND status = "active"');
        $cntStmt->execute(['w' => $wgActiveId, 'u' => $applicant1Id]);
        p12Assert((int) $cntStmt->fetchColumn() === 1, 'Expected exactly 1 active membership');
    });

    $run('Review: Rejection never creates membership & allows reapplication; admin review works', function () use ($svc, $pdo, $adminUserId, $applicant2Id, $wgActiveId) {
        $app2 = $svc->submitApplication(['id' => $applicant2Id], $wgActiveId, ['message' => 'درخواست اول']);
        $app2Id = (int) $app2['id'];

        $rej = $svc->rejectApplication(['id' => $adminUserId, 'role_id' => 'network_secretary'], $app2Id, 'نیاز به تکمیل سابقه');
        p12Assert(($rej['status'] ?? '') === 'rejected', 'Expected rejected status');
        p12Assert(($rej['rejection_reason'] ?? '') === 'نیاز به تکمیل سابقه', 'Expected rejection_reason saved');

        $memStmt = $pdo->prepare('SELECT COUNT(*) FROM sharaf_workgroup_members WHERE workgroup_id = :w AND user_id = :u');
        $memStmt->execute(['w' => $wgActiveId, 'u' => $applicant2Id]);
        p12Assert((int) $memStmt->fetchColumn() === 0, 'Rejection must never create membership');

        // Reapply after rejection succeeds
        $reApp = $svc->submitApplication(['id' => $applicant2Id], $wgActiveId, ['message' => 'درخواست دوم پس از تکمیل']);
        p12Assert((int) $reApp['id'] > $app2Id && ($reApp['status'] ?? '') === 'pending', 'Reapplication after rejection must succeed');

        // Cancel by non-owner -> 403, cancel by owner -> cancelled
        $c403 = 0;
        try {
            $svc->cancelApplication(['id' => 999999], (int) $reApp['id']);
        } catch (RuntimeException $e) {
            $c403 = (int) $e->getCode();
        }
        p12Assert($c403 === 403, 'Expected 403 when non-owner tries to cancel');

        $cancelled = $svc->cancelApplication(['id' => $applicant2Id], (int) $reApp['id']);
        p12Assert(($cancelled['status'] ?? '') === 'cancelled', 'Expected cancelled status');
    });

    // =========================================================================
    // DATA INTEGRITY: REJOIN AFTER LEAVING & HISTORICAL PRESERVATION
    // =========================================================================
    $run('Data Integrity: Reapplication after leaving preserves historical membership row', function () use ($svc, $pdo, $lead1Id, $applicant1Id, $wgActiveId) {
        // Simulate applicant1 leaving the workgroup
        $pdo->prepare('UPDATE sharaf_workgroup_members SET status = "left" WHERE workgroup_id = :w AND user_id = :u AND status = "active"')
            ->execute(['w' => $wgActiveId, 'u' => $applicant1Id]);

        $rejoinApp = $svc->submitApplication(['id' => $applicant1Id], $wgActiveId, ['message' => 'بازگشت مجدد']);
        $svc->approveApplication(['id' => $lead1Id, 'role_id' => 'workgroup_lead'], (int) $rejoinApp['id']);

        $histStmt = $pdo->prepare('SELECT status FROM sharaf_workgroup_members WHERE workgroup_id = :w AND user_id = :u ORDER BY id ASC');
        $histStmt->execute(['w' => $wgActiveId, 'u' => $applicant1Id]);
        $statuses = $histStmt->fetchAll(PDO::FETCH_COLUMN);
        p12Assert($statuses === ['left', 'active'], 'Expected historical left row preserved alongside new active row, got: ' . json_encode($statuses));
    });

    $run('Data Integrity: Activity log records all lifecycle events & issue collaboration stays compatible', function () use ($pdo, $wgActiveId, $applicant2Id, $testIssueId) {
        $actStmt = $pdo->prepare('SELECT DISTINCT event_type FROM sharaf_workgroup_activity_log WHERE workgroup_id = :w');
        $actStmt->execute(['w' => $wgActiveId]);
        $events = $actStmt->fetchAll(PDO::FETCH_COLUMN);
        foreach (['application_submitted', 'application_approved', 'application_rejected', 'application_cancelled'] as $ev) {
            p12Assert(in_array($ev, $events, true), "Missing activity log event: {$ev}");
        }

        $issueSvc = new SharafIssueService($pdo);
        $res = $issueSvc->applyForIssue($applicant2Id, $testIssueId);
        p12Assert(($res['success'] ?? false) === true && ($res['join_status'] ?? '') === 'pending', 'Issue collaboration must remain compatible');
    });
} finally {
    if ($testIssueId !== '') {
        $pdo->prepare('DELETE FROM sharaf_issues WHERE id = :id')->execute(['id' => $testIssueId]);
    }
    foreach ([$lead1Id, $lead2Id, $adminUserId, $applicant1Id, $applicant2Id] as $uid) {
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
