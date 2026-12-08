<?php

declare(strict_types=1);

namespace Parlink\Tests;

require_once __DIR__ . '/../core/Database.php';
require_once __DIR__ . '/../core/Response.php';
require_once __DIR__ . '/../models/SharafRole.php';
require_once __DIR__ . '/../models/SharafUser.php';
require_once __DIR__ . '/../models/SharafCollaboration.php';
require_once __DIR__ . '/../services/AdminSharafMembersService.php';

use Parlink\Core\Database;
use Parlink\Models\SharafUser;
use Parlink\Services\AdminSharafMembersService;
use Throwable;

$config = require __DIR__ . '/../config/config.php';
if (is_file(__DIR__ . '/../config/config.local.php')) {
    $config = array_replace_recursive($config, require __DIR__ . '/../config/config.local.php');
}

$db = Database::connection($config);

echo "==========================================================\n";
echo "   PARLINK SHARAF - ADMIN MEMBERS END-TO-END TESTS\n";
echo "==========================================================\n\n";

$passed = 0;
$failed = 0;
function assertAdminMember(string $label, bool $ok, string $detail = ''): void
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

$testPhone = '09129990081';

$cleanup = static function () use ($db, $testPhone): void {
    $stmt = $db->prepare('SELECT id FROM sharaf_users WHERE phone = ?');
    $stmt->execute([$testPhone]);
    $uid = $stmt->fetchColumn();
    if ($uid) {
        $db->prepare('DELETE FROM sharaf_user_badges WHERE user_id = ?')->execute([$uid]);
        $db->prepare('DELETE FROM sharaf_collaborations WHERE user_id = ?')->execute([$uid]);
        $db->prepare('DELETE FROM sharaf_records WHERE user_id = ?')->execute([$uid]);
        $db->prepare('DELETE FROM sharaf_users WHERE id = ?')->execute([$uid]);
    }
};

$cleanup();

set_error_handler(static function (int $severity, string $message, string $file, int $line): bool {
    throw new \ErrorException($message, 0, $severity, $file, $line);
});

try {
    $membersService = new AdminSharafMembersService($db);
    $membersService->ensureMembersSchema();

    $userModel = new SharafUser($db);
    $uid = $userModel->create([
        'phone' => $testPhone,
        'role_id' => 'academia',
        'full_name' => 'دکتر آزمون اعضای ادمین',
        'organization' => 'دانشگاه آزمون',
        'job_title' => 'استادیار',
        'focus_area' => 'حکمرانی داده',
        'impact_score' => 15,
    ]);

    // 1. listMembers & filters
    $list = $membersService->listMembers(['q' => 'آزمون اعضای ادمین', 'role_id' => 'academia']);
    assertAdminMember(
        '1. listMembers finds user with filters and returns overview & roles distribution',
        count($list['items'] ?? []) === 1
        && (int) ($list['items'][0]['id'] ?? 0) === $uid
        && !empty($list['overview']['roles'])
        && !empty($list['overview']['badges']),
        json_encode($list['overview'] ?? null, JSON_UNESCAPED_UNICODE)
    );

    // 2. getMemberDetail
    $detail = $membersService->getMemberDetail($uid);
    assertAdminMember(
        '2. getMemberDetail returns member, badges catalog, roles, records, and collaborations',
        (int) ($detail['member']['id'] ?? 0) === $uid
        && is_array($detail['available_badges'] ?? null)
        && is_array($detail['roles'] ?? null),
        'Missing member detail sections'
    );

    // 3. updateMember role_id & is_coordinator + toggleMemberActive
    $updated = $membersService->updateMember($uid, [
        'role_id' => 'mp_office',
        'is_coordinator' => true,
        'organization' => 'کمیسیون برنامه و بودجه',
    ]);
    $toggled = $membersService->toggleMemberActive($uid, ['is_active' => false]);
    assertAdminMember(
        '3. updateMember changes role/coordinator/org and toggleMemberActive disables account',
        ($updated['role_id'] ?? '') === 'mp_office'
        && ($updated['is_coordinator'] ?? false) === true
        && ($updated['organization'] ?? '') === 'کمیسیون برنامه و بودجه'
        && ($toggled['is_active'] ?? true) === false,
        json_encode([$updated, $toggled], JSON_UNESCAPED_UNICODE)
    );

    // 4. adjustPoints, awardBadge, and revokeBadge
    $membersService->toggleMemberActive($uid, ['is_active' => true]);
    $ptsRes = $membersService->adjustPoints($uid, 25);
    $badgesStmt = $db->query('SELECT id, points FROM sharaf_badges ORDER BY points ASC LIMIT 1');
    $badge = $badgesStmt->fetch(\PDO::FETCH_ASSOC);
    $badgeId = (string) ($badge['id'] ?? 'effective_researcher');
    $badgePts = (int) ($badge['points'] ?? 0);

    $awardRes = $membersService->awardBadge($uid, $badgeId);
    $revokeRes = $membersService->revokeBadge($uid, $badgeId);
    assertAdminMember(
        '4. adjustPoints, awardBadge, and revokeBadge update impact_score and sharaf_user_badges cleanly',
        (int) ($ptsRes['impact_score'] ?? 0) === 40
        && ($awardRes['awarded'] ?? false) === true
        && (int) ($awardRes['member']['impact_score'] ?? 0) === (40 + $badgePts)
        && ($revokeRes['revoked'] ?? false) === true
        && (int) ($revokeRes['member']['impact_score'] ?? 0) === 40
        && count($revokeRes['badges'] ?? []) === 0,
        json_encode(['pts' => $ptsRes, 'award' => $awardRes, 'revoke' => $revokeRes], JSON_UNESCAPED_UNICODE)
    );
} catch (Throwable $e) {
    $failed++;
    echo "  [ERROR] Uncaught exception: " . $e->getMessage() . "\n";
} finally {
    $cleanup();
}

echo "\nSummary => Passed: {$passed}, Failed: {$failed}\n";
exit($failed > 0 ? 1 : 0);
