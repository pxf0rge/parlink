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
require_once __DIR__ . '/../services/SharafIssueService.php';
require_once __DIR__ . '/../services/SharafInvitationService.php';
require_once __DIR__ . '/../services/SharafRecordService.php';

use PDO;
use Throwable;
use Parlink\Core\Database;
use Parlink\Models\SharafUser;
use Parlink\Models\SharafIssue;
use Parlink\Models\SharafInvitation;
use Parlink\Models\SharafRecord;
use Parlink\Models\SharafCollaboration;
use Parlink\Services\SharafIssueService;
use Parlink\Services\SharafInvitationService;
use Parlink\Services\SharafRecordService;
use Parlink\Utils\Jwt;

$config = require __DIR__ . '/../config/config.php';
if (file_exists(__DIR__ . '/../config/config.local.php')) {
    $local = require __DIR__ . '/../config/config.local.php';
    $config = array_replace_recursive($config, $local);
}

$db = Database::connection($config);

echo "====================================================\n";
echo "   PARLINK SHARAF - SECTION 3 INTEGRATION TEST\n";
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

// 1. Prepare Test Users
$userModel = new SharafUser($db);
$phoneAcademia = '09129990001';
$phoneNgo = '09129990002';

// Clean old test users
$db->prepare("DELETE FROM sharaf_record_versions WHERE record_id IN (SELECT id FROM sharaf_records WHERE user_id IN (SELECT id FROM sharaf_users WHERE phone IN (?, ?)))")->execute([$phoneAcademia, $phoneNgo]);
$db->prepare("DELETE FROM sharaf_records WHERE user_id IN (SELECT id FROM sharaf_users WHERE phone IN (?, ?))")->execute([$phoneAcademia, $phoneNgo]);
$db->prepare("DELETE FROM sharaf_collaborations WHERE user_id IN (SELECT id FROM sharaf_users WHERE phone IN (?, ?))")->execute([$phoneAcademia, $phoneNgo]);
$db->prepare("DELETE FROM sharaf_users WHERE phone IN (?, ?)")->execute([$phoneAcademia, $phoneNgo]);

$userAcademiaId = $userModel->create([
    'phone' => $phoneAcademia,
    'role_id' => 'academia',
    'full_name' => 'دکتر سارا فرهیخته',
    'organization' => 'دانشگاه تهران',
    'job_title' => 'استاد اقتصاد انرژی',
    'focus_area' => 'مدیریت منابع آب و انرژی',
]);
$userAcademia = $userModel->findById($userAcademiaId);

$userNgoId = $userModel->create([
    'phone' => $phoneNgo,
    'role_id' => 'ngo',
    'full_name' => 'محمد رضایی',
    'organization' => 'جمعیت حامیان محیط زیست',
    'job_title' => 'دبیر اجرایی',
    'focus_area' => 'دیده‌بانی حوضه‌های زاینده‌رود',
]);
$userNgo = $userModel->findById($userNgoId);

echo "1. Testing Strategic Issues Engine (Phase 04)...\n";
$issueService = new SharafIssueService($db);

$issues = $issueService->listIssues();
assertTest("List issues returns seeded issues", count($issues) >= 2, "Found: " . count($issues));

$urgentIssues = $issueService->listIssues('urgent');
assertTest("Filter issues by urgent priority", count($urgentIssues) >= 1 && $urgentIssues[0]['priority_level'] === 'urgent');

$searched = $issueService->listIssues(null, 'آب');
assertTest("Search issues by keyword 'آب'", count($searched) >= 1 && str_contains($searched[0]['title'], 'آب'));

$anonDetail = $issueService->getIssueDetail('water');
assertTest("Get issue detail without auth returns user_join_status 'none'", $anonDetail['user_join_status'] === 'none');

$applyResult = $issueService->applyForIssue($userAcademiaId, 'water');
assertTest("Apply for issue sets status to pending", $applyResult['success'] === true && $applyResult['join_status'] === 'pending');

$authDetail = $issueService->getIssueDetail('water', $userAcademia);
assertTest("Get issue detail with user returns user_join_status 'pending'", $authDetail['user_join_status'] === 'pending');

echo "\n2. Testing Invitations Engine (Phase 05)...\n";
$invitationService = new SharafInvitationService($db);

$myInvs = $invitationService->getMyInvitations($userAcademia);
assertTest("Get invitations for academia role returns relevant invitations", count($myInvs) >= 1, "Count: " . count($myInvs));

$invId = (int) $myInvs[0]['id'];
$initialScore = (int) $userAcademia['impact_score'];

$acceptRes = $invitationService->respond($userAcademiaId, $invId, 'accept');
assertTest("Accept invitation returns success", $acceptRes['success'] === true && $acceptRes['join_status'] === 'accepted');

$updatedUserAcademia = $userModel->findById($userAcademiaId);
assertTest("Accepting invitation awards +10 impact points", (int) $updatedUserAcademia['impact_score'] === ($initialScore + 10));

$collabModel = new SharafCollaboration($db);
$collab = $collabModel->getStatus($userAcademiaId, 'water');
assertTest("Collaboration table updated to accepted", $collab['join_status'] === 'accepted');

$declineRes = $invitationService->respond($userAcademiaId, $invId, 'decline');
assertTest("Decline invitation updates status to declined", $declineRes['join_status'] === 'declined');

echo "\n3. Testing Records, Proposals & Multi-Version History (Phase 06)...\n";
$recordService = new SharafRecordService($db);

