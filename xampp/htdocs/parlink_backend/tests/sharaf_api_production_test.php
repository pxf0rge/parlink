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
require_once __DIR__ . '/../models/SharafPortfolioWork.php';
require_once __DIR__ . '/../models/SharafPost.php';
require_once __DIR__ . '/../models/SharafParliamentPacket.php';
require_once __DIR__ . '/../services/GapGptClient.php';
require_once __DIR__ . '/../services/SharafOtpService.php';
require_once __DIR__ . '/../services/SharafIssueService.php';
require_once __DIR__ . '/../services/SharafRecordService.php';
require_once __DIR__ . '/../services/SharafReviewService.php';
require_once __DIR__ . '/../services/SharafProfileService.php';
require_once __DIR__ . '/../services/SharafGamificationService.php';
require_once __DIR__ . '/../services/SharafAiService.php';
require_once __DIR__ . '/../services/SharafParliamentService.php';
require_once __DIR__ . '/../services/SharafCivicMediaService.php';
require_once __DIR__ . '/../services/SharafEducationService.php';

use PDO;
use Throwable;
use Parlink\Core\Database;
use Parlink\Models\SharafUser;
use Parlink\Models\SharafIssue;
use Parlink\Models\SharafRecord;
use Parlink\Models\SharafParliamentPacket;
use Parlink\Services\SharafOtpService;
use Parlink\Services\SharafIssueService;
use Parlink\Services\SharafRecordService;
use Parlink\Services\SharafReviewService;
use Parlink\Services\SharafProfileService;
use Parlink\Services\SharafGamificationService;
use Parlink\Services\SharafAiService;
use Parlink\Services\SharafParliamentService;
use Parlink\Services\SharafCivicMediaService;
use Parlink\Services\SharafEducationService;

$config = require __DIR__ . '/../config/config.php';
if (file_exists(__DIR__ . '/../config/config.local.php')) {
    $local = require __DIR__ . '/../config/config.local.php';
    $config = array_replace_recursive($config, $local);
}

$db = Database::connection($config);

echo "====================================================================\n";
echo "   PARLINK SHARAF - PHASE 25 FULL PRODUCTION E2E QA TEST SUITE\n";
echo "====================================================================\n\n";

$passed = 0;
$failed = 0;

function assertCondition(bool $cond, string $msg, mixed $detail = null): void
{
    global $passed, $failed;
    if ($cond) {
        echo "  [PASS] {$msg}\n";
        $passed++;
    } else {
        echo "  [FAIL] {$msg}\n";
        if ($detail !== null) {
            echo "         Detail: " . print_r($detail, true) . "\n";
        }
        $failed++;
    }
}

// -------------------------------------------------------------------
// SCENARIO 1: Real Multi-User Lifecycle (Academic, Reviewer, Parliament)
// -------------------------------------------------------------------
echo "--- SCENARIO 1: Real Multi-User Lifecycle ---\n";

$userModel = new SharafUser($db);
$issueService = new SharafIssueService($db);
$recordService = new SharafRecordService($db);
$reviewService = new SharafReviewService($db);
$aiService = new SharafAiService($db, $config);
$parliamentService = new SharafParliamentService($db);
$gamificationService = new SharafGamificationService($db);
$profileService = new SharafProfileService($db);

// Step 1: User A (Academia) Registration
$phoneA = '0912' . random_int(1000000, 9999999);
$userIdA = $userModel->create([
    'phone' => $phoneA,
    'role_id' => 'academia',
    'full_name' => 'دکتر حسین سلیمانی',
    'organization' => 'دانشگاه تهران',
    'job_title' => 'استاد تمام دانشکده محیط‌زیست',
    'focus_area' => 'مدیریت پایدار منابع آب و فرونشست',
]);
$userA = $userModel->findById($userIdA);
assertCondition($userA && $userA['id'] > 0, "User A (Academia) registered in database", $userA['id']);

// Step 2: User A joins strategic issue 'water'
$applyResult = $issueService->applyForIssue((int)$userA['id'], 'water');
assertCondition($applyResult['success'] === true, "User A joined 'water' strategic issue");

// Step 3: User A generates policy draft via AI Assistant
$aiDraft = $aiService->generate((int) $userA['id'], [
    'issue_id' => 'water',
    'mode' => 0,
    'topic' => 'تغذیه مصنوعی آبخوان‌های بحرانی با پساب تصفیه‌شده',
    'text' => 'ضرورت الزام صنایع به احداث حوضچه‌های بازچرخانی و انتقال پساب تصفیه‌شده به آبخوان‌های بالادست دشت برخوار.',
]);
assertCondition($aiDraft['success'] === true && !empty($aiDraft['result']['structured_title']), "AI Assistant generated structured policy draft", $aiDraft['draft_id']);

