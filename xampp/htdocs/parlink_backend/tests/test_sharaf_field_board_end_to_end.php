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
require_once __DIR__ . '/../services/SharafRecordService.php';
require_once __DIR__ . '/../services/SharafCivicMediaService.php';

use Parlink\Core\Database;
use Parlink\Models\SharafUser;
use Parlink\Services\SharafCivicMediaService;
use Parlink\Services\SharafRecordService;
use Throwable;

$config = require __DIR__ . '/../config/config.php';
if (is_file(__DIR__ . '/../config/config.local.php')) {
    $config = array_replace_recursive($config, require __DIR__ . '/../config/config.local.php');
}

$db = Database::connection($config);

echo "====================================================\n";
echo "   PARLINK SHARAF - FIELD BOARD END-TO-END TESTS\n";
echo "====================================================\n\n";

$passed = 0;
$failed = 0;
function assertFieldTest(string $label, bool $ok, string $detail = ''): void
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
$cleanup = static function () use ($db, $testPhone): void {
    $stmt = $db->prepare('SELECT id FROM sharaf_users WHERE phone = ?');
    $stmt->execute([$testPhone]);
    $ids = $stmt->fetchAll(\PDO::FETCH_COLUMN);
    if ($ids) {
        $ph = implode(',', array_fill(0, count($ids), '?'));
        $db->prepare("DELETE FROM sharaf_user_badges WHERE user_id IN ({$ph})")->execute($ids);
        $db->prepare("DELETE FROM sharaf_record_versions WHERE record_id IN (SELECT id FROM sharaf_records WHERE user_id IN ({$ph}))")->execute($ids);
        $db->prepare("DELETE FROM sharaf_records WHERE user_id IN ({$ph})")->execute($ids);
        $db->prepare("DELETE FROM sharaf_users WHERE id IN ({$ph})")->execute($ids);
    }
};

$cleanup();

set_error_handler(static function (int $severity, string $message, string $file, int $line): bool {
    throw new \ErrorException($message, 0, $severity, $file, $line);
});

try {
    $userModel = new SharafUser($db);
    $uid = $userModel->create([
        'phone' => $testPhone,
        'role_id' => 'ngo',
        'full_name' => 'نام محرمانه کاربر آزمایشی',
        'organization' => 'تشکل دیده‌بان البرز',
        'job_title' => 'نماینده سمن',
        'focus_area' => 'آب و محیط زیست',
    ]);
    $user = $userModel->findById($uid);

    $recordService = new SharafRecordService($db);
    $civicService = new SharafCivicMediaService($db);

    // 1. Form-shaped kind=field submission maps location/summary/suggestion cleanly
    $formSubmit = $recordService->create($user, [
        'issue_id' => 'water',
        'kind' => 'field',
        'title' => 'نشتی شبکه آبرسانی کرج',
        'fields' => [
            'location' => 'البرز',
            'summary' => 'نشتی شدید در خط انتقال غربی مشاهده شد.',
            'evidence' => 'ثبت عکس و گزارش اهالی',
            'suggestion' => 'تعویض فوری اتصالات فرسوده',
            'safe_anon_check' => true,
        ],
    ]);
    assertFieldTest('SharafFormScreen field submission succeeds via normalizeKindFields', ($formSubmit['status'] ?? '') === 'submitted');

    // 2. Draft field record must stay hidden from collective field board
    $recordService->create($user, [
        'issue_id' => 'water',
        'kind' => 'field',
        'title' => 'پیش‌نویس محرمانه میدانی',
        'status' => 'draft',
        'fields' => ['location' => 'فارس', 'summary' => 'متن پیش‌نویس'],
    ]);

    // 3. Flutter ApiClient submitFieldReport payload works seamlessly
    $directRes = $civicService->submitFieldReport($user, [
        'province' => 'سمنان',
        'location' => 'منطقه مرکزی سمنان',
        'description' => 'کاهش دبی چشمه در فصل پاییز',
        'is_anonymous' => true,
    ]);
    assertFieldTest('submitFieldReport accepts Flutter province/description/is_anonymous keys', ($directRes['success'] ?? false) === true);

    // 4. Collective board retrieval excludes drafts, includes submitted, and masks PII
    $board = $civicService->getFieldBoard();
    $titles = array_column($board['reports'], 'title');
    assertFieldTest('Field board excludes drafts and includes submitted form/direct reports',
        in_array('نشتی شبکه آبرسانی کرج', $titles, true)
        && in_array('منطقه مرکزی سمنان', $titles, true)
        && !in_array('پیش‌نویس محرمانه میدانی', $titles, true)
    );

    $filteredAlborz = $civicService->getFieldBoard(null, 'البرز');
    assertFieldTest('Province filter returns matching report and populates available_provinces',
        count($filteredAlborz['reports']) >= 1
        && ($filteredAlborz['reports'][0]['observations'] ?? '') === 'نشتی شدید در خط انتقال غربی مشاهده شد.'
        && ($filteredAlborz['reports'][0]['community_impact'] ?? '') === 'تعویض فوری اتصالات فرسوده'
        && ($filteredAlborz['reports'][0]['reporting_entity'] ?? '') === 'تشکل دیده‌بان البرز'
        && in_array('سمنان', $filteredAlborz['available_provinces'] ?? [], true)
    );

    // Confirm user's private full_name never leaks in board output
    $serialized = json_encode($filteredAlborz, JSON_UNESCAPED_UNICODE);
    assertFieldTest('PII personal full_name does not leak on field board', !str_contains((string) $serialized, 'نام محرمانه کاربر آزمایشی'));

    $cleanup();
} catch (Throwable $e) {
    $cleanup();
    echo "\nERROR: " . $e->getMessage() . "\n";
    exit(1);
}

echo "\nPassed: {$passed}, Failed: {$failed}\n";
exit($failed === 0 ? 0 : 1);
