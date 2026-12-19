<?php

declare(strict_types=1);

require_once __DIR__ . '/../core/Database.php';
require_once __DIR__ . '/../core/Response.php';
require_once __DIR__ . '/../utils/Jwt.php';
require_once __DIR__ . '/../utils/Request.php';
require_once __DIR__ . '/../models/User.php';
require_once __DIR__ . '/../models/RefreshToken.php';
require_once __DIR__ . '/../models/SharafUser.php';
require_once __DIR__ . '/../services/TokenService.php';
require_once __DIR__ . '/../middleware/SharafAuthMiddleware.php';
require_once __DIR__ . '/../services/SharafWorkgroupApplicationService.php';
require_once __DIR__ . '/../services/SharafWorkgroupInvitationService.php';
require_once __DIR__ . '/../services/SharafWorkgroupManagementService.php';

use Parlink\Core\Database;
use Parlink\Middleware\SharafAuthMiddleware;
use Parlink\Services\SharafWorkgroupApplicationService;
use Parlink\Services\SharafWorkgroupInvitationService;
use Parlink\Services\SharafWorkgroupManagementService;
use Parlink\Services\TokenService;

$config = require __DIR__ . '/../config/config.php';
if (is_file(__DIR__ . '/../config/config.local.php')) {
    $config = array_replace_recursive($config, require __DIR__ . '/../config/config.local.php');
}

$pdo = Database::connection($config);
$passed = 0;
$failed = 0;

function p17Assert(bool $cond, string $label): void
{
    global $passed, $failed;
    if ($cond) {
        $passed++;
        echo "[PASS] {$label}\n";
    } else {
        $failed++;
        echo "[FAIL] {$label}\n";
    }
}

function p17ExpectCode(callable $fn, int $expectedCode, string $label): void
{
    global $passed, $failed;
    try {
        $fn();
        $failed++;
        echo "[FAIL] {$label} (expected exception {$expectedCode}, none thrown)\n";
    } catch (Throwable $e) {
        if ((int) $e->getCode() === $expectedCode) {
            $passed++;
            echo "[PASS] {$label}\n";
        } else {
            $failed++;
            echo "[FAIL] {$label} (expected {$expectedCode}, got {$e->getCode()}: {$e->getMessage()})\n";
        }
    }
}

$suffix = 'p17_' . bin2hex(random_bytes(4));
$createdMainUserIds = [];
$createdSharafUserIds = [];
$createdIssueId = null;
$wgId = 0;

