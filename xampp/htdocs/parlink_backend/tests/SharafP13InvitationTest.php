<?php

declare(strict_types=1);

/**
 * Automated P1.3 Targeted Workgroup Invitation Test Suite.
 *
 * Usage: c:\Parlink\xampp\php\php.exe c:\Parlink\xampp\htdocs\parlink_backend\tests\SharafP13InvitationTest.php
 */

require_once __DIR__ . '/../core/Database.php';
require_once __DIR__ . '/../services/SharafWorkgroupInvitationService.php';
require_once __DIR__ . '/../services/SharafInvitationService.php';
require_once __DIR__ . '/../models/SharafInvitation.php';
require_once __DIR__ . '/../models/SharafCollaboration.php';
require_once __DIR__ . '/../models/SharafUser.php';

use Parlink\Core\Database;
use Parlink\Services\SharafWorkgroupInvitationService;
use Parlink\Services\SharafInvitationService;

final class P13TestFailure extends RuntimeException {}

function p13Assert(bool $cond, string $msg): void
{
    if (!$cond) {
        throw new P13TestFailure($msg);
    }
}

// 1. Run idempotent P1.3 migration
require_once __DIR__ . '/../database/run_sharaf_p1_3_migration.php';
echo "\n--- Running Sharaf P1.3 Targeted Workgroup Invitation Tests ---\n";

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
$testIssueId = 'p13_issue_' . $suffix;
$wgActiveId = 0;
$wgOtherId = 0;
$wgArchivedId = 0;
$lead1Id = 0;
$lead2Id = 0;
$userAId = 0;
$userBId = 0;
$userSuspendedId = 0;
$issueInvId = 0;