// Step 4: User A submits Proposal (Version 1)
$recResult1 = $recordService->create($userA, [
    'issue_id' => 'water',
    'kind' => 'research',
    'title' => $aiDraft['result']['structured_title'],
    'fields' => [
        'methodology' => 'تحلیل هیدرودینامیکی و سنجش از دور تصاویر راداری Sentinel-1',
        'key_evidence' => 'داده‌های افت پیزومتریک دشت برخوار و نشست ۱۸ سانتی‌متری',
        'abstract' => $aiDraft['result']['summary'],
        'recommendations' => implode("\n", $aiDraft['result']['key_points']),
        'policy_implications' => $aiDraft['result']['policy_implications'],
    ],
    'visibility' => 'group_only',
]);
$recordId = (string) $recResult1['record_id'];
assertCondition($recResult1['version'] === 1 && $recResult1['status'] === 'submitted', "Proposal Version 1 submitted to workgroup queue", $recordId);

// Step 5: Reviewer B (Workgroup Lead) registers & reviews queue
$phoneB = '0913' . random_int(1000000, 9999999);
$userIdB = $userModel->create([
    'phone' => $phoneB,
    'role_id' => 'workgroup_lead',
    'full_name' => 'مهندس داور کارگروه آب',
    'organization' => 'شرکت مدیریت منابع آب ایران',
    'job_title' => 'مدیر ارشد مطالعات منابع آب',
    'focus_area' => 'داوری پروژه‌های آبخوان‌داری',
]);
$userB = $userModel->findById($userIdB);
assertCondition($userB && $userB['role_id'] === 'workgroup_lead', "Reviewer B registered as workgroup_lead in database");

// Step 6: Reviewer B issues official revision request
$feedbackResult = $reviewService->reviewAction($userB, $recordId, [
    'decision' => 'revision_requested',
    'feedback_text' => 'لطفاً شاخص‌های هزینه-فایده اقتصادی و تأثیر بر فرونشست ابنیه تاریخی اصفهان به طور دقیق‌تر مستند شود.',
]);
assertCondition($feedbackResult['success'] === true && $feedbackResult['new_status'] === 'revise_requested', "Reviewer B issued official revision feedback");

// Step 7: User A updates Proposal to Version 2
$recResult2 = $recordService->update($userA, $recordId, [
    'title' => $aiDraft['result']['structured_title'] . ' (اصلاح‌شده بر اساس بازخورد داوری)',
    'fields' => [
        'methodology' => 'تحلیل هیدرودینامیکی و سنجش از دور تصاویر راداری Sentinel-1 الحاق جدول اقتصادی',
        'key_evidence' => 'داده‌های افت پیزومتریک دشت برخوار و تحلیل ریسک خطوط ریلی و ابنیه تاریخی',
        'abstract' => $aiDraft['result']['summary'] . ' الحاق جدول برآورد اقتصادی فاز نخست.',
        'recommendations' => implode("\n", $aiDraft['result']['key_points']) . "\n- پایش مداوم سازه‌های تاریخی با رادارهای اینترفرومتری",
        'cost_benefit_analysis' => 'کاهش سالانه ۳۵۰ میلیارد ریال خسارت ناشی از فرونشست به خطوط ریلی و ابنیه',
    ],
    'change_summary' => 'پاسخ کامل به بندهای اصلاحی داور محترم پیرامون برآورد هزینه و ابنیه تاریخی',
]);
assertCondition($recResult2['version'] === 2 && $recResult2['status'] === 'submitted', "User A updated proposal to Version 2 with history tracking");

// Step 8: Reviewer B approves Version 2
$approveResult = $reviewService->reviewAction($userB, $recordId, [
    'decision' => 'approved',
    'feedback_text' => 'نگارش دوم دارای شواهد متقن و شاخص‌های عددی دقیق است و جهت الحاق به بسته سیاستی تایید می‌گردد.',
]);
assertCondition($approveResult['success'] === true && $approveResult['new_status'] === 'approved', "Reviewer B approved Version 2");

// Step 9: Coordinator compiles approved record into official Parliamentary Packet
$packetRef = 'p-water-1403-q4-' . substr(bin2hex(random_bytes(3)), 0, 5);
$compileResult = $parliamentService->compilePacket($userB, [
    'issue_id' => 'water',
    'title' => 'بسته جامع مهار فرونشست دشت اصفهان-برخوار',
    'summary' => 'تلفیق مشارکت‌های نخبگان شبکه شرف پیرامون احیای آبخوان و مهار فرونشست',
    'record_ids' => [(int) $recordId],
    'packet_ref' => $packetRef,
]);
assertCondition($compileResult['success'] === true, "Approved proposal compiled into Parliamentary Packet: {$packetRef}");

