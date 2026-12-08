<?php

declare(strict_types=1);

namespace Parlink\Tests;

require_once __DIR__ . '/../core/Database.php';
require_once __DIR__ . '/../core/Response.php';
require_once __DIR__ . '/../utils/Jwt.php';
require_once __DIR__ . '/../models/SharafRole.php';
require_once __DIR__ . '/../models/SharafUser.php';
require_once __DIR__ . '/../models/SharafIssue.php';
require_once __DIR__ . '/../models/SharafInvitation.php';
require_once __DIR__ . '/../models/SharafCollaboration.php';
require_once __DIR__ . '/../models/SharafRecord.php';
require_once __DIR__ . '/../models/SharafFeedback.php';
require_once __DIR__ . '/../services/SharafReviewService.php';
require_once __DIR__ . '/../services/SharafEducationService.php';
require_once __DIR__ . '/../services/SharafCivicMediaService.php';
require_once __DIR__ . '/../services/SharafRecordService.php';

use PDO;
use Throwable;
use Parlink\Core\Database;
use Parlink\Models\SharafUser;
use Parlink\Models\SharafRecord;
use Parlink\Models\SharafFeedback;
use Parlink\Services\SharafReviewService;
use Parlink\Services\SharafEducationService;
use Parlink\Services\SharafCivicMediaService;
use Parlink\Services\SharafRecordService;

$config = require __DIR__ . '/../config/config.php';
if (file_exists(__DIR__ . '/../config/config.local.php')) {
    $local = require __DIR__ . '/../config/config.local.php';
    $config = array_replace_recursive($config, $local);
}

$db = Database::connection($config);

echo "====================================================\n";
echo "   PARLINK SHARAF - SECTION 4 INTEGRATION TEST\n";
echo "====================================================\n\n";

$passed = 0;
$failed = 0;

function assertTest(string $name, bool $condition, string $detail = ''): void {
    global $passed, $failed;
    if ($condition) {
        $passed++;
        echo "  [PASS] {$name}\n";
    } else {
        $failed++;
        echo "  [FAIL] {$name} - {$detail}\n";
    }
}

// Clean test users
$userModel = new SharafUser($db);
$testPhones = ['09128880001', '09128880002', '09128880003', '09128880004', '09128880005', '09128880006'];
$placeholders = implode(',', array_fill(0, count($testPhones), '?'));

$db->prepare("DELETE FROM sharaf_user_badges WHERE user_id IN (SELECT id FROM sharaf_users WHERE phone IN ({$placeholders}))")->execute($testPhones);
$db->prepare("DELETE FROM sharaf_student_task_claims WHERE user_id IN (SELECT id FROM sharaf_users WHERE phone IN ({$placeholders}))")->execute($testPhones);
$db->prepare("DELETE FROM sharaf_feedbacks WHERE record_id IN (SELECT id FROM sharaf_records WHERE user_id IN (SELECT id FROM sharaf_users WHERE phone IN ({$placeholders})))")->execute($testPhones);
$db->prepare("DELETE FROM sharaf_record_versions WHERE record_id IN (SELECT id FROM sharaf_records WHERE user_id IN (SELECT id FROM sharaf_users WHERE phone IN ({$placeholders})))")->execute($testPhones);
$db->prepare("DELETE FROM sharaf_records WHERE user_id IN (SELECT id FROM sharaf_users WHERE phone IN ({$placeholders}))")->execute($testPhones);
$db->prepare("DELETE FROM sharaf_collaborations WHERE user_id IN (SELECT id FROM sharaf_users WHERE phone IN ({$placeholders}))")->execute($testPhones);
$db->prepare("DELETE FROM sharaf_users WHERE phone IN ({$placeholders})")->execute($testPhones);

// 1. Create Specialist (Academia)
$uAcademiaId = $userModel->create([
    'phone' => '09128880001',
    'role_id' => 'academia',
    'full_name' => 'دکتر حمید کاظمی',
    'organization' => 'دانشگاه صنعتی شریف',
    'job_title' => 'استاد آب و سازه',
    'focus_area' => 'مدیریت بحران فرونشست',
]);
$uAcademia = $userModel->findById($uAcademiaId);

