<?php

declare(strict_types=1);

/**
 * Automated P1.4 Workgroup Member, Leadership & Lifecycle Management Test Suite.
 *
 * Usage: c:\Parlink\xampp\php\php.exe c:\Parlink\xampp\htdocs\parlink_backend\tests\SharafP14ManagementTest.php
 */

require_once __DIR__ . '/../core/Database.php';
require_once __DIR__ . '/../services/SharafWorkgroupManagementService.php';
require_once __DIR__ . '/../services/SharafWorkgroupApplicationService.php';
require_once __DIR__ . '/../services/SharafWorkgroupInvitationService.php';

use Parlink\Core\Database;
use Parlink\Services\SharafWorkgroupManagementService;
use Parlink\Services\SharafWorkgroupApplicationService;
use Parlink\Services\SharafWorkgroupInvitationService;

final class P14TestFailure extends RuntimeException {}

function p14Assert(bool $cond, string $msg): void
{
    if (!$cond) {
        throw new P14TestFailure($msg);
    }
}

// 1. Run idempotent P1.4 migration
require_once __DIR__ . '/../database/run_sharaf_p1_4_migration.php';
echo "\n--- Running Sharaf P1.4 Member & Leadership Management Tests ---\n";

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
$testIssueId = 'p14_issue_' . $suffix;
$wgId = 0;
$wgOtherId = 0;
$lead1Id = 0;
$lead2Id = 0;
$member1Id = 0;
$member2Id = 0;
$outsiderId = 0;

