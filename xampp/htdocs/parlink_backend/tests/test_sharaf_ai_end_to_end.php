<?php

declare(strict_types=1);

namespace Parlink\Tests;

require_once __DIR__ . '/../core/Database.php';
require_once __DIR__ . '/../core/Response.php';
require_once __DIR__ . '/../models/SharafRole.php';
require_once __DIR__ . '/../models/SharafUser.php';
require_once __DIR__ . '/../models/SharafIssue.php';
require_once __DIR__ . '/../services/SharafAiService.php';

use InvalidArgumentException;
use Parlink\Core\Database;
use Parlink\Models\SharafUser;
use Parlink\Services\SharafAiService;
use RuntimeException;
use Throwable;

$config = require __DIR__ . '/../config/config.php';
if (is_file(__DIR__ . '/../config/config.local.php')) {
    $config = array_replace_recursive($config, require __DIR__ . '/../config/config.local.php');
}

$db = Database::connection($config);

echo "====================================================\n";
echo "   PARLINK SHARAF - AI STUDIO END-TO-END TESTS\n";
echo "====================================================\n\n";

$passed = 0;
$failed = 0;
function assertAiTest(string $label, bool $ok, string $detail = ''): void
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

$testPhone1 = '09129990044';
$testPhone2 = '09129990045';

$cleanup = static function () use ($db, $testPhone1, $testPhone2): void {
    $stmt = $db->prepare('SELECT id FROM sharaf_users WHERE phone IN (?, ?)');
    $stmt->execute([$testPhone1, $testPhone2]);
    $ids = $stmt->fetchAll(\PDO::FETCH_COLUMN);
    if ($ids) {
        $ph = implode(',', array_fill(0, count($ids), '?'));
        $db->prepare("DELETE FROM sharaf_ai_drafts WHERE user_id IN ({$ph})")->execute($ids);
        $db->prepare("DELETE FROM sharaf_users WHERE id IN ({$ph})")->execute($ids);
    }
};

$cleanup();

set_error_handler(static function (int $severity, string $message, string $file, int $line): bool {
    throw new \ErrorException($message, 0, $severity, $file, $line);
});

try {
    $userModel = new SharafUser($db);
    $u1Id = $userModel->create([
        'phone' => $testPhone1,
        'role_id' => 'expert',
        'full_name' => 'کاربر تست دستیار اول',
        'organization' => 'مرکز آزمایشی',
        'job_title' => 'کارشناس ارشد',
        'focus_area' => 'مدیریت آب',
    ]);
    $u2Id = $userModel->create([
        'phone' => $testPhone2,
        'role_id' => 'academia',
        'full_name' => 'کاربر تست دستیار دوم',
        'organization' => 'دانشگاه',
        'job_title' => 'پژوهشگر',
        'focus_area' => 'انرژی',
    ]);

    $aiService = new SharafAiService($db, $config);

    // 1. Validation check
    $validationFailedAsExpected = false;
    try {
        $aiService->generate($u1Id, ['issue_id' => 'water', 'mode' => 0, 'topic' => '', 'text' => '']);
    } catch (InvalidArgumentException) {
        $validationFailedAsExpected = true;
    }
    assertAiTest('Empty topic/text throws InvalidArgumentException', $validationFailedAsExpected);

    // 2. Role-aware draft generation
    $res = $aiService->generate($u1Id, [
        'issue_id' => 'water',
        'mode' => 1,
        'role_id' => 'specialist',
        'topic' => 'پایش کنتورهای هوشمند صنعتی',
        'text' => 'مشاهده میدانی نشان می‌دهد ۳۰ درصد کنتورهای نصب‌شده داده برخط ارسال نمی‌کنند.',
    ]);
    assertAiTest('generate() succeeds and returns draft_id', ($res['success'] ?? false) === true && (int) ($res['draft_id'] ?? 0) > 0);
    $result = $res['result'] ?? [];
    echo "  [INFO] Engine used: " . (string) ($result['engine'] ?? 'unknown') . "\n";
    assertAiTest('Result contains structured_title, summary, key_points, evidence_gap, policy_implications',
        !empty($result['structured_title'])
        && !empty($result['summary'])
        && is_array($result['key_points'] ?? null)
        && count($result['key_points']) >= 2
        && !empty($result['evidence_gap'])
        && !empty($result['policy_implications'])
    );
    assertAiTest('Recommended kind resolves for specialist role', in_array($result['recommended_kind'] ?? '', ['lesson', 'field', 'research'], true));

    // 3. Saved drafts fetch
    $drafts = $aiService->getSavedDrafts($u1Id);
    assertAiTest('getSavedDrafts() returns persisted draft with issue_title', count($drafts) === 1 && !empty($drafts[0]['issue_title']));
    $draftId = (int) $drafts[0]['id'];

    // 4. Ownership check on deleteSavedDraft()
    $blockedOtherDelete = false;
    try {
        $aiService->deleteSavedDraft($u2Id, $draftId);
    } catch (RuntimeException) {
        $blockedOtherDelete = true;
    }
    assertAiTest('Another user cannot delete owner AI draft', $blockedOtherDelete);

    // 5. Owner delete
    $aiService->deleteSavedDraft($u1Id, $draftId);
    $draftsAfterDelete = $aiService->getSavedDrafts($u1Id);
    assertAiTest('Owner deleteSavedDraft() removes draft from DB', count($draftsAfterDelete) === 0);

    $cleanup();
} catch (Throwable $e) {
    $cleanup();
    echo "\nERROR: " . $e->getMessage() . "\n";
    exit(1);
}

echo "\nPassed: {$passed}, Failed: {$failed}\n";
exit($failed === 0 ? 0 : 1);