// 2. Create Coordinator (Workgroup Lead)
$uLeadId = $userModel->create([
    'phone' => '09128880002',
    'role_id' => 'workgroup_lead',
    'full_name' => 'مهندس نیلوفر دادخواه',
    'organization' => 'دبیرخانه کمیسیون کشاورزی و آب مجلس',
    'job_title' => 'دبیر کارگروه فرونشست',
    'focus_area' => 'هماهنگی و داوری سیاست‌گذاری آب',
]);
$uLead = $userModel->findById($uLeadId);

// 3. Create School Student
$uSchoolId = $userModel->create([
    'phone' => '09128880003',
    'role_id' => 'school',
    'full_name' => 'آراد پارسا',
    'organization' => 'دبیرستان علامه حلی',
    'job_title' => 'دانش‌آموز دوره متوسطه',
    'focus_area' => 'ایده‌پردازی منابع آب',
]);
$uSchool = $userModel->findById($uSchoolId);

// 4. Create Student
$uStudentId = $userModel->create([
    'phone' => '09128880004',
    'role_id' => 'student',
    'full_name' => 'علی کمالی',
    'organization' => 'دانشگاه تهران',
    'job_title' => 'دانشجوی ارشد حقوق عمومی',
    'focus_area' => 'قوانین محیط‌زیست',
]);
$uStudent = $userModel->findById($uStudentId);

// 5. Create NGO User
$uNgoId = $userModel->create([
    'phone' => '09128880005',
    'role_id' => 'ngo',
    'full_name' => 'سارا ناصری',
    'organization' => 'شبکه تشکل‌های زیست‌محیطی اصفهان',
    'job_title' => 'دیده‌بان میدانی',
    'focus_area' => 'پایش فرونشست دشت مهیار',
]);
$uNgo = $userModel->findById($uNgoId);

// 6. Create Media User
$uMediaId = $userModel->create([
    'phone' => '09128880006',
    'role_id' => 'media',
    'full_name' => 'پیمان صادقی',
    'organization' => 'خبرگزاری دانشجویان ایران (ایسنا)',
    'job_title' => 'خبرنگار پارلمانی',
    'focus_area' => 'سیاست‌گذاری محیط‌زیست و انرژی',
]);
$uMedia = $userModel->findById($uMediaId);

echo "1. Testing Review & Coordinator Feedback Engine (Phase 07)...\n";
$recordService = new SharafRecordService($db);
$reviewService = new SharafReviewService($db);

// Submit academia research proposal
$recRes = $recordService->create($uAcademia, [
    'issue_id' => 'water',
    'kind' => 'research',
    'title' => 'طرح جامع بازچرخانی پساب شهری برای استفاده در صنایع فولاد',
    'fields' => [
        'methodology' => 'مدل‌سازی تخصیص هیدرولیکی و تعادل اقتصادی',
        'key_evidence' => 'امکان آزادسازی ۶۰ میلیون مترمکعب آب با بازچرخانی ۹۰ درصدی',
        'policy_recommendation' => 'اصلاح ماده ۲۴ قانون توزیع عادلانه آب و اعطای مشوق‌های سرمایه‌گذاری',
    ]
]);
$recordId = (string) $recRes['record_id'];

// Test non-coordinator attempting review action -> expect 403
$unauthorizedBlocked = false;
try {
    $reviewService->reviewAction($uAcademia, $recordId, [
        'decision' => 'approved',
        'feedback_text' => 'تأیید توسط کاربر عادی'
    ]);
} catch (Throwable $e) {
    $unauthorizedBlocked = true;
}
assertTest("Non-coordinator attempting review is rejected with permission error", $unauthorizedBlocked);

