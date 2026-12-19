<?php

declare(strict_types=1);

namespace Parlink\Tests;

require_once __DIR__ . '/../core/Database.php';
require_once __DIR__ . '/../core/Response.php';
require_once __DIR__ . '/../models/SharafRole.php';
require_once __DIR__ . '/../models/SharafUser.php';
require_once __DIR__ . '/../models/SharafIssue.php';
require_once __DIR__ . '/../models/SharafInvitation.php';
require_once __DIR__ . '/../models/SharafCollaboration.php';
require_once __DIR__ . '/../models/SharafRecord.php';
require_once __DIR__ . '/../models/SharafFeedback.php';
require_once __DIR__ . '/../services/SharafIssueService.php';
require_once __DIR__ . '/../services/SharafInvitationService.php';
require_once __DIR__ . '/../services/SharafRecordService.php';
require_once __DIR__ . '/../services/SharafReviewService.php';
require_once __DIR__ . '/../services/AdminSharafNetworkService.php';

use Parlink\Core\Database;
use Parlink\Models\SharafUser;
use Parlink\Services\AdminSharafNetworkService;
use Parlink\Services\SharafInvitationService;
use Parlink\Services\SharafRecordService;
use Throwable;

$config = require __DIR__ . '/../config/config.php';
if (is_file(__DIR__ . '/../config/config.local.php')) {
    $config = array_replace_recursive($config, require __DIR__ . '/../config/config.local.php');
}

$db = Database::connection($config);

echo "====================================================\n";
echo "   PARLINK SHARAF - COLLABORATIONS & SUPPORT TESTS\n";
echo "====================================================\n\n";

$passed = 0;
$failed = 0;
function assertCollabTest(string $label, bool $ok, string $detail = ''): void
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

$testPhone = '09129990066';
$createdInvIds = [];
$cleanup = static function () use ($db, $testPhone, &$createdInvIds): void {
    foreach ($createdInvIds as $iid) {
        $db->prepare('DELETE FROM sharaf_invitations WHERE id = ?')->execute([$iid]);
    }
    $db->prepare('DELETE FROM sharaf_user_badges WHERE user_id IN (SELECT id FROM sharaf_users WHERE phone = ?)')->execute([$testPhone]);
    $db->prepare('DELETE FROM sharaf_feedbacks WHERE record_id IN (SELECT id FROM sharaf_records WHERE user_id IN (SELECT id FROM sharaf_users WHERE phone = ?))')->execute([$testPhone]);
    $db->prepare('DELETE FROM sharaf_record_versions WHERE record_id IN (SELECT id FROM sharaf_records WHERE user_id IN (SELECT id FROM sharaf_users WHERE phone = ?))')->execute([$testPhone]);
    $db->prepare('DELETE FROM sharaf_records WHERE user_id IN (SELECT id FROM sharaf_users WHERE phone = ?)')->execute([$testPhone]);
    $db->prepare('DELETE FROM sharaf_collaborations WHERE user_id IN (SELECT id FROM sharaf_users WHERE phone = ?)')->execute([$testPhone]);
    $db->prepare('DELETE FROM sharaf_users WHERE phone = ?')->execute([$testPhone]);
};

$cleanup();

