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
require_once __DIR__ . '/../services/SharafProfileService.php';
require_once __DIR__ . '/../services/SharafGamificationService.php';
require_once __DIR__ . '/../services/SharafAiService.php';
require_once __DIR__ . '/../services/SharafParliamentService.php';
require_once __DIR__ . '/../services/SharafRecordService.php';

use PDO;
use Throwable;
use Parlink\Core\Database;
use Parlink\Models\SharafUser;
use Parlink\Models\SharafRecord;
use Parlink\Models\SharafCollaboration;
use Parlink\Services\SharafProfileService;
use Parlink\Services\SharafGamificationService;
use Parlink\Services\SharafAiService;
use Parlink\Services\SharafParliamentService;
use Parlink\Services\SharafRecordService;

$config = require __DIR__ . '/../config/config.php';
if (file_exists(__DIR__ . '/../config/config.local.php')) {
    $local = require __DIR__ . '/../config/config.local.php';
    $config = array_replace_recursive($config, $local);
}

$db = Database::connection($config);

echo "====================================================\n";
echo "   PARLINK SHARAF - SECTION 5 INTEGRATION TEST\n";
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
$testPhones = ['09127770001', '09127770002', '09127770003', '09127770004'];
$placeholders = implode(',', array_fill(0, count($testPhones), '?'));

$db->prepare("DELETE FROM sharaf_ai_drafts WHERE user_id IN (SELECT id FROM sharaf_users WHERE phone IN ({$placeholders}))")->execute($testPhones);
$db->prepare("DELETE FROM sharaf_posts WHERE user_id IN (SELECT id FROM sharaf_users WHERE phone IN ({$placeholders}))")->execute($testPhones);
$db->prepare("DELETE FROM sharaf_portfolio_works WHERE user_id IN (SELECT id FROM sharaf_users WHERE phone IN ({$placeholders}))")->execute($testPhones);
$db->prepare("DELETE FROM sharaf_user_badges WHERE user_id IN (SELECT id FROM sharaf_users WHERE phone IN ({$placeholders}))")->execute($testPhones);
$db->prepare("DELETE FROM sharaf_feedbacks WHERE record_id IN (SELECT id FROM sharaf_records WHERE user_id IN (SELECT id FROM sharaf_users WHERE phone IN ({$placeholders})))")->execute($testPhones);
$db->prepare("DELETE FROM sharaf_record_versions WHERE record_id IN (SELECT id FROM sharaf_records WHERE user_id IN (SELECT id FROM sharaf_users WHERE phone IN ({$placeholders})))")->execute($testPhones);
$db->prepare("DELETE FROM sharaf_parliament_packets WHERE issue_id = 'water' AND id LIKE 'pkt_%'")->execute();
$db->prepare("DELETE FROM sharaf_records WHERE user_id IN (SELECT id FROM sharaf_users WHERE phone IN ({$placeholders}))")->execute($testPhones);
$db->prepare("DELETE FROM sharaf_collaborations WHERE user_id IN (SELECT id FROM sharaf_users WHERE phone IN ({$placeholders}))")->execute($testPhones);
$db->prepare("DELETE FROM sharaf_users WHERE phone IN ({$placeholders})")->execute($testPhones);

// 1. Create Author (Academia Specialist)
$uAuthorId = $userModel->create([
    'phone' => '09127770001',
    'role_id' => 'academia',
    'full_name' => 'دکتر مریم شمس',
    'organization' => 'دانشگاه صنعتی امیرکبیر',
    'job_title' => 'دانشیار مهندسی ژئوتکنیک',
    'focus_area' => 'پایش نشست زمین و مخاطرات سازه‌ای',
]);
$uAuthor = $userModel->findById($uAuthorId);

// 2. Create MP Office User
$uMpId = $userModel->create([
    'phone' => '09127770002',
    'role_id' => 'mp_office',
    'full_name' => 'دکتر رضا فلاحی (دفتر نماینده)',
    'organization' => 'کمیسیون عمران و کشاورزی مجلس',
    'job_title' => 'مشاور ارشد تقنینی',
    'focus_area' => 'بررسی بسته‌های سیاستی',
]);
$uMp = $userModel->findById($uMpId);

// 3. Create Peer User
$uPeerId = $userModel->create([
    'phone' => '09127770003',
    'role_id' => 'student',
    'full_name' => 'سعید مرادی',
    'organization' => 'دانشگاه علم و صنعت',
    'job_title' => 'دانشجوی ارشد',
    'focus_area' => 'آب و محیط‌زیست',
]);
$uPeer = $userModel->findById($uPeerId);

// 4. Create Coordinator User
$uCoordId = $userModel->create([
    'phone' => '09127770004',
    'role_id' => 'network_secretary',
    'full_name' => 'دکتر بهرام توکلی',
    'organization' => 'دبیرخانه شبکه راهبردی فرهیختگان مجلس',
    'job_title' => 'دبیر شبکه',
    'focus_area' => 'تلفیق بسته‌های قانون‌گذاری',
]);
$uCoord = $userModel->findById($uCoordId);