// Role academia: invalid missing methodology/key_evidence
$invalidFailed = false;
try {
    $recordService->create($userAcademia, [
        'issue_id' => 'water',
        'kind' => 'research',
        'title' => 'طرح مدیریت حوضه زاینده‌رود',
        'fields' => [
            'methodology' => 'روش اسنادی و شبیه‌سازی سیستم داینامیک',
            // missing 'key_evidence'
        ]
    ]);
} catch (Throwable $e) {
    $invalidFailed = true;
}
assertTest("Role kind validation enforces required fields (research without key_evidence rejected)", $invalidFailed);

// NGO: invalid missing safe_anon_check
$ngoFailed = false;
try {
    $recordService->create($userNgo, [
        'issue_id' => 'water',
        'kind' => 'field',
        'title' => 'گزارش میدانی روستاهای شرق اصفهان',
        'fields' => [
            'location_province' => 'اصفهان',
            'observations' => 'افت شدید سطح ایستابی و ایجاد شکاف در سازه‌ها',
            'safe_anon_check' => false,
        ]
    ]);
} catch (Throwable $e) {
    $ngoFailed = true;
}
assertTest("NGO field validation rejects submission without safe_anon_check", $ngoFailed);

// NGO: valid submission
$ngoRecordRes = $recordService->create($userNgo, [
    'issue_id' => 'water',
    'kind' => 'field',
    'title' => 'گزارش میدانی روستاهای شرق اصفهان',
    'fields' => [
        'location_province' => 'اصفهان',
        'observations' => 'افت شدید سطح ایستابی و ایجاد شکاف در سازه‌ها',
        'safe_anon_check' => true,
    ]
]);
assertTest("NGO field report created successfully with safe_anon_check = true", $ngoRecordRes['success'] === true && $ngoRecordRes['version'] === 1);

// Academia: valid research submission
$recordRes = $recordService->create($userAcademia, [
    'issue_id' => 'water',
    'kind' => 'research',
    'title' => 'یادداشت سیاستی اصلاح الگوی کشت حوضه زاینده‌رود',
    'fields' => [
        'methodology' => 'روش تحلیل ذی‌نفعان و مدل‌سازی تعادل عمومی',
        'key_evidence' => 'کاهش ۳۵ درصدی رواناب و فرونشست سالانه ۱۲ سانتیمتر',
        'policy_recommendation' => 'اصلاح بند ۳ قانون توزیع عادلانه آب و اعطای حقابه محیط‌زیستی',
    ],
    'visibility' => 'group_only'
]);
assertTest("Create valid research record version 1", $recordRes['success'] === true && $recordRes['version'] === 1);
$recordId = (string) $recordRes['record_id'];

// Revision 1 (Version 1 -> 2)
$rev1 = $recordService->update($userAcademia, $recordId, [
    'title' => 'یادداشت سیاستی جامع اصلاح الگوی کشت و حقابه‌های کشاورزی',
    'fields' => [
        'methodology' => 'روش تحلیل ذی‌نفعان و مدل‌سازی تعادل عمومی به همراه شبیه‌سازی اقلیمی',
        'key_evidence' => 'کاهش ۳۵ درصدی رواناب و فرونشست سالانه ۱۲ سانتیمتر در دشت مهیار',
        'policy_recommendation' => 'اصلاح بند ۳ قانون توزیع عادلانه آب و اعطای حقابه محیط‌زیستی و مشوق‌های گلخانه‌ای',
    ],
    'change_summary' => 'اضافه شدن شبیه‌سازی اقلیمی دشت مهیار و مشوق‌های گلخانه‌ای',
]);
assertTest("Submit revision increments to version 2", $rev1['version'] === 2 && $rev1['status'] === 'submitted');

// Revision 2 (Version 2 -> 3)
$rev2 = $recordService->update($userAcademia, $recordId, [
    'title' => 'یادداشت سیاستی جامع اصلاح الگوی کشت و حقابه‌های کشاورزی (نگارش نهایی)',
    'fields' => [
        'methodology' => 'روش تحلیل ذی‌نفعان و مدل‌سازی تعادل عمومی به همراه شبیه‌سازی اقلیمی دشت مهیار',
        'key_evidence' => 'کاهش ۳۵ درصدی رواناب و فرونشست سالانه ۱۲ سانتیمتر در دشت مهیار و آسیب به ابنیه تاریخی',
        'policy_recommendation' => 'اصلاح بند ۳ قانون توزیع عادلانه آب، تصویب تعرفه پلکانی آب صنعتی و جایگزینی پساب',
    ],
    'change_summary' => 'اعمال پیشنهادات کارشناسان کمیسیون و اضافه کردن بند تعرفه پلکانی آب صنعتی',
]);
assertTest("Submit second revision increments to version 3", $rev2['version'] === 3);

// Verify multi-version snapshots
$recordDetail = $recordService->getDetail($recordId, $userAcademia);
$versionCount = count($recordDetail['versions']);
assertTest("Record detail returns 3 version snapshots in sharaf_record_versions", $versionCount === 3, "Actual: {$versionCount}");
assertTest("Latest snapshot version is 3", (int) $recordDetail['record']['version'] === 3);

// Verify myRecords
$myRecords = $recordService->getMyRecords($userAcademiaId, 'water');
assertTest("Get my records returns user's submissions with issue filter", count($myRecords) >= 1);

// Verify byIssue
$byIssue = $recordService->getRecordsByIssue('water');
assertTest("Get records by issue returns all submitted proposals for issue", count($byIssue) >= 2);

echo "\n----------------------------------------------------\n";
echo "Tests Passed: {$passed} | Tests Failed: {$failed}\n";
echo "----------------------------------------------------\n";

if ($failed > 0) {
    exit(1);
}