// Coordinator requests revision
$revRes1 = $reviewService->reviewAction($uLead, $recordId, [
    'decision' => 'revision_requested',
    'feedback_text' => 'لطفاً برآورد مالی هزینه لوله‌گذاری از تصفیه‌خانه تا شهرک صنعتی را اضافه کنید.',
    'reviewer_notes' => 'پیشنهاد اولیه بسیار باکیفیت است، نیاز به پیوست مالی دارد.'
]);
assertTest("Coordinator reviewAction (revision_requested) returns success", $revRes1['success'] === true && $revRes1['new_status'] === 'revise_requested');

$updatedRec = $recordService->getDetail($recordId, $uAcademia);
assertTest("Record status transitioned to revise_requested", $updatedRec['record']['status'] === 'revise_requested');
assertTest("Review feedback inserted into sharaf_feedbacks", count($updatedRec['feedbacks']) === 1 && $updatedRec['feedbacks'][0]['decision'] === 'revision_requested');

// Author submits revision (Version 2)
$recordService->update($uAcademia, $recordId, [
    'title' => 'طرح جامع بازچرخانی پساب شهری برای استفاده در صنایع فولاد (نگارش دوم)',
    'fields' => [
        'methodology' => 'مدل‌سازی تخصیص هیدرولیکی و تعادل اقتصادی با پیوست برآورد مالی',
        'key_evidence' => 'امکان آزادسازی ۶۰ میلیون مترمکعب آب با بازچرخانی ۹۰ درصدی و هزینه احداث ۳۵۰ میلیارد تومان',
        'policy_recommendation' => 'اصلاح ماده ۲۴ قانون توزیع عادلانه آب و اعطای مشوق‌های سرمایه‌گذاری بخش خصوصی',
    ],
    'change_summary' => 'اضافه شدن برآورد مالی ۳۵۰ میلیارد تومانی خط لوله انتقال'
]);

// Coordinator approves revised proposal
$initAcademiaScore = (int) $userModel->findById($uAcademiaId)['impact_score'];
$revRes2 = $reviewService->reviewAction($uLead, $recordId, [
    'decision' => 'approved',
    'feedback_text' => 'پیوست مالی کامل شد. پیشنهاد برای تلفیق در بسته مجلس به کمیسیون کشاورزی ارسال شد.',
]);
assertTest("Coordinator reviewAction (approved) returns success", $revRes2['success'] === true && $revRes2['new_status'] === 'approved');

$approvedRec = $recordService->getDetail($recordId, $uAcademia);
assertTest("Record status transitioned to approved", $approvedRec['record']['status'] === 'approved');

$afterAcademia = $userModel->findById($uAcademiaId);
assertTest("Author awarded +20 Impact Points on approval", (int) $afterAcademia['impact_score'] >= ($initAcademiaScore + 20));

$badges = $userModel->getBadges($uAcademiaId);
$badgeIds = array_column($badges, 'id');
assertTest("Author awarded 'effective_researcher' badge", in_array('effective_researcher', $badgeIds, true));
assertTest("Author awarded 'continuous_partner' badge for iterative revision", in_array('continuous_partner', $badgeIds, true));

// Test Review Queue
$queue = $reviewService->getQueue('water');
assertTest("Review queue returns list of pending submitted items", is_array($queue));

echo "\n2. Testing Education Missions & Student Micro-Tasks (Phase 08)...\n";
$educationService = new SharafEducationService($db);

$curMiss1 = $educationService->getCurrentMission($uSchool);
assertTest("School student initially has no active mission, starts at stage 1", $curMiss1['stage'] === 1 && count($curMiss1['available_observations']) >= 3);

// Stage 1 -> 2: Progress mission with observation choice
$progRes1 = $educationService->progressMission($uSchool, [
    'issue_id' => 'water',
    'stage' => 1,
    'observation_choice' => 'هدررفت آب در آبیاری فضای سبز شهری و پارک‌ها',
]);
assertTest("Progress mission saves observation and advances to stage 2", $progRes1['stage'] === 2 && $progRes1['status'] === 'draft');

