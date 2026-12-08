<?php

declare(strict_types=1);

require_once __DIR__ . '/../core/Database.php';
require_once __DIR__ . '/../models/SharafRole.php';
require_once __DIR__ . '/../models/SharafUser.php';
require_once __DIR__ . '/../models/SharafIssue.php';
require_once __DIR__ . '/../models/SharafInvitation.php';
require_once __DIR__ . '/../models/SharafCollaboration.php';
require_once __DIR__ . '/../models/SharafRecord.php';
require_once __DIR__ . '/../models/SharafFeedback.php';
require_once __DIR__ . '/../models/SharafParliamentPacket.php';
require_once __DIR__ . '/../models/SharafPortfolioWork.php';
require_once __DIR__ . '/../models/SharafPost.php';

use Parlink\Core\Database;
use Parlink\Models\SharafRole;
use Parlink\Models\SharafUser;
use Parlink\Models\SharafIssue;
use Parlink\Models\SharafInvitation;
use Parlink\Models\SharafCollaboration;
use Parlink\Models\SharafRecord;
use Parlink\Models\SharafFeedback;
use Parlink\Models\SharafParliamentPacket;
use Parlink\Models\SharafPortfolioWork;
use Parlink\Models\SharafPost;

$config = require __DIR__ . '/../config/config.php';
if (file_exists(__DIR__ . '/../config/config.local.php')) {
    $local = require __DIR__ . '/../config/config.local.php';
    $config = array_replace_recursive($config, $local);
}

$pdo = Database::connection($config);
echo "=== RUNNING PARLINK SHARAF BACKEND MODELS TEST ===\n";

$passed = 0;
$failed = 0;

function assertTest(string $name, bool $condition): void {
    global $passed, $failed;
    if ($condition) {
        echo " [PASS] {$name}\n";
        $passed++;
    } else {
        echo " [FAIL] {$name}\n";
        $failed++;
    }
}

// 1. Test SharafRole
$roleModel = new SharafRole($pdo);
$roles = $roleModel->getAll();
assertTest("SharafRole::getAll() returns 7 roles", count($roles) === 7);
$academia = $roleModel->findById('academia');
assertTest("SharafRole::findById('academia') returns valid role", $academia !== null && $academia['default_kind'] === 'research');

// 2. Test SharafUser
$userModel = new SharafUser($pdo);
$testPhone = '09' . str_pad((string) random_int(100000000, 999999999), 9, '0', STR_PAD_LEFT);
$userId = $userModel->create([
    'phone' => $testPhone,
    'role_id' => 'academia',
    'full_name' => 'دکتر آزمایشی',
    'organization' => 'دانشگاه صنعتی شریف',
    'job_title' => 'استاد تمام',
    'focus_area' => 'حکمرانی منابع آب',
]);
assertTest("SharafUser::create() returns new user ID", $userId > 0);

$user = $userModel->findById($userId);
assertTest("SharafUser::findById() returns correct full_name", $user['full_name'] === 'دکتر آزمایشی');

$userModel->updateProfile($userId, ['headline' => 'پژوهشگر ارشد آب']);
$updatedUser = $userModel->findById($userId);
assertTest("SharafUser::updateProfile() updates headline", $updatedUser['headline'] === 'پژوهشگر ارشد آب');

$newScore = $userModel->addImpactPoints($userId, 20);
assertTest("SharafUser::addImpactPoints() increments score to 20", $newScore === 20);

// Test school child anonymity filtering
$schoolUser = [
    'role_id' => 'school',
    'full_name' => 'آراد بهرامی',
    'phone' => '09121111111',
    'organization' => 'مدرسه شهید بهشتی',
];
$ownerView = $userModel->formatForViewer($schoolUser, 'owner');
$peerView = $userModel->formatForViewer($schoolUser, 'peer');
assertTest("SharafUser::formatForViewer() preserves school name for owner", $ownerView['full_name'] === 'آراد بهرامی' && isset($ownerView['phone']));
assertTest("SharafUser::formatForViewer() anonymizes school name & hides phone for peer", str_starts_with($peerView['full_name'], 'آراد') && !isset($peerView['phone']));

// 3. Test SharafIssue
$issueModel = new SharafIssue($pdo);
$issues = $issueModel->getAll();
assertTest("SharafIssue::getAll() returns active issues", count($issues) >= 2);
$water = $issueModel->findById('water');
assertTest("SharafIssue::findById('water') exists", $water !== null && $water['priority_level'] === 'urgent');

// 4. Test SharafCollaboration
$collabModel = new SharafCollaboration($pdo);
$collabModel->setStatus($userId, 'water', 'accepted', null, true);
$status = $collabModel->getStatus($userId, 'water');
assertTest("SharafCollaboration::setStatus() records 'accepted' status", $status['join_status'] === 'accepted' && (int)$status['claimed_task'] === 1);