try {
    $userModel = new SharafUser($db);
    $invService = new SharafInvitationService($db);
    $recService = new SharafRecordService($db);
    $adminNet = new AdminSharafNetworkService($db);

    $uid = $userModel->create([
        'phone' => $testPhone,
        'role_id' => 'young_innovator',
        'full_name' => 'تست همکاری نخبگان',
        'organization' => 'شرکت دانش‌بنیان تست',
        'job_title' => 'نوآور',
        'focus_area' => 'فناوری انرژی',
    ]);
    $user = $userModel->findById($uid);

    // 1. Invitations matching young_innovator -> innovation alias
    $myInvs = $invService->getMyInvitations($user);
    assertCollabTest('Invitations match young_innovator role aliases', count($myInvs) >= 1, 'count=' . count($myInvs));
    $firstInv = $myInvs[0];
    $invId = (int) $firstInv['id'];

    // 2. Accept invitation awards +10 points once; a duplicate accept is rejected with 409
    $scoreBefore = (int) $user['impact_score'];
    $acc1 = $invService->respond($uid, $invId, 'accept');
    $scoreAfter1 = (int) ($userModel->findById($uid)['impact_score'] ?? 0);
    $duplicateAcceptCode = 0;
    try {
        $invService->respond($uid, $invId, 'accept');
    } catch (Throwable $e) {
        $duplicateAcceptCode = (int) $e->getCode();
    }
    $scoreAfter2 = (int) ($userModel->findById($uid)['impact_score'] ?? 0);
    assertCollabTest(
        'Accept awards +10 points exactly once; duplicate accept rejected with 409',
        ($acc1['join_status'] ?? '') === 'accepted' && ($scoreAfter1 === $scoreBefore + 10) && ($duplicateAcceptCode === 409) && ($scoreAfter2 === $scoreAfter1),
        "before={$scoreBefore}, after1={$scoreAfter1}, after2={$scoreAfter2}, dupCode={$duplicateAcceptCode}"
    );

    $collabs = $invService->getMyCollaborations($user);
    assertCollabTest(
        'getMyCollaborations returns accepted collaboration enriched with issue and workgroups',
        count($collabs) >= 1 && isset($collabs[0]['workgroups']) && ($collabs[0]['join_status'] ?? '') === 'accepted'
    );

    // 3. Decline & reopen transitions to declined -> none
    $dec = $invService->respond($uid, $invId, 'decline');
    $reopen = $invService->respond($uid, $invId, 'reopen');
    assertCollabTest(
        'Decline -> reopen cleanly sets join_status to none',
        ($dec['join_status'] ?? '') === 'declined' && ($reopen['join_status'] ?? '') === 'none'
    );

    // 4. All Flutter form kinds normalize and persist cleanly (pilot, research, field, support)
    $pilotRes = $recService->create($user, [
        'issue_id' => 'innovation',
        'kind' => 'pilot',
        'title' => 'پایلوت پایش تلفات شبکه',
        'fields' => ['summary' => 'نصب پایلوت ۲۰ نقطه اندازه‌گیری', 'needs' => 'مجوز نصب آزمایشی', 'measure' => 'کاهش ۱۰ درصدی تلفات'],
        'visibility' => 'group_only',
        'status' => 'submitted',
    ]);
    $researchRes = $recService->create($user, [
        'issue_id' => 'water',
        'kind' => 'research',
        'title' => 'بررسی تجربه بازچرخانی',
        'fields' => ['summary' => 'تحلیل ۳ منطقه صنعتی', 'evidence' => 'آمار شرکت آب منطقه‌ای', 'use' => 'اصلاح آیین‌نامه'],
        'visibility' => 'group_only',
        'status' => 'submitted',
    ]);
    $fieldRes = $recService->create($user, [
        'issue_id' => 'access',
        'kind' => 'field',
        'title' => 'مشاهده میدانی پیاده‌رو',
        'fields' => ['area' => 'منطقه ۴', 'summary' => 'نبود رمپ استاندارد در تقاطع', 'safe_anon_check' => true],
        'visibility' => 'group_only',
        'status' => 'submitted',
    ]);
    $supportRes = $recService->create($user, [
        'issue_id' => 'general',
        'kind' => 'support',
        'title' => 'درخواست شتاب‌دهی طرح تصفیه',
        'fields' => ['requestType' => 'بررسی برای شتاب‌دهی', 'summary' => 'نیاز به شتاب‌دهی و هماهنگی فنی', 'capacity' => 'تیم فنی ۳ نفره'],
        'visibility' => 'group_only',
        'status' => 'submitted',
    ]);
    assertCollabTest(
        'Flutter form kinds (pilot, research, field, support) save cleanly',
        !empty($pilotRes['record_id']) && !empty($researchRes['record_id']) && !empty($fieldRes['record_id']) && !empty($supportRes['record_id'])
    );

    // 5. Admin network invitations CRUD & submission review
    $newInv = $adminNet->createInvitation([
        'issue_id' => 'access',
        'target_role_id' => 'student',
        'title_fa' => 'دعوت تستی دانشجویان به پروژه دسترسی',
        'task_description_fa' => 'مستندسازی نقاط شهری بدون رمپ.',
        'required_skills' => 'مشاهده، گزارش‌نویسی',
    ]);
    $newInvId = (int) ($newInv['id'] ?? 0);
    $createdInvIds[] = $newInvId;
    assertCollabTest('Admin creates invitation', $newInvId > 0);

    $toggledInv = $adminNet->toggleInvitationStatus($newInvId, ['status' => 'closed']);
    assertCollabTest('Admin toggles invitation status closed', ($toggledInv['status'] ?? '') === 'closed');

    $subList = $adminNet->listSubmissions(['kind' => 'support']);
    $foundSupport = array_values(array_filter(
        $subList['items'] ?? [],
        static fn ($it) => $it['id'] === $supportRes['record_id']
    ));
    assertCollabTest('Admin submission list filters by support kind and finds request', count($foundSupport) === 1);

    $revSupport = $adminNet->reviewSubmission(['role_id' => 'admin'], (string) $supportRes['record_id'], [
        'decision' => 'revision_requested',
        'feedback_text' => 'لطفاً برنامه زمانی اجرا را هم بنویسید.',
    ]);
    assertCollabTest('Admin requests revision on support request cleanly', ($revSupport['new_status'] ?? '') === 'revise_requested');
} catch (Throwable $e) {
    assertCollabTest('Unexpected exception', false, $e->getMessage());
} finally {
    $cleanup();
}

echo "\nSummary: Passed={$passed}, Failed={$failed}\n";
exit($failed > 0 ? 1 : 0);