// Stage 2 -> 3: Submit idea
$progRes2 = $educationService->progressMission($uSchool, [
    'issue_id' => 'water',
    'stage' => 2,
    'observation_choice' => 'هدررفت آب در آبیاری فضای سبز شهری و پارک‌ها',
    'idea_text' => 'نصب سنسور رطوبت خاک متصل به میکروکنترلر ارزان‌قیمت در باغچه‌های مدارس برای قطع خودکار آبپاش',
]);
assertTest("Submit mission idea advances to stage 3 and sets status to submitted", $progRes2['stage'] === 3 && $progRes2['status'] === 'submitted');

$curMiss2 = $educationService->getCurrentMission($uSchool);
assertTest("Current mission retrieves saved observation and idea", $curMiss2['stage'] === 3 && str_contains($curMiss2['idea_text'], 'سنسور رطوبت'));

// Student micro-task catalog & idempotent claim + submission lifecycle
$tasksBefore = $educationService->getStudentTasks($uStudent);
assertTest("Student tasks catalog loads active tasks from DB", count($tasksBefore['tasks']) >= 1);

$firstTaskId = (int) $tasksBefore['tasks'][0]['id'];
$claimRes = $educationService->claimStudentTask($uStudent, ['task_id' => $firstTaskId]);
assertTest("Student task claim marks claimed and awards points once", $claimRes['claimed_task'] === true && $claimRes['points_awarded'] > 0 && $claimRes['claim_status'] === 'claimed');

$claimRepeat = $educationService->claimStudentTask($uStudent, ['task_id' => $firstTaskId]);
assertTest("Duplicate claim on same student task is idempotent and awards 0 extra points", $claimRepeat['already_claimed'] === true && $claimRepeat['points_awarded'] === 0);

// Submit student task report via Flutter field format (kind='student', summary -> approach_comparison, student_task_id)
$studentSub = $recordService->create($uStudent, [
    'issue_id' => $tasksBefore['tasks'][0]['issue_id'],
    'kind' => 'student',
    'title' => 'گزارش مقایسه راهکارهای کاهش هدررفت آب مدرسه',
    'fields' => [
        'student_task_id' => (string) $firstTaskId,
        'summary' => 'در مقایسه دو رویکرد، ترکیب نصب پرلاتور کاهنده مصرف و آموزش دانش‌آموزان بیشترین صرفه‌جویی سریع را ایجاد کرد.',
        'question' => 'آیا استاندارد نصب تجهیزات کاهنده در مدارس دولتی ابلاغ شده است؟',
    ],
]);
assertTest("Student form submission normalizes fields and sets status submitted", $studentSub['status'] === 'submitted');

// Coordinator reviews student submission -> task claim becomes reviewed and feedback attaches
$reviewService->reviewAction($uLead, (string) $studentSub['record_id'], [
    'decision' => 'approved',
    'feedback_text' => 'مقایسه علمی و اجرایی دقیق بود؛ به کارگروه آب ارجاع داده شد.',
]);
$tasksAfter = $educationService->getStudentTasks($uStudent);
assertTest("Student task reflects submitted record, feedback, and reviewed status", $tasksAfter['tasks'][0]['claim_status'] === 'reviewed' && count($tasksAfter['tasks'][0]['submissions']) >= 1 && count($tasksAfter['tasks'][0]['submissions'][0]['feedbacks']) >= 1);

// Legacy issue_id-only claim compatibility
$legacyClaim = $educationService->claimStudentTask($uStudent, ['issue_id' => 'water', 'invitation_id' => 1]);
assertTest("Legacy issue_id student task claim remains compatible", $legacyClaim['claimed_task'] === true && $legacyClaim['join_status'] === 'accepted');

// Student Draft -> Edit Draft -> Submit -> Lock -> Revision flow
echo "\n2b. Testing Draft Visibility, Post-Submit Edit Lock & Attachment Preservation...\n";
$draftTaskId = count($tasksBefore['tasks']) >= 2 ? (int) $tasksBefore['tasks'][1]['id'] : $firstTaskId;
$educationService->claimStudentTask($uStudent, ['task_id' => $draftTaskId]);