try {
    echo "\n--- Running Sharaf P1.7 Full-Stack & Concurrency Integration Tests ---\n";

    // 1. Setup main users (1 admin without sharaf_users row, 1 citizen without sharaf_users row)
    $pdo->prepare(
        'INSERT INTO users (first_name, last_name, phone_number, role, is_active, created_at)
         VALUES (:fn, :ln, :ph, "admin", 1, NOW())'
    )->execute(['fn' => 'Admin', 'ln' => $suffix, 'ph' => '0999' . random_int(1000000, 9999999)]);
    $mainAdminId = (int) $pdo->lastInsertId();
    $createdMainUserIds[] = $mainAdminId;

    $pdo->prepare(
        'INSERT INTO users (first_name, last_name, phone_number, role, is_active, created_at)
         VALUES (:fn, :ln, :ph, "citizen", 1, NOW())'
    )->execute(['fn' => 'Citizen', 'ln' => $suffix, 'ph' => '0998' . random_int(1000000, 9999999)]);
    $mainCitizenId = (int) $pdo->lastInsertId();
    $createdMainUserIds[] = $mainCitizenId;

    // 2. Setup Sharaf users (lead, member, outsider)
    $insSu = $pdo->prepare(
        'INSERT INTO sharaf_users (role_id, full_name, phone, organization, job_title, focus_area, created_at)
         VALUES (:r, :fn, :ph, "تست", "پژوهشگر", "تست", NOW())'
    );
    foreach ([['specialist', 'Lead'], ['university_prof', 'Member'], ['student', 'Outsider']] as [$r, $lbl]) {
        $insSu->execute(['r' => $r, 'fn' => "{$lbl} {$suffix}", 'ph' => '0997' . random_int(1000000, 9999999)]);
        $createdSharafUserIds[] = (int) $pdo->lastInsertId();
    }
    [$leadId, $memberId, $outsiderId] = $createdSharafUserIds;

    // 3. Setup issue and workgroup
    $createdIssueId = "issue_{$suffix}";
    $pdo->prepare(
        'INSERT INTO sharaf_issues (id, title_fa, subtitle_fa, commission_name, description_fa, priority_level, is_active, created_at)
         VALUES (:id, :t, "زیرعنوان تست", "کمیسیون فناوری", "توضیحات تست", "high", 1, NOW())'
    )->execute(['id' => $createdIssueId, 't' => "مسئله {$suffix}"]);

    $pdo->prepare(
        'INSERT INTO sharaf_workgroups (issue_id, name_fa, lead_name, lead_user_id, status, created_at)
         VALUES (:i, :n, :ln, :lu, "active", NOW())'
    )->execute(['i' => $createdIssueId, 'n' => "کارگروه {$suffix}", 'ln' => "Lead {$suffix}", 'lu' => $leadId]);
    $wgId = (int) $pdo->lastInsertId();

    $pdo->prepare(
        'INSERT INTO sharaf_workgroup_members (workgroup_id, user_id, role, status)
         VALUES (:w, :u, "lead", "active")'
    )->execute(['w' => $wgId, 'u' => $leadId]);

    // 4. Test SharafAuthMiddleware Admin-to-Sharaf Boundary via reflection on resolveSharafUser
    $secret = (string) ($config['jwt']['secret'] ?? 'parlink-secret');
    $adminAccess = \Parlink\Utils\Jwt::encode([
        'sub' => $mainAdminId,
        'type' => 'access',
        'role' => 'admin',
    ], $secret, 3600);
    $citizenAccess = \Parlink\Utils\Jwt::encode([
        'sub' => $mainCitizenId,
        'type' => 'access',
        'role' => 'citizen',
    ], $secret, 3600);

    $authMw = new SharafAuthMiddleware($pdo, $config);
    $ref = new ReflectionMethod($authMw, 'resolveSharafUser');
    $ref->setAccessible(true);

    $adminPayload = \Parlink\Utils\Jwt::decode($adminAccess, (string) ($config['jwt']['secret'] ?? 'parlink-secret'));
    $resolvedAdmin = $ref->invoke($authMw, $adminPayload, $adminAccess);
    p17Assert(
        is_array($resolvedAdmin)
        && (int) ($resolvedAdmin['id'] ?? -1) === 0
        && (int) ($resolvedAdmin['main_user_id'] ?? 0) === $mainAdminId
        && ($resolvedAdmin['role_id'] ?? '') === 'admin'
        && !empty($resolvedAdmin['is_admin_panel_actor']),
        'Auth Boundary: Admin token without sharaf_users row resolves as virtual admin actor'
    );

    $citizenPayload = \Parlink\Utils\Jwt::decode($citizenAccess, (string) ($config['jwt']['secret'] ?? 'parlink-secret'));
    $resolvedCitizen = $ref->invoke($authMw, $citizenPayload, $citizenAccess);
    p17Assert($resolvedCitizen === null, 'Auth Boundary: Citizen token without sharaf_users row is rejected (null)');

    $appSvc = new SharafWorkgroupApplicationService($pdo);
    $invSvc = new SharafWorkgroupInvitationService($pdo);
    $mgmtSvc = new SharafWorkgroupManagementService($pdo);

    $leadUser = ['id' => $leadId, 'role_id' => 'specialist'];
    $memberUser = ['id' => $memberId, 'role_id' => 'university_prof'];
    $outsiderUser = ['id' => $outsiderId, 'role_id' => 'student'];

    // Virtual admin cannot submit application, leave, accept invitation, or create invitation (422)
    p17ExpectCode(
        fn () => $appSvc->submitApplication($resolvedAdmin, $wgId, ['message' => 'test']),
        401,
        'Auth Boundary: Virtual admin cannot submit member application'
    );
    p17ExpectCode(
        fn () => $mgmtSvc->leaveWorkgroup($resolvedAdmin, $wgId),
        401,
        'Auth Boundary: Virtual admin cannot leave workgroup as a member'
    );
    p17ExpectCode(
        fn () => $invSvc->createInvitation($resolvedAdmin, $wgId, ['target_user_id' => $memberId, 'target_role' => 'member']),
        422,
        'Auth Boundary: Virtual admin without sharaf_users row gets explicit 422 on createInvitation'
    );

    // Lead creates invitation -> Virtual admin revokes it -> Virtual admin cannot accept it
    $invByLead = $invSvc->createInvitation($leadUser, $wgId, ['target_user_id' => $outsiderId, 'target_role' => 'observer']);
    p17ExpectCode(
        fn () => $invSvc->acceptInvitation($resolvedAdmin, (int) $invByLead['id']),
        401,
        'Auth Boundary: Virtual admin cannot accept invitation on behalf of another user'
    );
    $revokedByAdmin = $invSvc->revokeInvitation($resolvedAdmin, (int) $invByLead['id']);
    p17Assert((string) ($revokedByAdmin['status'] ?? '') === 'revoked', 'Auth Boundary: Virtual admin can revoke pending invitation');

    // Inactive admin token is rejected by SharafAuthMiddleware
    $pdo->prepare('UPDATE users SET is_active = 0 WHERE id = :id')->execute(['id' => $mainAdminId]);
    $resolvedInactiveAdmin = $ref->invoke($authMw, $adminPayload, $adminAccess);
    p17Assert($resolvedInactiveAdmin === null, 'Auth Boundary: Inactive DB admin token is rejected (null)');
    $pdo->prepare('UPDATE users SET is_active = 1 WHERE id = :id')->execute(['id' => $mainAdminId]);

    // 5. E2E Workflow A + Virtual Admin Approval + Activity Log
    $app = $appSvc->submitApplication($memberUser, $wgId, ['message' => 'درخواست عضویت']);
    p17Assert((string) $app['status'] === 'pending', 'Workflow A: Application submitted as pending');
    p17ExpectCode(
        fn () => $appSvc->submitApplication($memberUser, $wgId, ['message' => 'تکراری']),
        409,
        'Concurrency/Integrity: Duplicate pending application blocked (409)'
    );

    $approved = $appSvc->approveApplication($resolvedAdmin, (int) $app['id']);
    p17Assert((string) ($approved['application']['status'] ?? '') === 'approved', 'Workflow A: Virtual admin approves application');

    // 6. Workflow C + E + F + Activity Log Read API
    $updatedWg = $mgmtSvc->updateWorkgroup($resolvedAdmin, $wgId, ['name_fa' => "کارگروه ویرایش {$suffix}", 'target_role' => 'specialist']);
    p17Assert(str_contains((string) $updatedWg['name_fa'], 'ویرایش'), 'Workflow F: Virtual admin updates workgroup metadata');

    $mgmtSvc->changeMemberRole($resolvedAdmin, $wgId, $memberId, 'reviewer');
    $mgmtSvc->suspendMember($resolvedAdmin, $wgId, $memberId, 'تست تعلیق');
    p17ExpectCode(
        fn () => $mgmtSvc->suspendMember($resolvedAdmin, $wgId, $memberId, 'تکرار'),
        409,
        'Concurrency: Repeat suspend rejected (409)'
    );
    $mgmtSvc->restoreMember($resolvedAdmin, $wgId, $memberId);

    // Leadership transfer
    $transferred = $mgmtSvc->transferLeadership($resolvedAdmin, $wgId, $memberId);
    p17Assert((int) $transferred['lead_user_id'] === $memberId, 'Workflow E: Leadership transferred to member');
    p17ExpectCode(
        fn () => $mgmtSvc->leaveWorkgroup($memberUser, $wgId),
        409,
        'Workflow D: New owner cannot leave before transferring leadership (409)'
    );

    // Archive blocks applications/invitations, reactivate restores
    $mgmtSvc->archiveWorkgroup($resolvedAdmin, $wgId);
    p17ExpectCode(
        fn () => $appSvc->submitApplication($outsiderUser, $wgId, ['message' => 'after archive']),
        422,
        'Workflow F: Archived workgroup rejects new applications (422)'
    );
    $mgmtSvc->reactivateWorkgroup($resolvedAdmin, $wgId);

    // 7. Activity Log Read API verification
    $actAll = $mgmtSvc->listActivity($resolvedAdmin, $wgId, ['page' => 1, 'limit' => 5]);
    p17Assert(($actAll['total'] ?? 0) >= 7 && count($actAll['items']) === 5, 'Activity API: Pagination and total count accurate');
    $actFiltered = $mgmtSvc->listActivity($memberUser, $wgId, ['event_type' => 'leadership_transferred']);
    p17Assert(
        count($actFiltered['items']) === 1
        && $actFiltered['items'][0]['event_type'] === 'leadership_transferred'
        && $actFiltered['items'][0]['actor_user_id'] === null
        && $actFiltered['items'][0]['actor_name'] === 'مدیر سیستم'
        && (int) ($actFiltered['items'][0]['metadata']['admin_user_id'] ?? 0) === $mainAdminId,
        'Activity API: Virtual admin attribution (actor_user_id=null, admin_user_id in metadata, actor_name=مدیر سیستم)'
    );
    p17ExpectCode(
        fn () => $mgmtSvc->listActivity($outsiderUser, $wgId),
        403,
        'Activity API: Non-member outsider rejected (403)'
    );
    p17ExpectCode(
        fn () => $mgmtSvc->updateWorkgroup($leadUser, $wgId, ['name_fa' => 'غیرمجاز']),
        403,
        'Auth Boundary: Former owner loses management privileges after transfer (403)'
    );

    // 8. DB-level Concurrency Constraint Check (duplicate active lead / duplicate active member)
    $dupMemFailed = false;
    try {
        $pdo->prepare(
            'INSERT INTO sharaf_workgroup_members (workgroup_id, user_id, role, status)
             VALUES (:w, :u, "member", "active")'
        )->execute(['w' => $wgId, 'u' => $memberId]);
    } catch (PDOException) {
        $dupMemFailed = true;
    }
    p17Assert($dupMemFailed, 'DB Integrity: Duplicate active membership blocked at DB level');

    $dupLeadFailed = false;
    try {
        $pdo->prepare(
            'UPDATE sharaf_workgroup_members SET role = "lead" WHERE workgroup_id = :w AND user_id = :u'
        )->execute(['w' => $wgId, 'u' => $leadId]);
    } catch (PDOException) {
        $dupLeadFailed = true;
    }
    p17Assert($dupLeadFailed, 'DB Integrity: Second active lead blocked at DB level');

    echo "\nSummary: {$passed} passed, {$failed} failed.\n";
} finally {
    if ($wgId > 0) {
        $pdo->prepare('DELETE FROM sharaf_workgroups WHERE id = :id')->execute(['id' => $wgId]);
    }
    if ($createdIssueId !== null) {
        $pdo->prepare('DELETE FROM sharaf_issues WHERE id = :id')->execute(['id' => $createdIssueId]);
    }
    if (!empty($createdSharafUserIds)) {
        $in = implode(',', array_map('intval', $createdSharafUserIds));
        $pdo->exec("DELETE FROM sharaf_users WHERE id IN ({$in})");
    }
    if (!empty($createdMainUserIds)) {
        $in = implode(',', array_map('intval', $createdMainUserIds));
        $pdo->exec("DELETE FROM users WHERE id IN ({$in})");
    }
}

exit($failed > 0 ? 1 : 0);