// 5. Test SharafRecord & Versions
$recordModel = new SharafRecord($pdo);
$recordId = $recordModel->createRecord(
    $userId,
    'water',
    'research',
    'طرح جامع بازیابی منابع زیرزمینی',
    ['methodology' => 'مدل‌سازی هیدرولوژیک', 'kpi' => 'کاهش ۳۰ درصدی فرونشست'],
    'group_only'
);
assertTest("SharafRecord::createRecord() generates record ID", str_starts_with($recordId, 'rec_water_'));

$record = $recordModel->findById($recordId);
assertTest("SharafRecord::findById() returns version 1 with submitted status", (int)$record['version'] === 1 && $record['status'] === 'submitted');

// Submit revision (Version 2)
$revVersion = $recordModel->submitRevision(
    $recordId,
    'طرح جامع بازیابی منابع زیرزمینی (نگارش دوم)',
    ['methodology' => 'مدل‌سازی هیدرولوژیک + داده‌های ماهواره‌ای', 'kpi' => 'کاهش ۴۰ درصدی فرونشست'],
    'اضافه شدن داده‌های سنجش از دور'
);
assertTest("SharafRecord::submitRevision() returns version 2", $revVersion === 2);

$versions = $recordModel->getVersions($recordId);
assertTest("SharafRecord::getVersions() returns exactly 2 version snapshots", count($versions) === 2);

// 6. Test SharafFeedback
$feedbackModel = new SharafFeedback($pdo);
$fbId = $feedbackModel->addFeedback(
    $recordId,
    null,
    'workgroup_lead',
    'revision_requested',
    'لطفاً جدول آمار بارش سال گذشته نیز ضمیمه شود.'
);
assertTest("SharafFeedback::addFeedback() returns feedback ID", $fbId > 0);
$feedbacks = $feedbackModel->getByRecord($recordId);
assertTest("SharafFeedback::getByRecord() returns feedback row", count($feedbacks) >= 1 && $feedbacks[0]['decision'] === 'revision_requested');

// 7. Test SharafParliamentPacket
$packetModel = new SharafParliamentPacket($pdo);
$packetId = $packetModel->createPacket(
    'water',
    'بسته سیاستی نجات سفره‌های آب زیرزمینی',
    'جمع‌بندی پیشنهادات دانشگاهیان و نوآوران در حوزه آب',
    [$recordId]
);
assertTest("SharafParliamentPacket::createPacket() returns packet ID", str_starts_with($packetId, 'pkt_water_'));

$packetModel->attachMpQuestion($packetId, 'برآورد مالی این طرح در بودجه سال آینده چقدر است؟');
$packet = $packetModel->findByIssue('water');
assertTest("SharafParliamentPacket::attachMpQuestion() updates status & question", $packet['status'] === 'question_received' && !empty($packet['mp_question_text']));

// 8. Test Portfolio Works & Posts
$workModel = new SharafPortfolioWork($pdo);
$workId = $workModel->create($userId, [
    'title' => 'مقاله مدل‌سازی جریان آب',
    'work_type' => 'مقاله علمی ISI',
    'summary' => 'چکیده مقاله در ژورنال هیدرولوژی',
    'result' => 'پذیرفته شده',
    'role_contribution' => 'نویسنده اول',
    'audience' => 'rep',
]);
assertTest("SharafPortfolioWork::create() returns work ID", $workId > 0);

$repWorks = $workModel->getByUser($userId, 'rep');
$peerWorks = $workModel->getByUser($userId, 'peer');
assertTest("SharafPortfolioWork::getByUser('rep') includes rep-audience work", count($repWorks) === 1);
assertTest("SharafPortfolioWork::getByUser('peer') hides rep-audience work", count($peerWorks) === 0);

$postModel = new SharafPost($pdo);
$postId = $postModel->create($userId, [
    'title' => 'لزوم اصلاح ماده ۴۵ قانون توزیع عادلانه آب',
    'body' => 'متن یادداشت کارشناسی...',
    'format' => 'یادداشت',
    'audience' => 'all',
]);
assertTest("SharafPost::create() returns post ID", $postId > 0);
$likes = $postModel->toggleLike($postId);
assertTest("SharafPost::toggleLike() increments likes count", $likes === 1);

// Final cleanup of test user (foreign keys cascade will clean child records)
$pdo->prepare('DELETE FROM sharaf_users WHERE id = :id')->execute(['id' => $userId]);
$pdo->prepare('DELETE FROM sharaf_parliament_packets WHERE id = :id')->execute(['id' => $packetId]);

echo "\n=== TEST SUMMARY: Passed: {$passed} | Failed: {$failed} ===\n";
if ($failed > 0) {
    exit(1);
}