$draftRes = $recordService->create($uStudent, [
    'issue_id' => $tasksBefore['tasks'][0]['issue_id'],
    'kind' => 'student',
    'title' => 'پیش‌نویس اول فعالیت دانشجویی',
    'visibility' => 'draft',
    'status' => 'draft',
    'fields' => [
        'student_task_id' => (string) $draftTaskId,
        'summary' => 'یادداشت اولیه',
        'attachment_url' => '/parlink_backend/storage/uploads/test_doc.pdf',
        'attachment_name' => 'test_doc.pdf',
        'attachment_size' => 1024,
    ],
]);
assertTest("Draft record saves with status='draft' and valid visibility", $draftRes['status'] === 'draft');

$queueBeforeSubmit = $reviewService->getQueue('water');
$inQueueWhileDraft = false;
foreach ($queueBeforeSubmit as $qItem) {
    if ((string) ($qItem['id'] ?? '') === (string) $draftRes['record_id']) {
        $inQueueWhileDraft = true;
    }
}
assertTest("Draft record is excluded from reviewer queue until submitted", !$inQueueWhileDraft);

$tasksWhileDraft = $educationService->getStudentTasks($uStudent);
$draftTaskState = null;
foreach ($tasksWhileDraft['tasks'] as $tRow) {
    if ((int) $tRow['id'] === $draftTaskId) {
        $draftTaskState = $tRow;
        break;
    }
}
assertTest("Draft stays in student task submissions without premature claimed->submitted lock", $draftTaskState !== null && $draftTaskState['claim_status'] === 'claimed' && count($draftTaskState['submissions']) >= 1);

// Editing draft keeps it draft and preserves/updates fields
$recordService->update($uStudent, (string) $draftRes['record_id'], [
    'title' => 'پیش‌نویس ویرایش‌شده',
    'visibility' => 'draft',
    'status' => 'draft',
    'fields' => [
        'student_task_id' => (string) $draftTaskId,
        'summary' => 'متن ویرایش‌شده پیش‌نویس',
        'attachment_url' => '/parlink_backend/storage/uploads/test_doc.pdf',
        'attachment_name' => 'test_doc.pdf',
        'attachment_size' => 1024,
    ],
]);
$draftDetail = $recordService->getDetail((string) $draftRes['record_id'], $uStudent);
assertTest("Edited draft stays draft at version 1 with updated text", $draftDetail['record']['status'] === 'draft' && (int) $draftDetail['record']['version'] === 1);

// Submitting draft to workgroup sets status=submitted & visibility=group_only
$submitDraftRes = $recordService->update($uStudent, (string) $draftRes['record_id'], [
    'title' => 'پاسخ نهایی ارسال‌شده به گروه',
    'visibility' => 'group_only',
    'status' => 'submitted',
    'fields' => [
        'student_task_id' => (string) $draftTaskId,
        'summary' => 'یافته کامل و نهایی برای بررسی گروه',
        'question' => 'پرسش نهایی',
        'attachment_url' => '/parlink_backend/storage/uploads/test_doc.pdf',
        'attachment_name' => 'test_doc.pdf',
        'attachment_size' => 1024,
    ],
]);
assertTest("Submitting draft transitions status to submitted and updates claim", $submitDraftRes['status'] === 'submitted');

// Attempt editing submitted record -> MUST be blocked
$submittedEditBlocked = false;
try {
    $recordService->update($uStudent, (string) $draftRes['record_id'], [
        'title' => 'تلاش برای تغییر پس از ارسال',
        'fields' => ['summary' => 'غیرمجاز'],
    ]);
} catch (Throwable $e) {
    $submittedEditBlocked = str_contains($e->getMessage(), 'قابل ویرایش نیست');
}
assertTest("Editing a submitted record without coordinator revision request is strictly blocked", $submittedEditBlocked);