try {
    $pdo->prepare(
        'INSERT INTO sharaf_issues (id, title_fa, subtitle_fa, commission_name, description_fa, priority_level, is_active)
         VALUES (:id, "مسئله تست P1.4", "زیرعنوان", "کمیسیون", "توضیحات", "high", 1)'
    )->execute(['id' => $testIssueId]);

    $insUser = $pdo->prepare(
        'INSERT INTO sharaf_users (phone, role_id, full_name, organization, job_title, focus_area, impact_score)
         VALUES (:p, :r, :n, "تست", "سمت", "آب", 0)'
    );
    $insUser->execute(['p' => '0994401' . $suffix, 'r' => 'workgroup_lead', 'n' => 'سرگروه ۱']);
    $lead1Id = (int) $pdo->lastInsertId();

    $insUser->execute(['p' => '0994402' . $suffix, 'r' => 'workgroup_lead', 'n' => 'سرگروه ۲']);
    $lead2Id = (int) $pdo->lastInsertId();

    $insUser->execute(['p' => '0994403' . $suffix, 'r' => 'academia', 'n' => 'عضو ۱']);
    $member1Id = (int) $pdo->lastInsertId();

    $insUser->execute(['p' => '0994404' . $suffix, 'r' => 'expert', 'n' => 'عضو ۲']);
    $member2Id = (int) $pdo->lastInsertId();

    $insUser->execute(['p' => '0994405' . $suffix, 'r' => 'student', 'n' => 'غریبه']);
    $outsiderId = (int) $pdo->lastInsertId();

    $insWg = $pdo->prepare(
        'INSERT INTO sharaf_workgroups (issue_id, name_fa, lead_name, lead_user_id, status)
         VALUES (:i, :n, :ln, :lu, "active")'
    );
    $insWg->execute(['i' => $testIssueId, 'n' => 'کارگروه ۱', 'ln' => 'سرگروه ۱', 'lu' => $lead1Id]);
    $wgId = (int) $pdo->lastInsertId();

    $insWg->execute(['i' => $testIssueId, 'n' => 'کارگروه ۲', 'ln' => 'سرگروه ۲', 'lu' => $lead2Id]);
    $wgOtherId = (int) $pdo->lastInsertId();

    $insMem = $pdo->prepare(
        'INSERT INTO sharaf_workgroup_members (workgroup_id, user_id, role, status) VALUES (:w, :u, :r, "active")'
    );
    $insMem->execute(['w' => $wgId, 'u' => $lead1Id, 'r' => 'lead']);
    $insMem->execute(['w' => $wgId, 'u' => $member1Id, 'r' => 'member']);
    $insMem->execute(['w' => $wgId, 'u' => $member2Id, 'r' => 'member']);

    $svc = new SharafWorkgroupManagementService($pdo);
    $appSvc = new SharafWorkgroupApplicationService($pdo);
    $invSvc = new SharafWorkgroupInvitationService($pdo);

    $lead1 = ['id' => $lead1Id, 'role_id' => 'workgroup_lead'];
    $lead2 = ['id' => $lead2Id, 'role_id' => 'workgroup_lead'];
    $member1 = ['id' => $member1Id, 'role_id' => 'academia'];
    $member2 = ['id' => $member2Id, 'role_id' => 'expert'];
    $outsider = ['id' => $outsiderId, 'role_id' => 'student'];

    // =========================================================================
    // MEMBER LISTING & ROLE MANAGEMENT
    // =========================================================================
    $run('Members: Authorized listing returns safe fields; outsider & cross-workgroup rejected (403)', function () use ($svc, $wgId, $member1, $outsider, $lead2) {
        $list = $svc->listMembers($member1, $wgId);
        p14Assert(count($list['items']) === 3, 'Expected 3 active members');
        p14Assert(!array_key_exists('phone', $list['items'][0]), 'Phone must not be exposed in member listing');

        foreach ([$outsider, $lead2] as $unauth) {
            $c = 0;
            try {
                $svc->listMembers($unauth, $wgId);
            } catch (RuntimeException $e) {
                $c = (int) $e->getCode();
            }
            p14Assert($c === 403, 'Expected 403 for unauthorized listing');
        }
    });

    $run('Roles: Valid non-lead role change works; self-promotion & lead assignment rejected; global role untouched', function () use ($svc, $pdo, $wgId, $lead1, $member1, $member1Id) {
        $updated = $svc->changeMemberRole($lead1, $wgId, $member1Id, 'reviewer');
        p14Assert(($updated['workgroup_role'] ?? '') === 'reviewer', 'Expected workgroup_role=reviewer');

        $gStmt = $pdo->prepare('SELECT role_id FROM sharaf_users WHERE id = :id');
        $gStmt->execute(['id' => $member1Id]);
        p14Assert($gStmt->fetchColumn() === 'academia', 'Global sharaf_users.role_id must remain academia');

        $threwLead = false;
        try {
            $svc->changeMemberRole($lead1, $wgId, $member1Id, 'lead');
        } catch (InvalidArgumentException) {
            $threwLead = true;
        }
        p14Assert($threwLead, 'Cannot assign lead through ordinary role change');

        $cSelf = 0;
        try {
            $svc->changeMemberRole($member1, $wgId, $member1Id, 'observer');
        } catch (RuntimeException $e) {
            $cSelf = (int) $e->getCode();
        }
        p14Assert($cSelf === 403, 'Expected 403 on self role change');
    });

    $run('Stats: Manager sees accurate counts; outsider 403; missing workgroup 404; virtual admin allowed', function () use ($svc, $wgId, $lead1, $lead2, $outsiderId) {
        $stats = $svc->getWorkgroupStats($lead1, $wgId);
        p14Assert(($stats['memberCount'] ?? -1) === 3, 'Expected memberCount=3');
        p14Assert(($stats['activeCount'] ?? -1) === 3, 'Expected activeCount=3');
        p14Assert(($stats['pendingApplications'] ?? -1) === 0, 'Expected pendingApplications=0');
        p14Assert(($stats['pendingInvitations'] ?? -1) === 0, 'Expected pendingInvitations=0');

        $cOutsider = 0;
        try {
            $svc->getWorkgroupStats(['id' => $outsiderId, 'role_id' => 'student'], $wgId);
        } catch (RuntimeException $e) {
            $cOutsider = (int) $e->getCode();
        }
        p14Assert($cOutsider === 403, 'Outsider stats access must return 403');

        $cCross = 0;
        try {
            $svc->getWorkgroupStats($lead2, $wgId);
        } catch (RuntimeException $e) {
            $cCross = (int) $e->getCode();
        }
        p14Assert($cCross === 403, 'Other workgroup lead stats access must return 403');

        $cMissing = 0;
        try {
            $svc->getWorkgroupStats($lead1, 999999999);
        } catch (RuntimeException $e) {
            $cMissing = (int) $e->getCode();
        }
        p14Assert($cMissing === 404, 'Missing workgroup stats must return 404');

        $virtualAdmin = ['id' => 0, 'main_user_id' => 1, 'role_id' => 'admin', 'is_admin_panel_actor' => true];
        $adminStats = $svc->getWorkgroupStats($virtualAdmin, $wgId);
        p14Assert(($adminStats['activeCount'] ?? -1) === 3, 'Virtual admin must be allowed stats access');
    });

    // =========================================================================
    // SUSPENSION, RESTORATION, REMOVAL & LEAVING
    // =========================================================================
    $run('State: Suspend, repeat suspend (409), restore, repeat restore (409), owner suspend blocked (409)', function () use ($svc, $wgId, $lead1, $lead1Id, $member2Id, $member2) {
        $s = $svc->suspendMember($lead1, $wgId, $member2Id, 'عدم فعالیت');
        p14Assert(($s['status'] ?? '') === 'suspended', 'Expected suspended status');

        // Suspended member loses access to member listing
        $cSuspAccess = 0;
        try {
            $svc->listMembers($member2, $wgId);
        } catch (RuntimeException $e) {
            $cSuspAccess = (int) $e->getCode();
        }
        p14Assert($cSuspAccess === 403, 'Suspended member must not access member list');

        $cRepSusp = 0;
        try {
            $svc->suspendMember($lead1, $wgId, $member2Id);
        } catch (RuntimeException $e) {
            $cRepSusp = (int) $e->getCode();
        }
        p14Assert($cRepSusp === 409, 'Expected 409 on repeated suspension');

        $r = $svc->restoreMember($lead1, $wgId, $member2Id);
        p14Assert(($r['status'] ?? '') === 'active', 'Expected active status after restore');

        $cRepRest = 0;
        try {
            $svc->restoreMember($lead1, $wgId, $member2Id);
        } catch (RuntimeException $e) {
            $cRepRest = (int) $e->getCode();
        }
        p14Assert($cRepRest === 409, 'Expected 409 on repeated restore');

        $cOwnerSusp = 0;
        try {
            $svc->suspendMember(['id' => 1, 'role_id' => 'admin'], $wgId, $lead1Id);
        } catch (RuntimeException $e) {
            $cOwnerSusp = (int) $e->getCode();
        }
        p14Assert($cOwnerSusp === 409, 'Expected 409 when suspending workgroup owner');
    });

    $run('Removal & Leaving: Owner removal/leave blocked (409); voluntary leave & leader removal preserve history', function () use ($svc, $pdo, $wgId, $lead1, $lead1Id, $member2, $member2Id) {
        $cOwnerRem = 0;
        try {
            $svc->removeMember(['id' => 1, 'role_id' => 'admin'], $wgId, $lead1Id);
        } catch (RuntimeException $e) {
            $cOwnerRem = (int) $e->getCode();
        }
        p14Assert($cOwnerRem === 409, 'Expected 409 on removing owner before transfer');

        $cOwnerLeave = 0;
        try {
            $svc->leaveWorkgroup($lead1, $wgId);
        } catch (RuntimeException $e) {
            $cOwnerLeave = (int) $e->getCode();
        }
        p14Assert($cOwnerLeave === 409, 'Expected 409 when owner tries to leave before transfer');

        // Member2 leaves voluntarily
        $left = $svc->leaveWorkgroup($member2, $wgId);
        p14Assert(($left['status'] ?? '') === 'left', 'Expected left status');

        // Re-add member2 as active, then remove via leader
        $pdo->prepare('INSERT INTO sharaf_workgroup_members (workgroup_id, user_id, role, status) VALUES (:w, :u, "member", "active")')
            ->execute(['w' => $wgId, 'u' => $member2Id]);
        $rem = $svc->removeMember($lead1, $wgId, $member2Id, 'خاتمه همکاری');
        p14Assert(($rem['status'] ?? '') === 'removed', 'Expected removed status');

        // Historical rows preserved (left + removed = 2 rows)
        $hStmt = $pdo->prepare('SELECT status FROM sharaf_workgroup_members WHERE workgroup_id = :w AND user_id = :u ORDER BY id ASC');
        $hStmt->execute(['w' => $wgId, 'u' => $member2Id]);
        p14Assert($hStmt->fetchAll(PDO::FETCH_COLUMN) === ['left', 'removed'], 'Expected historical left & removed rows preserved');
    });

    // =========================================================================
    // LEADERSHIP TRANSFER & SINGLE-ACTIVE-LEAD INVARIANT
    // =========================================================================
    $run('Leadership: Transfer updates owner & roles atomically; DB prevents 2nd active lead', function () use ($svc, $pdo, $wgId, $lead1, $lead1Id, $member1, $member1Id, $outsiderId) {
        // Non-owner cannot transfer
        $cNonOwner = 0;
        try {
            $svc->transferLeadership($member1, $wgId, $member1Id);
        } catch (RuntimeException $e) {
            $cNonOwner = (int) $e->getCode();
        }
        p14Assert($cNonOwner === 403, 'Expected 403 for non-owner transfer');

        // Target not in workgroup rejected
        $cOutsider = 0;
        try {
            $svc->transferLeadership($lead1, $wgId, $outsiderId);
        } catch (RuntimeException $e) {
            $cOutsider = (int) $e->getCode();
        }
        p14Assert($cOutsider === 422, 'Expected 422 when target is not an active member');

        // Valid transfer from lead1 to member1
        $res = $svc->transferLeadership($lead1, $wgId, $member1Id);
        p14Assert((int) $res['lead_user_id'] === $member1Id, 'Expected lead_user_id updated to member1');

        // Verify exactly 1 active lead row
        $lStmt = $pdo->prepare('SELECT user_id FROM sharaf_workgroup_members WHERE workgroup_id = :w AND status = "active" AND role = "lead"');
        $lStmt->execute(['w' => $wgId]);
        $leads = $lStmt->fetchAll(PDO::FETCH_COLUMN);
        p14Assert(count($leads) === 1 && (int) $leads[0] === $member1Id, 'Expected exactly 1 active lead (member1)');

        // DB constraint blocks inserting a 2nd active lead
        $dbBlocked = false;
        try {
            $pdo->prepare('INSERT INTO sharaf_workgroup_members (workgroup_id, user_id, role, status) VALUES (:w, :u, "lead", "active")')
                ->execute(['w' => $wgId, 'u' => $outsiderId]);
        } catch (PDOException $e) {
            $dbBlocked = str_starts_with((string) $e->getCode(), '23');
        }
        p14Assert($dbBlocked, 'Expected DB unique constraint uk_sharaf_wg_single_active_lead to block 2nd active lead');

        // Old owner can now leave voluntarily
        $oldLeft = $svc->leaveWorkgroup($lead1, $wgId);
        p14Assert(($oldLeft['status'] ?? '') === 'left', 'Old owner should be able to leave after transfer');
    });

    // =========================================================================
    // WORKGROUP LIFECYCLE & ACTIVITY LOG
    // =========================================================================
    $run('Lifecycle: Update, archive blocks P1.2/P1.3, reactivate works, and all 9 activity events logged', function () use ($svc, $appSvc, $invSvc, $pdo, $wgId, $lead2, $member1, $outsider, $outsiderId) {
        // Unauthorized update -> 403
        $cUnauth = 0;
        try {
            $svc->updateWorkgroup($lead2, $wgId, ['name_fa' => 'تغییر غیرمجاز']);
        } catch (RuntimeException $e) {
            $cUnauth = (int) $e->getCode();
        }
        p14Assert($cUnauth === 403, 'Expected 403 for cross-workgroup update');

        // Authorized update by new owner (member1)
        $upd = $svc->updateWorkgroup($member1, $wgId, ['name_fa' => 'کارگروه به‌روزشده']);
        p14Assert(($upd['name_fa'] ?? '') === 'کارگروه به‌روزشده', 'Expected name_fa updated');

        // Archive
        $arch = $svc->archiveWorkgroup($member1, $wgId);
        p14Assert(($arch['status'] ?? '') === 'archived', 'Expected archived status');

        // Archived workgroup rejects P1.2 application & P1.3 invitation
        $cApp = 0;
        try {
            $appSvc->submitApplication($outsider, $wgId, ['message' => 'test']);
        } catch (RuntimeException $e) {
            $cApp = (int) $e->getCode();
        }
        p14Assert($cApp === 422, 'Archived workgroup must reject applications (422)');

        $cInv = 0;
        try {
            $invSvc->createInvitation($member1, $wgId, ['target_user_id' => $outsiderId]);
        } catch (RuntimeException $e) {
            $cInv = (int) $e->getCode();
        }
        p14Assert($cInv === 422, 'Archived workgroup must reject invitations (422)');

        // Reactivate
        $react = $svc->reactivateWorkgroup($member1, $wgId);
        p14Assert(($react['status'] ?? '') === 'active', 'Expected active status after reactivation');

        // All 9 activity events logged
        $actStmt = $pdo->prepare('SELECT DISTINCT event_type FROM sharaf_workgroup_activity_log WHERE workgroup_id = :w');
        $actStmt->execute(['w' => $wgId]);
        $events = $actStmt->fetchAll(PDO::FETCH_COLUMN);
        $expectedEvents = [
            'member_role_changed',
            'member_suspended',
            'member_restored',
            'member_removed',
            'member_left',
            'leadership_transferred',
            'workgroup_updated',
            'workgroup_archived',
            'workgroup_reactivated',
        ];
        foreach ($expectedEvents as $ev) {
            p14Assert(in_array($ev, $events, true), "Missing activity log event: {$ev}");
        }
    });
} finally {
    if ($testIssueId !== '') {
        $pdo->prepare('DELETE FROM sharaf_issues WHERE id = :id')->execute(['id' => $testIssueId]);
    }
    foreach ([$lead1Id, $lead2Id, $member1Id, $member2Id, $outsiderId] as $uid) {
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