echo "1. Testing Multi-Perspective Profile Engine (Phase 10)...\n";
$profileService = new SharafProfileService($db);

// Author adds a public post and an MP-only post
$pPubRes = $profileService->addPost($uAuthorId, [
    'title' => 'تحلیل هیدرولوژی دشت قزوین',
    'body' => 'گزارش تحلیلی پیرامون وضعیت سفره‌های زیرزمینی دشت قزوین و نیاز به تجدیدنظر در مجوزها.',
    'format' => 'یادداشت',
    'audience' => 'all',
]);
assertTest("Author creates public post", $pPubRes['success'] === true && $pPubRes['post_id'] > 0);

$pRepRes = $profileService->addPost($uAuthorId, [
    'title' => 'گزارش محرمانه فنی به کمیسیون آب مجلس',
    'body' => 'شواهد فرونشست در نزدیکی خط راه‌آهن سریع‌السیر و ضرورت اقدام فوری تقنینی.',
    'format' => 'گزارش ویژه',
    'audience' => 'rep',
]);
assertTest("Author creates MP-exclusive post", $pRepRes['success'] === true && $pRepRes['post_id'] > 0);

// Add portfolio work
$wRes = $profileService->addPortfolioWork($uAuthorId, [
    'title' => 'سامانه پایش راداری فرونشست زمین',
    'work_type' => 'پروژه پژوهشی',
    'summary' => 'طراحی و پیاده‌سازی سامانه پایش فرونشست با استفاده از ماهواره Sentinel-1',
    'result' => 'کاهش خطای برآورد نشست زمین به کمتر از ۵ میلیمتر در سال',
    'role_contribution' => 'مدیر پروژه و طراح الگوریتم پردازش تصویر',
    'audience' => 'all',
]);
assertTest("Author adds portfolio work", $wRes['success'] === true && $wRes['work_id'] > 0);

// Perspective: Owner
$pOwner = $profileService->getProfile($uAuthorId, $uAuthor);
assertTest("Owner perspective sees both public and rep-exclusive posts", count($pOwner['posts']) === 2, "Count: " . count($pOwner['posts']));
assertTest("Owner perspective user data contains contact phone", !empty($pOwner['user']['phone']));

// Perspective: MP (Member of Parliament)
$pRep = $profileService->getProfile($uAuthorId, $uMp);
assertTest("MP perspective sees both public and rep-exclusive posts", count($pRep['posts']) === 2, "Count: " . count($pRep['posts']));

// Perspective: Peer (Public/Network Member)
$pPeer = $profileService->getProfile($uAuthorId, $uPeer);
assertTest("Peer perspective sees ONLY audience=all post (rep-exclusive hidden)", count($pPeer['posts']) === 1, "Count: " . count($pPeer['posts']));
assertTest("Peer perspective masks private phone", empty($pPeer['user']['phone']));

// Update Privacy Matrix
$privRes = $profileService->updatePrivacy($uAuthorId, [
    'about' => true,
    'skills' => true,
    'posts' => false,
    'works' => true,
    'available' => true,
]);
assertTest("Update privacy matrix succeeds", $privRes['success'] === true && $privRes['privacy_settings']['posts'] === false);

echo "\n2. Testing Gamification & Quests Engine (Phase 11)...\n";
$gamificationService = new SharafGamificationService($db);

$collabModel = new SharafCollaboration($db);
$collabModel->setStatus($uAuthorId, 'water', 'accepted');

$recordService = new SharafRecordService($db);
$recRes = $recordService->create($uAuthor, [
    'issue_id' => 'water',
    'kind' => 'research',
    'title' => 'راهکارهای تقنینی مهار فرونشست دشت‌های بحرانی',
    'fields' => [
        'methodology' => 'تحلیل سری‌های زمانی InSAR و شبیه‌سازی عددی',
        'key_evidence' => 'فرونشست ۱۶ سانتی‌متری و تهدید سازه‌های حیاتی',
        'policy_recommendation' => 'اصلاح بند ۳ قانون توزیع عادلانه آب',
    ]
]);
$recordId = (string) $recRes['record_id'];

$gStatus = $gamificationService->getStatus($uAuthor);
assertTest("Gamification returns active quests and badges list", count($gStatus['quests']) >= 5 && count($gStatus['badges']) >= 4);

// Quest 1 (profile) and Quest 2 (collaboration) should be completed
$questProfile = null;
foreach ($gStatus['quests'] as $q) {
    if ($q['id'] === 'quest_profile') $questProfile = $q;
}
assertTest("Profile quest evaluated as completed", $questProfile !== null && $questProfile['completed'] === true);