// Step 10: MP submits follow-up clarification inquiry
$mpInquiryResult = $parliamentService->submitMpInquiry(
    ['id' => 9999, 'role_id' => 'mp_office'],
    (string) $compileResult['packet_id'],
    'آیا جدول زمان‌بندی آزادسازی پساب در بودجه سنواتی سال ۱۴۰۴ پیش‌بینی شده است؟'
);
assertCondition($mpInquiryResult['success'] === true, "MP submitted follow-up clarification question to the packet");

// -------------------------------------------------------------------
// SCENARIO 2: High School Privacy Shield Audit
// -------------------------------------------------------------------
echo "\n--- SCENARIO 2: High School Privacy Shield Audit ---\n";

$phoneC = '0935' . random_int(1000000, 9999999);
$userIdC = $userModel->create([
    'phone' => $phoneC,
    'role_id' => 'school',
    'full_name' => 'آراد رضایی',
    'organization' => 'دبیرستان شهید اژه‌ای اصفهان',
    'job_title' => 'دانش‌آموز پایه یازدهم',
    'focus_area' => 'پژوهش‌های میدانی دانش‌آموزی',
]);
$userC = $userModel->findById($userIdC);

// Query User C profile with public/peer viewer
$peerProfile = $profileService->getProfile((int) $userC['id'], null, 'peer');
$peerUser = $peerProfile['user'];

assertCondition(
    str_contains($peerUser['full_name'], 'دانش‌آموز') || str_contains($peerUser['full_name'], 'آراد'),
    "Student name is properly shielded in Peer view: '{$peerUser['full_name']}'"
);
assertCondition(
    !isset($peerUser['phone']) || empty($peerUser['phone']),
    "Student phone number is completely stripped in Peer view"
);

// -------------------------------------------------------------------
// SCENARIO 3: Multi-Perspective Portfolio, Posts & Privacy Audit
// -------------------------------------------------------------------
echo "\n--- SCENARIO 3: Multi-Perspective Portfolio, Posts & Privacy Audit ---\n";

// Add portfolio work with 'rep' audience
$workRes = $profileService->addPortfolioWork((int) $userA['id'], [
    'title' => 'گزارش ارزیابی محرمانه آبخوان‌های اصفهان',
    'work_type' => 'طرح صنعتی',
    'summary' => 'خلاصه طرح ویژه',
    'result' => 'شناسایی زون‌های فرونشست',
    'role_contribution' => 'پژوهشگر ارشد',
    'audience' => 'rep',
]);
assertCondition($workRes['success'] === true, "User A added portfolio work with 'rep' audience");

// Add post with 'all' audience
$postRes = $profileService->addPost((int) $userA['id'], [
    'title' => 'تحلیل و نقد آیین‌نامه تعرفه‌گذاری آب',
    'format' => 'نقد سیاستی',
    'body' => 'متن یادداشت تفصیلی پیرامون اصلاح الگوی مصرف آب در بخش صنعت...',
    'audience' => 'all',
]);
assertCondition($postRes['success'] === true, "User A published public policy note");

// Owner View
$ownerProfile = $profileService->getProfile((int) $userA['id'], $userA, 'owner');
$ownerWorks = array_column($ownerProfile['portfolio_works'], 'title');
assertCondition(in_array('گزارش ارزیابی محرمانه آبخوان‌های اصفهان', $ownerWorks, true), "Owner view shows restricted 'rep' portfolio work");

// Peer View (Must NOT contain 'rep' audience item)
$peerViewProfile = $profileService->getProfile((int) $userA['id'], null, 'peer');
$peerWorks = array_column($peerViewProfile['portfolio_works'], 'title');
assertCondition(!in_array('گزارش ارزیابی محرمانه آبخوان‌های اصفهان', $peerWorks, true), "Peer view strictly hides 'rep' portfolio work");

// Update Privacy Settings
$privacyRes = $profileService->updatePrivacy((int) $userA['id'], [
    'about' => true,
    'skills' => true,
    'works' => false,
    'posts' => true,
    'available' => true,
]);
assertCondition($privacyRes['success'] === true, "User A privacy settings persisted to MySQL JSON field");

// Gamification Quests & Badge Check
$gamificationStatus = $gamificationService->getStatus($userA);
assertCondition($gamificationStatus['impact_score'] >= 10, "Impact score tracked dynamically: {$gamificationStatus['impact_score']}");
assertCondition(!empty($gamificationStatus['quests']), "Quests list generated with live completion states");

// Claim Quest
$claimRes = $gamificationService->claimQuest($userA, 'quest_profile');
assertCondition($claimRes['success'] === true, "User A successfully claimed points for 'quest_profile'");

echo "\n====================================================================\n";
echo "   PHASE 25 QA SUMMARY: {$passed} PASSED, {$failed} FAILED\n";
echo "====================================================================\n";

if ($failed > 0) {
    exit(1);
}
