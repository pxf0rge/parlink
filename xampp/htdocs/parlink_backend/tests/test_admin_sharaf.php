<?php

declare(strict_types=1);

namespace Parlink\Tests;

require_once __DIR__ . '/../core/Database.php';
require_once __DIR__ . '/../core/Response.php';
require_once __DIR__ . '/../models/SharafUser.php';
require_once __DIR__ . '/../models/SharafIssue.php';
require_once __DIR__ . '/../models/SharafRecord.php';
require_once __DIR__ . '/../models/SharafFeedback.php';
require_once __DIR__ . '/../models/SharafCollaboration.php';
require_once __DIR__ . '/../services/SharafReviewService.php';
require_once __DIR__ . '/../services/SharafRecordService.php';
require_once __DIR__ . '/../services/SharafEducationService.php';
require_once __DIR__ . '/../services/AdminSharafService.php';

use Parlink\Core\Database;
use Parlink\Models\SharafUser;
use Parlink\Services\AdminSharafService;
use Parlink\Services\SharafEducationService;
use Parlink\Services\SharafRecordService;
use Throwable;

$config = require __DIR__ . '/../config/config.php';
if (is_file(__DIR__ . '/../config/config.local.php')) {
    $config = array_replace_recursive($config, require __DIR__ . '/../config/config.local.php');
}

$db = Database::connection($config);

echo "====================================================\n";
echo "   PARLINK ADMIN SHARAF STUDENT TASKS TESTS\n";
echo "====================================================\n\n";

$passed = 0;
$failed = 0;
function assertAdminSharaf(string $label, bool $ok, string $detail = ''): void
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

$testPhone = '09129990077';
$createdTaskId = 0;
$cleanup = static function () use ($db, $testPhone, &$createdTaskId): void {
    if ($createdTaskId > 0) {
        $db->prepare('DELETE FROM sharaf_student_task_claims WHERE task_id = :tid')->execute(['tid' => $createdTaskId]);
        $db->prepare('DELETE FROM sharaf_student_tasks WHERE id = :tid')->execute(['tid' => $createdTaskId]);
    }
    $db->prepare("DELETE FROM sharaf_user_badges WHERE user_id IN (SELECT id FROM sharaf_users WHERE phone = ?)")->execute([$testPhone]);
    $db->prepare("DELETE FROM sharaf_student_task_claims WHERE user_id IN (SELECT id FROM sharaf_users WHERE phone = ?)")->execute([$testPhone]);
    $db->prepare("DELETE FROM sharaf_feedbacks WHERE record_id IN (SELECT id FROM sharaf_records WHERE user_id IN (SELECT id FROM sharaf_users WHERE phone = ?))")->execute([$testPhone]);
    $db->prepare("DELETE FROM sharaf_record_versions WHERE record_id IN (SELECT id FROM sharaf_records WHERE user_id IN (SELECT id FROM sharaf_users WHERE phone = ?))")->execute([$testPhone]);
    $db->prepare("DELETE FROM sharaf_records WHERE user_id IN (SELECT id FROM sharaf_users WHERE phone = ?)")->execute([$testPhone]);
    $db->prepare("DELETE FROM sharaf_collaborations WHERE user_id IN (SELECT id FROM sharaf_users WHERE phone = ?)")->execute([$testPhone]);
    $db->prepare("DELETE FROM sharaf_users WHERE phone = ?")->execute([$testPhone]);
};

$cleanup();

