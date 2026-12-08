<?php

declare(strict_types=1);

namespace Parlink\Tests;

require_once __DIR__ . '/../core/Database.php';
require_once __DIR__ . '/../core/Response.php';
require_once __DIR__ . '/../models/SharafRole.php';
require_once __DIR__ . '/../models/SharafUser.php';
require_once __DIR__ . '/../models/SharafIssue.php';
require_once __DIR__ . '/../models/SharafRecord.php';
require_once __DIR__ . '/../models/SharafFeedback.php';
require_once __DIR__ . '/../models/SharafCollaboration.php';
require_once __DIR__ . '/../services/SharafReviewService.php';
require_once __DIR__ . '/../services/SharafEducationService.php';
require_once __DIR__ . '/../services/AdminSharafSchoolService.php';

use Parlink\Core\Database;
use Parlink\Models\SharafUser;
use Parlink\Services\AdminSharafSchoolService;
use Parlink\Services\SharafEducationService;
use RuntimeException;
use Throwable;

$config = require __DIR__ . '/../config/config.php';
if (is_file(__DIR__ . '/../config/config.local.php')) {
    $config = array_replace_recursive($config, require __DIR__ . '/../config/config.local.php');
}

$db = Database::connection($config);

echo "==========================================================\n";
echo "   PARLINK SHARAF - ADMIN SCHOOL MISSIONS E2E TESTS\n";
echo "==========================================================\n\n";

$passed = 0;
$failed = 0;
function assertAdminSchool(string $label, bool $ok, string $detail = ''): void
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

$testPhone = '09129990084';
$testIssueId = 'test_admin_school_e2e';
$testObsId = 'obs_test_school_e2e';
$testObsTitle = 'مشاهده تستی پایش هدررفت آب مدرسه';

$cleanup = static function () use ($db, $testPhone, $testIssueId, $testObsId): void {
    $db->prepare('DELETE FROM sharaf_school_observations WHERE id = ?')->execute([$testObsId]);
    $db->prepare('DELETE FROM sharaf_feedbacks WHERE record_id IN (SELECT id FROM sharaf_records WHERE issue_id = ?)')->execute([$testIssueId]);
    $db->prepare('DELETE FROM sharaf_record_versions WHERE record_id IN (SELECT id FROM sharaf_records WHERE issue_id = ?)')->execute([$testIssueId]);
    $db->prepare('DELETE FROM sharaf_records WHERE issue_id = ?')->execute([$testIssueId]);
    $db->prepare('DELETE FROM sharaf_issues WHERE id = ?')->execute([$testIssueId]);

    $stmt = $db->prepare('SELECT id FROM sharaf_users WHERE phone = ?');
    $stmt->execute([$testPhone]);
    $uid = $stmt->fetchColumn();
    if ($uid) {
        $db->prepare('DELETE FROM sharaf_user_badges WHERE user_id = ?')->execute([$uid]);
        $db->prepare('DELETE FROM sharaf_feedbacks WHERE record_id IN (SELECT id FROM sharaf_records WHERE user_id = ?)')->execute([$uid]);
        $db->prepare('DELETE FROM sharaf_record_versions WHERE record_id IN (SELECT id FROM sharaf_records WHERE user_id = ?)')->execute([$uid]);
        $db->prepare('DELETE FROM sharaf_records WHERE user_id = ?')->execute([$uid]);
        $db->prepare('DELETE FROM sharaf_collaborations WHERE user_id = ?')->execute([$uid]);
        $db->prepare('DELETE FROM sharaf_users WHERE id = ?')->execute([$uid]);
    }
};

$cleanup();

set_error_handler(static function (int $severity, string $message, string $file, int $line): bool {
    throw new \ErrorException($message, 0, $severity, $file, $line);
});