try {
    $pdo->prepare(
        'INSERT INTO sharaf_issues (id, title_fa, subtitle_fa, commission_name, description_fa, priority_level, is_active)
         VALUES (:id, "مسئله تست P1.3", "زیرعنوان", "کمیسیون", "توضیحات", "high", 1)'
    )->execute(['id' => $testIssueId]);

    $insUser = $pdo->prepare(
        'INSERT INTO sharaf_users (phone, role_id, full_name, organization, job_title, focus_area, impact_score)
         VALUES (:p, :r, :n, "تست", "سمت", "آب", 0)'
    );
    $insUser->execute(['p' => '0995301' . $suffix, 'r' => 'workgroup_lead', 'n' => 'سرگروه ۱']);
    $lead1Id = (int) $pdo->lastInsertId();

    $insUser->execute(['p' => '0995302' . $suffix, 'r' => 'workgroup_lead', 'n' => 'سرگروه ۲']);
    $lead2Id = (int) $pdo->lastInsertId();

    $insUser->execute(['p' => '0995303' . $suffix, 'r' => 'academia', 'n' => 'کاربر الف']);
    $userAId = (int) $pdo->lastInsertId();

    $insUser->execute(['p' => '0995304' . $suffix, 'r' => 'expert', 'n' => 'کاربر ب']);
    $userBId = (int) $pdo->lastInsertId();

    $insUser->execute(['p' => '0995305' . $suffix, 'r' => 'student', 'n' => 'کاربر تعلیق']);
    $userSuspendedId = (int) $pdo->lastInsertId();

    $insWg = $pdo->prepare(
        'INSERT INTO sharaf_workgroups (issue_id, name_fa, lead_name, lead_user_id, status)
         VALUES (:i, :n, :ln, :lu, :s)'
    );
    $insWg->execute(['i' => $testIssueId, 'n' => 'کارگروه ۱', 'ln' => 'سرگروه ۱', 'lu' => $lead1Id, 's' => 'active']);
    $wgActiveId = (int) $pdo->lastInsertId();

    $insWg->execute(['i' => $testIssueId, 'n' => 'کارگروه ۲', 'ln' => 'سرگروه ۲', 'lu' => $lead2Id, 's' => 'active']);
    $wgOtherId = (int) $pdo->lastInsertId();

    $insWg->execute(['i' => $testIssueId, 'n' => 'کارگروه بایگانی', 'ln' => 'سرگروه ۱', 'lu' => $lead1Id, 's' => 'archived']);
    $wgArchivedId = (int) $pdo->lastInsertId();

    // Seed suspended membership for userSuspendedId in wgActiveId
    $pdo->prepare(
        'INSERT INTO sharaf_workgroup_members (workgroup_id, user_id, role, status) VALUES (:w, :u, "member", "suspended")'
    )->execute(['w' => $wgActiveId, 'u' => $userSuspendedId]);

    // Seed issue-level invitation for backward-compatibility check
    $pdo->prepare(
        'INSERT INTO sharaf_invitations (issue_id, target_role_id, title_fa, task_description_fa, required_skills, status)
         VALUES (:i, "academia", "دعوت مسئله", "شرح", "مهارت", "open")'
    )->execute(['i' => $testIssueId]);
    $issueInvId = (int) $pdo->lastInsertId();

    $svc = new SharafWorkgroupInvitationService($pdo);
    $lead1 = ['id' => $lead1Id, 'role_id' => 'workgroup_lead'];
    $lead2 = ['id' => $lead2Id, 'role_id' => 'workgroup_lead'];
    $userA = ['id' => $userAId, 'role_id' => 'academia'];
    $userB = ['id' => $userBId, 'role_id' => 'expert'];

    // =========================================================================
    // CREATION TESTS
    // =========================================================================
    $run('Creation: Rejects unauthenticated (401), nonexistent workgroup (404), nonexistent target (404)', function () use ($svc, $lead1, $userAId, $wgActiveId) {
        $c401 = 0;
        try {
            $svc->createInvitation([], $wgActiveId, ['target_user_id' => $userAId]);
        } catch (RuntimeException $e) {
            $c401 = (int) $e->getCode();
        }
        p13Assert($c401 === 401, 'Expected 401');

        $cWg404 = 0;
        try {
            $svc->createInvitation($lead1, 99999999, ['target_user_id' => $userAId]);
        } catch (RuntimeException $e) {
            $cWg404 = (int) $e->getCode();
        }
        p13Assert($cWg404 === 404, 'Expected 404 for nonexistent workgroup');

        $cUser404 = 0;
        try {
            $svc->createInvitation($lead1, $wgActiveId, ['target_user_id' => 99999999]);
        } catch (RuntimeException $e) {
            $cUser404 = (int) $e->getCode();
        }
        p13Assert($cUser404 === 404, 'Expected 404 for nonexistent target user');
    });

    $run('Creation: Rejects self-invite, invalid target_role (lead), and cross-workgroup leader (403)', function () use ($svc, $lead1, $lead2, $lead1Id, $userAId, $wgActiveId) {
        $threwSelf = false;
        try {
            $svc->createInvitation($lead1, $wgActiveId, ['target_user_id' => $lead1Id]);
        } catch (InvalidArgumentException) {
            $threwSelf = true;
        }
        p13Assert($threwSelf, 'Expected InvalidArgumentException on self-invite');

        $threwRole = false;
        try {
            $svc->createInvitation($lead1, $wgActiveId, ['target_user_id' => $userAId, 'target_role' => 'lead']);
        } catch (InvalidArgumentException) {
            $threwRole = true;
        }
        p13Assert($threwRole, 'Expected InvalidArgumentException when assigning lead via invitation');

        $c403 = 0;
        try {
            $svc->createInvitation($lead2, $wgActiveId, ['target_user_id' => $userAId]);
        } catch (RuntimeException $e) {
            $c403 = (int) $e->getCode();
        }
        p13Assert($c403 === 403, 'Expected 403 for leader of another workgroup');
    });

    $run('Creation: Rejects suspended member (403); valid invite succeeds & blocks duplicate pending (409)', function () use ($svc, $lead1, $userAId, $userSuspendedId, $wgActiveId) {
        $cSusp = 0;
        try {
            $svc->createInvitation($lead1, $wgActiveId, ['target_user_id' => $userSuspendedId]);
        } catch (RuntimeException $e) {
            $cSusp = (int) $e->getCode();
        }
        p13Assert($cSusp === 403, 'Expected 403 for suspended member');

        $inv = $svc->createInvitation($lead1, $wgActiveId, [
            'target_user_id' => $userAId,
            'target_role' => 'reviewer',
            'message' => 'دعوت به کارگروه تخصصی',
            'expires_in_days' => 5,
        ]);
        p13Assert((int) ($inv['id'] ?? 0) > 0 && ($inv['status'] ?? '') === 'pending', 'Expected pending invitation created');

        $cDup = 0;
        try {
            $svc->createInvitation($lead1, $wgActiveId, ['target_user_id' => $userAId]);
        } catch (RuntimeException $e) {
            $cDup = (int) $e->getCode();
        }
        p13Assert($cDup === 409, 'Expected 409 on duplicate pending invitation');
    });

    // =========================================================================
    // ACCEPTANCE, DECLINE & REVOCATION TESTS
    // =========================================================================
    $run('Acceptance: Wrong recipient rejected (403); correct recipient accepts once; global role untouched', function () use ($svc, $pdo, $lead1, $userA, $userB, $userAId, $wgActiveId) {
        $list = $svc->getMyInvitations($userAId, 'pending');
        p13Assert(count($list) === 1, 'Expected 1 pending invitation for userA');
        $invId = (int) $list[0]['id'];

        $cWrong = 0;
        try {
            $svc->acceptInvitation($userB, $invId);
        } catch (RuntimeException $e) {
            $cWrong = (int) $e->getCode();
        }
        p13Assert($cWrong === 403, 'Expected 403 when wrong user accepts');

        $res = $svc->acceptInvitation($userA, $invId);
        p13Assert(($res['invitation']['status'] ?? '') === 'accepted', 'Expected accepted status');
        p13Assert(($res['role'] ?? '') === 'reviewer', 'Expected reviewer role in workgroup');

        // Global role untouched
        $gStmt = $pdo->prepare('SELECT role_id FROM sharaf_users WHERE id = :id');
        $gStmt->execute(['id' => $userAId]);
        p13Assert($gStmt->fetchColumn() === 'academia', 'Global role must remain academia');

        // Repeat accept -> 409
        $cDupAcc = 0;
        try {
            $svc->acceptInvitation($userA, $invId);
        } catch (RuntimeException $e) {
            $cDupAcc = (int) $e->getCode();
        }
        p13Assert($cDupAcc === 409, 'Expected 409 on repeated acceptance');

        // Revoke after acceptance -> 409
        $cRevAcc = 0;
        try {
            $svc->revokeInvitation($lead1, $invId);
        } catch (RuntimeException $e) {
            $cRevAcc = (int) $e->getCode();
        }
        p13Assert($cRevAcc === 409, 'Expected 409 when revoking accepted invitation');

        // Inviting already active member -> 409
        $cActive = 0;
        try {
            $svc->createInvitation($lead1, $wgActiveId, ['target_user_id' => $userAId]);
        } catch (RuntimeException $e) {
            $cActive = (int) $e->getCode();
        }
        p13Assert($cActive === 409, 'Expected 409 when inviting active member');
    });

    $run('Decline & Revocation: Decline creates no membership; revoke enforces ownership & rejects repeat', function () use ($svc, $pdo, $lead1, $lead2, $userA, $userB, $userBId, $wgActiveId) {
        $invB = $svc->createInvitation($lead1, $wgActiveId, ['target_user_id' => $userBId]);
        $invBId = (int) $invB['id'];

        $cWrongDec = 0;
        try {
            $svc->declineInvitation($userA, $invBId);
        } catch (RuntimeException $e) {
            $cWrongDec = (int) $e->getCode();
        }
        p13Assert($cWrongDec === 403, 'Expected 403 when wrong user declines');

        $dec = $svc->declineInvitation($userB, $invBId);
        p13Assert(($dec['status'] ?? '') === 'declined', 'Expected declined status');

        $mStmt = $pdo->prepare('SELECT COUNT(*) FROM sharaf_workgroup_members WHERE workgroup_id = :w AND user_id = :u');
        $mStmt->execute(['w' => $wgActiveId, 'u' => $userBId]);
        p13Assert((int) $mStmt->fetchColumn() === 0, 'Decline must never create membership');

        // New invite to userB then revoke
        $invB2 = $svc->createInvitation($lead1, $wgActiveId, ['target_user_id' => $userBId]);
        $invB2Id = (int) $invB2['id'];

        $cUnauthRev = 0;
        try {
            $svc->revokeInvitation($lead2, $invB2Id);
        } catch (RuntimeException $e) {
            $cUnauthRev = (int) $e->getCode();
        }
        p13Assert($cUnauthRev === 403, 'Expected 403 when another leader revokes');

        $rev = $svc->revokeInvitation($lead1, $invB2Id);
        p13Assert(($rev['status'] ?? '') === 'revoked', 'Expected revoked status');

        $cRepRev = 0;
        try {
            $svc->revokeInvitation($lead1, $invB2Id);
        } catch (RuntimeException $e) {
            $cRepRev = (int) $e->getCode();
        }
        p13Assert($cRepRev === 409, 'Expected 409 on repeated revoke');

        $cAccRev = 0;
        try {
            $svc->acceptInvitation($userB, $invB2Id);
        } catch (RuntimeException $e) {
            $cAccRev = (int) $e->getCode();
        }
        p13Assert($cAccRev === 409, 'Expected 409 when accepting revoked invitation');
    });

    $run('Expiration & Compatibility: Expired invitation returns 410 and logs event; issue-level invitations intact', function () use ($svc, $pdo, $lead1, $userB, $userBId, $userAId, $wgActiveId, $issueInvId) {
        $invExp = $svc->createInvitation($lead1, $wgActiveId, ['target_user_id' => $userBId]);
        $invExpId = (int) $invExp['id'];
        // Backdate expires_at in DB to simulate elapsed time
        $pdo->prepare('UPDATE sharaf_workgroup_invitations SET expires_at = "2020-01-01 00:00:00" WHERE id = :id')
            ->execute(['id' => $invExpId]);

        $c410 = 0;
        try {
            $svc->acceptInvitation($userB, $invExpId);
        } catch (RuntimeException $e) {
            $c410 = (int) $e->getCode();
        }
        p13Assert($c410 === 410, 'Expected 410 for expired invitation, got ' . $c410);

        $actStmt = $pdo->prepare('SELECT DISTINCT event_type FROM sharaf_workgroup_activity_log WHERE workgroup_id = :w');
        $actStmt->execute(['w' => $wgActiveId]);
        $events = $actStmt->fetchAll(PDO::FETCH_COLUMN);
        foreach (['invitation_created', 'invitation_accepted', 'invitation_declined', 'invitation_revoked', 'invitation_expired'] as $ev) {
            p13Assert(in_array($ev, $events, true), "Missing activity log event: {$ev}");
        }

        // Issue-level invitation still works
        $issueInvSvc = new SharafInvitationService($pdo);
        $res = $issueInvSvc->respond($userAId, $issueInvId, 'accept');
        p13Assert(($res['join_status'] ?? '') === 'accepted', 'Issue-level invitation must stay compatible');
    });
} finally {
    if ($testIssueId !== '') {
        $pdo->prepare('DELETE FROM sharaf_issues WHERE id = :id')->execute(['id' => $testIssueId]);
    }
    foreach ([$lead1Id, $lead2Id, $userAId, $userBId, $userSuspendedId] as $uid) {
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