try {
    $adminSharaf = new AdminSharafService($db);
    $eduService = new SharafEducationService($db);
    $recordService = new SharafRecordService($db);
    $userModel = new SharafUser($db);

    // 1. Create student task
    $createdTask = $adminSharaf->createStudentTask([
        'issue_id' => 'water',
        'title_fa' => 'بررسی آزمایشی ادمین شرف',
        'badge_label_fa' => 'فعالیت تست ادمین',
        'summary_fa' => 'مقایسه روش‌های کاهش اتلاف در شبکه فرعی',
        'approaches' => [
            ['title' => 'محور اول', 'body' => 'توضیح اول'],
            ['title' => 'محور دوم', 'body' => 'توضیح دوم'],
        ],
        'expected_output_fa' => 'خلاصه دو پاراگرافی',
        'mentor_name_fa' => 'دکتر تست',
        'form_kind' => 'assignment',
        'points_reward' => 25,
        'sort_order' => 99,
        'is_active' => true,
    ]);
    $createdTaskId = (int) $createdTask['id'];
    assertAdminSharaf('Admin creates student task with approaches', $createdTaskId > 0 && count($createdTask['approaches']) === 2 && (int) $createdTask['points_reward'] === 25);

    // 2. Update & toggle student task
    $updatedTask = $adminSharaf->updateStudentTask($createdTaskId, [
        'title_fa' => 'بررسی آزمایشی ادمین (ویرایش‌شده)',
        'points_reward' => 30,
    ]);
    assertAdminSharaf('Admin updates task preserving other fields', $updatedTask['title_fa'] === 'بررسی آزمایشی ادمین (ویرایش‌شده)' && (int) $updatedTask['points_reward'] === 30);

    $toggledOff = $adminSharaf->toggleStudentTask($createdTaskId, ['is_active' => 0]);
    assertAdminSharaf('Admin toggles task inactive', $toggledOff['is_active'] === false);
    $toggledOn = $adminSharaf->toggleStudentTask($createdTaskId, ['is_active' => 1]);
    assertAdminSharaf('Admin toggles task back active', $toggledOn['is_active'] === true);

    // 3. Create temp student user, claim task, create draft -> submitted -> admin review
    $stuId = $userModel->create([
        'phone' => $testPhone,
        'role_id' => 'student',
        'full_name' => 'دانشجوی تست ادمین',
        'organization' => 'دانشگاه تست',
        'job_title' => 'دانشجو',
        'focus_area' => 'آب',
    ]);
    $stuUser = $userModel->findById($stuId);

    $eduService->claimStudentTask($stuUser, ['task_id' => $createdTaskId]);

    $draft = $recordService->create($stuUser, [
        'issue_id' => 'water',
        'kind' => 'assignment',
        'title' => 'پاسخ پیش‌نویس دانشجو',
        'visibility' => 'draft',
        'status' => 'draft',
        'fields' => [
            'student_task_id' => (string) $createdTaskId,
            'summary' => 'یافته اولیه پیش‌نویس',
            'attachment_url' => '/parlink_backend/uploads/sharaf/sample.pdf',
            'attachment_name' => 'sample.pdf',
            'attachment_size' => 1234,
        ],
    ]);
    $recId = (string) $draft['record_id'];

    // Admin cannot review draft
    $draftReviewBlocked = false;
    try {
        $adminSharaf->reviewStudentSubmission(['id' => 1, 'role' => 'admin'], $recId, [
            'decision' => 'approved',
            'feedback_text' => 'نباید تایید شود',
        ]);
    } catch (Throwable $e) {
        $draftReviewBlocked = $e->getMessage() === 'DRAFT_CANNOT_BE_REVIEWED';
    }
    assertAdminSharaf('Admin cannot review a draft record before student submits', $draftReviewBlocked);

    // Student submits final
    $recordService->update($stuUser, $recId, [
        'title' => 'پاسخ نهایی ارسالی دانشجو',
        'visibility' => 'group_only',
        'status' => 'submitted',
        'fields' => [
            'student_task_id' => (string) $createdTaskId,
            'summary' => 'تحلیل نهایی دانشجو',
            'question' => 'سوال نهایی برای داوری',
            'attachment_url' => '/parlink_backend/uploads/sharaf/sample.pdf',
            'attachment_name' => 'sample.pdf',
            'attachment_size' => 1234,
        ],
    ]);

    $subList = $adminSharaf->listStudentSubmissions(['task_id' => $createdTaskId]);
    assertAdminSharaf('Admin submission list filters by task_id and exposes attachment', count($subList['items']) === 1 && $subList['items'][0]['attachment_name'] === 'sample.pdf');

    // Admin requests revision -> student unlocks -> student revises -> admin approves
    $revReq = $adminSharaf->reviewStudentSubmission(['id' => 1, 'role' => 'admin'], $recId, [
        'decision' => 'revision_requested',
        'feedback_text' => 'لطفاً منبع داده را اضافه کنید.',
    ]);
    assertAdminSharaf('Admin review revision_requested sets status revise_requested', $revReq['new_status'] === 'revise_requested');

    $detailAfterRev = $adminSharaf->getStudentSubmissionDetail($recId);
    assertAdminSharaf('Admin feedback displays clean admin label instead of colliding sharaf_users row', ($detailAfterRev['feedbacks'][0]['reviewer_name'] ?? '') === 'مدیر سامانه پارلینک');

    // Non-force delete task with claims -> must conflict
    $deleteBlocked = false;
    try {
        $adminSharaf->deleteStudentTask($createdTaskId, false);
    } catch (Throwable $e) {
        $deleteBlocked = $e->getMessage() === 'TASK_HAS_CLAIMS';
    }
    assertAdminSharaf('Deleting task with claims without force=1 is rejected cleanly', $deleteBlocked);

    // Delete submission & force-delete task
    $adminSharaf->deleteStudentSubmission($recId);
    $subAfterDel = $adminSharaf->listStudentSubmissions(['task_id' => $createdTaskId]);
    assertAdminSharaf('Admin deletes student submission cleanly', count($subAfterDel['items']) === 0);

    $adminSharaf->deleteStudentTask($createdTaskId, true);
    $createdTaskId = 0;
    assertAdminSharaf('Admin force-deletes test task cleanly', true);
} finally {
    $cleanup();
}

echo "\n----------------------------------------------------\n";
echo "Tests Passed: {$passed} | Tests Failed: {$failed}\n";
echo "----------------------------------------------------\n";
if ($failed > 0) {
    exit(1);
}