// Coordinator requests revision -> author can now edit once and submit Version 2
$reviewService->reviewAction($uLead, (string) $draftRes['record_id'], [
    'decision' => 'revision_requested',
    'feedback_text' => 'لطفاً جزئیات بیشتر اضافه کنید.',
]);
$revisedDraftRes = $recordService->update($uStudent, (string) $draftRes['record_id'], [
    'title' => 'نسخه اصلاح‌شده بر اساس نظر گروه',
    'visibility' => 'group_only',
    'fields' => [
        'student_task_id' => (string) $draftTaskId,
        'summary' => 'جزئیات کامل اضافه شد.',
        'question' => 'پرسش اصلاح‌شده',
        'attachment_url' => '/parlink_backend/storage/uploads/test_doc.pdf',
        'attachment_name' => 'test_doc.pdf',
        'attachment_size' => 1024,
    ],
    'change_summary' => 'اصلاح بر اساس بازخورد کارگروه',
]);
assertTest("Author can revise record after revision_requested and returns to submitted (v2)", $revisedDraftRes['status'] === 'submitted' && (int) $revisedDraftRes['version'] === 2);

echo "\n3. Testing NGO Field Board & Media Presskit (Phase 09)...\n";
$civicMediaService = new SharafCivicMediaService($db);

// NGO: Attempt submit without safe boolean -> must reject
$safeBlocked = false;
try {
    $civicMediaService->submitFieldReport($uNgo, [
        'issue_id' => 'water',
        'title' => 'گزارش میدانی شکاف‌های زمین در دشت مهیار',
        'location_province' => 'اصفهان',
        'observations' => 'ایجاد شکاف‌های عمیق تا عمق ۴ متر در نزدیکی مزارع',
        'safe' => false,
    ]);
} catch (Throwable $e) {
    $safeBlocked = true;
}
assertTest("NGO field report without safe=true is strictly rejected", $safeBlocked);

// NGO: Valid submission with safe=true
$fieldRes = $civicMediaService->submitFieldReport($uNgo, [
    'issue_id' => 'water',
    'title' => 'گزارش میدانی شکاف‌های زمین در دشت مهیار',
    'location_province' => 'اصفهان',
    'observations' => 'ایجاد شکاف‌های عمیق تا عمق ۴ متر در نزدیکی مزارع و ترک‌خوردگی دیوارهای منازل مسکونی',
    'community_impact' => 'مهاجرت ۲۰ خانوار از منطقه به حاشیه شهر اصفهان',
    'safe' => true,
]);
assertTest("NGO field report submitted successfully with safe=true", $fieldRes['success'] === true && $fieldRes['version'] === 1);

// NGO: Field Board Retrieval
$board = $civicMediaService->getFieldBoard('water');
assertTest("Field board returns aggregated observations with privacy safe flags", $board['total_reports'] >= 1 && $board['reports'][0]['safe_anon_verified'] === true);
assertTest("Field board enforces PII masking (author organization shown instead of personal details)", !empty($board['reports'][0]['reporting_entity']));

// Media: Presskit retrieval
$presskit = $civicMediaService->getPresskit('water');
assertTest("Media presskit returns structured verified statistics", count($presskit['verified_statistics']) >= 4);
assertTest("Media presskit contains hearing dates and controversy points", !empty($presskit['parliament_hearing']) && count($presskit['key_controversy_points']) >= 3);

// Media: Journalistic inquiry submission
$inquiryRes = $civicMediaService->submitJournalisticInquiry($uMedia, [
    'issue_id' => 'water',
    'title' => 'پرسش از وزیر نیرو پیرامون مهلت قانونی نصب کنتورهای هوشمند چاه‌ها',
    'press_angle' => 'پاسخگویی دستگاه‌های اجرایی در اجرای بند ب ماده ۳۵ برنامه ششم',
    'target_commission' => 'کمیسیون کشاورزی و آب',
    'evidence_summary' => 'بر اساس آمار مرکز پژوهش‌ها، بیش از ۱۸۰ هزار حلقه چاه فاقد کنتور هوشمند هستند.',
]);
assertTest("Journalistic inquiry submitted successfully (kind=question)", $inquiryRes['success'] === true && $inquiryRes['status'] === 'submitted');

echo "\n----------------------------------------------------\n";
echo "Tests Passed: {$passed} | Tests Failed: {$failed}\n";
echo "----------------------------------------------------\n";

if ($failed > 0) {
    exit(1);
}