try {
    $userModel = new SharafUser($db);
    $schoolUserId = $userModel->create([
        'phone' => $testPhone,
        'role_id' => 'school',
        'full_name' => 'سارا دانش‌آموز تست',
        'organization' => 'دبیرستان نمونه آزمایشی',
        'job_title' => 'دانش‌آموز متوسطه',
        'focus_area' => 'محیط زیست و آب',
        'impact_score' => 0,
    ]);
    $schoolUser = $userModel->findById($schoolUserId);

    $db->prepare(
        'INSERT INTO sharaf_issues (id, title_fa, subtitle_fa, commission_name, description_fa, priority_level, icon, is_active)
         VALUES (:id, :title, :sub, :comm, :desc, "high", "leaf", 1)'
    )->execute([
        'id' => $testIssueId,
        'title' => 'مسئله تستی مدرسه و دانش‌آموز',
        'sub' => 'زیرعنوان تستی مدرسه',
        'comm' => 'کمیسیون آموزش و تحقیقات',
        'desc' => 'مسئله تستی برای آزمون AdminSharafSchoolService.',
    ]);

    $adminSchool = new AdminSharafSchoolService($db);
    $eduService = new SharafEducationService($db);

    // 1. Create observation catalog item, toggle inactive -> verify visibility in getCurrentMission(), toggle active
    $obs = $adminSchool->createObservation([
        'id' => $testObsId,
        'issue_id' => $testIssueId,
        'title_fa' => $testObsTitle,
        'description_fa' => 'بررسی شیرآلات آبخوری مدرسه و ارائه پیشنهاد کاهش مصرف.',
        'points_reward' => 25,
        'sort_order' => 99,
        'is_active' => true,
    ]);
    $toggledOff = $adminSchool->toggleObservation($testObsId, ['is_active' => 0]);
    $missionWhenHidden = $eduService->getCurrentMission($schoolUser);
    $hiddenIds = array_column($missionWhenHidden['available_observations'] ?? [], 'id');

    $toggledOn = $adminSchool->toggleObservation($testObsId, ['is_active' => 1]);
    $missionWhenShown = $eduService->getCurrentMission($schoolUser);
    $shownIds = array_column($missionWhenShown['available_observations'] ?? [], 'id');

    assertAdminSchool(
        '1. Observation CRUD & toggle controls visibility in SharafEducationService::getCurrentMission',
        ($obs['id'] ?? '') === $testObsId
        && (int) ($obs['points_reward'] ?? 0) === 25
        && $toggledOff['is_active'] === false
        && !in_array($testObsId, $hiddenIds, true)
        && $toggledOn['is_active'] === true
        && in_array($testObsId, $shownIds, true),
        json_encode(['hiddenHasObs' => in_array($testObsId, $hiddenIds, true), 'shownHasObs' => in_array($testObsId, $shownIds, true)])
    );

    // 2. School user progresses stage 2 (draft) then stage 3 (submitted with configured +25 pts) + idempotency
    $stage2Res = $eduService->progressMission($schoolUser, [
        'issue_id' => $testIssueId,
        'observation_choice' => $testObsTitle,
    ]);
    $stage3Res = $eduService->progressMission($schoolUser, [
        'issue_id' => $testIssueId,
        'observation_choice' => $testObsTitle,
        'idea_text' => 'نصب شیرهای زمان‌دار چشمی روی آبخوری حیاط و پایش هفتگی کنتور توسط تیم دانش‌آموزی.',
    ]);
    $recordId = (string) ($stage3Res['record_id'] ?? '');
    $missionAfterSubmit = $eduService->getCurrentMission($schoolUser);
    $userAfterSubmit = $userModel->findById($schoolUserId);
    $badgePtsWatch = (int) $db->query('SELECT COALESCE(points, 0) FROM sharaf_badges WHERE id = "transparency_watch"')->fetchColumn();

    assertAdminSchool(
        '2. Student progressMission moves draft->submitted, awards configured points, reflects in getCurrentMission',
        ($stage2Res['status'] ?? '') === 'draft'
        && ($stage3Res['status'] ?? '') === 'submitted'
        && (int) ($stage3Res['points_awarded'] ?? 0) === 25
        && (int) ($missionAfterSubmit['points_reward'] ?? 0) === 25
        && (int) ($missionAfterSubmit['stage'] ?? 0) === 3
        && (int) ($userAfterSubmit['impact_score'] ?? 0) === (25 + $badgePtsWatch),
        json_encode(['stage3' => $stage3Res, 'score' => $userAfterSubmit['impact_score'] ?? null], JSON_UNESCAPED_UNICODE)
    );

    // 3. listObservations usage stats, listMissionSubmissions, facilitator comment + approved review -> visible in Stage 3
    $obsList = $adminSchool->listObservations(['q' => $testObsTitle, 'issue_id' => $testIssueId]);
    $subsList = $adminSchool->listMissionSubmissions(['q' => 'کنتور', 'issue_id' => $testIssueId, 'observation' => $testObsTitle]);
    $detail = $adminSchool->getMissionSubmissionDetail($recordId);

    $commentRes = $adminSchool->reviewMissionSubmission(['id' => 1], $recordId, [
        'decision' => 'comment',
        'feedback_text' => 'آفرین سارا، ایده پایش هفتگی کنتور بسیار کاربردی است.',
    ]);
    // Re-submitting in reviewing/submitted state must not double award initial 25 pts
    $reprogress = $eduService->progressMission($schoolUser, [
        'issue_id' => $testIssueId,
        'observation_choice' => $testObsTitle,
        'idea_text' => 'نصب شیرهای زمان‌دار چشمی روی آبخوری حیاط و پایش هفتگی کنتور + تابلوی صرفه‌جویی مدرسه.',
    ]);
    $approveRes = $adminSchool->reviewMissionSubmission(['id' => 1], $recordId, [
        'decision' => 'approved',
        'feedback_text' => 'تأیید نهایی کارگروه برای معرفی به کارگروه آب مدارس.',
    ]);
    $missionWithFeedbacks = $eduService->getCurrentMission($schoolUser);

    assertAdminSchool(
        '3. Admin list/usage stats, comment feedback, non-double-awarding, and approved review sync with Stage 3',
        (int) ($obsList['observations'][0]['usage_count'] ?? 0) === 1
        && (int) ($obsList['observations'][0]['submitted_count'] ?? 0) === 1
        && count($subsList['items'] ?? []) === 1
        && ($subsList['items'][0]['is_school_privacy_protected'] ?? false) === true
        && ($detail['record']['observation_choice'] ?? '') === $testObsTitle
        && ($commentRes['new_status'] ?? '') === 'submitted'
        && (int) ($reprogress['points_awarded'] ?? -1) === 0
        && ($approveRes['new_status'] ?? '') === 'approved'
        && count($missionWithFeedbacks['feedbacks'] ?? []) === 2,
        json_encode([
            'usage' => $obsList['observations'][0]['usage_count'] ?? null,
            'feedbackCount' => count($missionWithFeedbacks['feedbacks'] ?? []),
            'reprogressPts' => $reprogress['points_awarded'] ?? null,
        ], JSON_UNESCAPED_UNICODE)
    );

    // 4. Delete guard on used observation (409 -> force=1) and deleteMissionSubmission
    $blockedDelete = false;
    try {
        $adminSchool->deleteObservation($testObsId, false);
    } catch (RuntimeException $e) {
        $blockedDelete = $e->getMessage() === 'OBSERVATION_HAS_SUBMISSIONS';
    }
    $adminSchool->deleteObservation($testObsId, true);
    $adminSchool->deleteMissionSubmission($recordId);

    $notFoundObs = false;
    try {
        $adminSchool->getObservation($testObsId);
    } catch (RuntimeException $e) {
        $notFoundObs = $e->getMessage() === 'OBSERVATION_NOT_FOUND';
    }
    $notFoundMission = false;
    try {
        $adminSchool->getMissionSubmissionDetail($recordId);
    } catch (RuntimeException $e) {
        $notFoundMission = $e->getMessage() === 'MISSION_SUBMISSION_NOT_FOUND';
    }

    assertAdminSchool(
        '4. deleteObservation protects used items unless forced, and deleteMissionSubmission cleans up record',
        $blockedDelete && $notFoundObs && $notFoundMission,
        json_encode(['blocked' => $blockedDelete, 'notFoundObs' => $notFoundObs, 'notFoundMission' => $notFoundMission])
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