// Claim Quest reward
$claimQuestRes = $gamificationService->claimQuest($uAuthor, 'quest_profile');
assertTest("Claim completed quest awards points", $claimQuestRes['success'] === true && $claimQuestRes['points_awarded'] === 10);

echo "\n3. Testing AI Policy Assistant & Structuring Engine (Phase 12)...\n";
$aiService = new SharafAiService($db, $config);

$aiResult = $aiService->generate($uAuthorId, [
    'issue_id' => 'water',
    'mode' => 0, // صورت‌بندی مسئله
    'topic' => 'فرونشست زمین و تخریب زیرساخت‌های ریلی در دشت مهیار',
    'text' => 'به دلیل برداشت بیش از حد مجاز از چاه‌های کشاورزی، سطح سفره آب زیرزمینی سالانه ۱.۵ متر افت کرده و شکاف‌های عمیقی تا فاصله ۵۰ متری ریل راه‌آهن اصفهان-شیراز ایجاد شده است.',
]);
assertTest("AI Policy assistant generates structured proposal", $aiResult['success'] === true && !empty($aiResult['result']['structured_title']));
assertTest("AI result contains key_points and policy_implications", count($aiResult['result']['key_points']) >= 2 && !empty($aiResult['result']['policy_implications']));

// Check saved drafts in database
$savedDrafts = $aiService->getSavedDrafts($uAuthorId);
assertTest("Generated AI draft saved to sharaf_ai_drafts table", count($savedDrafts) >= 1 && $savedDrafts[0]['mode'] === 0);

echo "\n4. Testing Parliament Pipeline & Packet Compiler (Phase 13)...\n";
$parliamentService = new SharafParliamentService($db);

// Approve author's record so it can be compiled
$recordService->update($uAuthor, $recordId, [
    'title' => 'راهکارهای تقنینی مهار فرونشست دشت‌های بحرانی (ویرایش دوم)',
    'fields' => [
        'methodology' => 'تحلیل سری‌های زمانی InSAR و شبیه‌سازی عددی به همراه پایش میدانی',
        'key_evidence' => 'فرونشست ۱۶ سانتی‌متری و تهدید سازه‌های حیاتی راه‌آهن',
        'policy_recommendation' => 'اصلاح بند ۳ قانون توزیع عادلانه آب و ممنوعیت اضافه برداشت',
    ],
    'change_summary' => 'اضافه شدن شواهد پایش میدانی راه‌آهن',
]);
$db->prepare('UPDATE sharaf_records SET status = "approved" WHERE id = :id')->execute(['id' => $recordId]);

// Step 1: Query Pipeline
$pipeline = $parliamentService->getPipeline('water');
assertTest("Pipeline returns 5-step workflow", count($pipeline['pipeline_steps']) === 5);
assertTest("Pipeline shows approved records count >= 1", count($pipeline['approved_records']) >= 1);

// Step 2: Coordinator compiles packet
$packetRes = $parliamentService->compilePacket($uCoord, [
    'issue_id' => 'water',
    'title' => 'بسته سیاستی جامع حکمرانی آب و مهار بحران فرونشست دشت‌های مرکزی',
    'summary' => 'تلفیق یافته‌های دانشگاهی، تجارب خبرگان و گزارش‌های میدانی پیرامون اصلاح قوانین آب و تخصیص پساب.',
    'record_ids' => [$recordId],
]);
assertTest("Coordinator compiles official packet", $packetRes['success'] === true && !empty($packetRes['packet_ref']));
$packetId = (string) $packetRes['packet_id'];

// Check included record status changed to 'packet_ready'
$recDetail = $recordService->getDetail($recordId, $uAuthor);
assertTest("Included record status transitioned to packet_ready", $recDetail['record']['status'] === 'packet_ready');

// Check author awarded 'parliament_bridge' badge
$authorBadges = $userModel->getBadges($uAuthorId);
$authorBadgeIds = array_column($authorBadges, 'id');
assertTest("Author awarded prestigious 'parliament_bridge' badge", in_array('parliament_bridge', $authorBadgeIds, true));

// Step 3: MP submits inquiry on packet
$inquiryRes = $parliamentService->submitMpInquiry($uMp, $packetId, 'آیا برآورد هزینه جایگزینی پساب به جای آب خام برای صنایع ذوب‌آهن نیز در این بسته لحاظ شده است؟');
assertTest("MP submits follow-up inquiry on packet", $inquiryRes['success'] === true && $inquiryRes['status'] === 'question_received');

// Verify pipeline step 4 is updated
$pipelineAfter = $parliamentService->getPipeline('water');
assertTest("Pipeline step 4 (MP review) shows has_inquiry=true", $pipelineAfter['pipeline_steps'][3]['has_inquiry'] === true);

echo "\n----------------------------------------------------\n";
echo "Tests Passed: {$passed} | Tests Failed: {$failed}\n";
echo "----------------------------------------------------\n";

if ($failed > 0) {
    exit(1);
}
