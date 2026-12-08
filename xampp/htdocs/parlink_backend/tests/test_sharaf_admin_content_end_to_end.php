<?php

declare(strict_types=1);

namespace Parlink\Tests;

require_once __DIR__ . '/../core/Database.php';
require_once __DIR__ . '/../core/Response.php';
require_once __DIR__ . '/../models/SharafRole.php';
require_once __DIR__ . '/../models/SharafUser.php';
require_once __DIR__ . '/../models/SharafIssue.php';
require_once __DIR__ . '/../models/SharafRecord.php';
require_once __DIR__ . '/../models/SharafCollaboration.php';
require_once __DIR__ . '/../models/SharafInvitation.php';
require_once __DIR__ . '/../services/SharafInvitationService.php';
require_once __DIR__ . '/../services/SharafGamificationService.php';
require_once __DIR__ . '/../services/SharafHomeService.php';
require_once __DIR__ . '/../services/SharafCivicMediaService.php';
require_once __DIR__ . '/../services/AdminSharafContentService.php';

use Parlink\Core\Database;
use Parlink\Models\SharafUser;
use Parlink\Services\AdminSharafContentService;
use Parlink\Services\SharafCivicMediaService;
use Parlink\Services\SharafHomeService;
use RuntimeException;
use Throwable;

$config = require __DIR__ . '/../config/config.php';
if (is_file(__DIR__ . '/../config/config.local.php')) {
    $config = array_replace_recursive($config, require __DIR__ . '/../config/config.local.php');
}

$db = Database::connection($config);

echo "==========================================================\n";
echo "   PARLINK SHARAF - ADMIN CONTENT & WORKSPACE E2E TESTS\n";
echo "==========================================================\n\n";

$passed = 0;
$failed = 0;
function assertAdminContent(string $label, bool $ok, string $detail = ''): void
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

$testPhone = '09129990085';
$testIssueId = 'test_admin_content_e2e';
$createdEventId = 0;
$createdSecMsgId = 0;

$cleanup = static function () use ($db, $testPhone, $testIssueId, &$createdEventId): void {
    if ($createdEventId > 0) {
        $db->prepare('DELETE FROM sharaf_events WHERE id = ?')->execute([$createdEventId]);
    }
    $db->prepare('DELETE FROM sharaf_events WHERE issue_id = ?')->execute([$testIssueId]);
    $db->prepare('DELETE FROM sharaf_presskit_briefs WHERE issue_id = ?')->execute([$testIssueId]);
    $db->prepare('DELETE FROM sharaf_workspace_messages WHERE issue_id = ?')->execute([$testIssueId]);
    $db->prepare('DELETE FROM sharaf_issues WHERE id = ?')->execute([$testIssueId]);

    $stmt = $db->prepare('SELECT id FROM sharaf_users WHERE phone = ?');
    $stmt->execute([$testPhone]);
    $uid = $stmt->fetchColumn();
    if ($uid) {
        $db->prepare('DELETE FROM sharaf_user_badges WHERE user_id = ?')->execute([$uid]);
        $db->prepare('DELETE FROM sharaf_collaborations WHERE user_id = ?')->execute([$uid]);
        $db->prepare('DELETE FROM sharaf_users WHERE id = ?')->execute([$uid]);
    }
};

set_error_handler(static function (int $severity, string $message, string $file, int $line): bool {
    throw new \ErrorException($message, 0, $severity, $file, $line);
});

try {
    $adminContent = new AdminSharafContentService($db);
    $adminContent->ensureSchemas();
    $cleanup();

    $homeService = new SharafHomeService($db);
    $civicService = new SharafCivicMediaService($db);
    $userModel = new SharafUser($db);

    $schoolUserId = $userModel->create([
        'phone' => $testPhone,
        'role_id' => 'school',
        'full_name' => 'دانش‌آموز مخفی تست میز کار',
        'organization' => 'مدرسه نمونه تست',
        'job_title' => 'دانش‌آموز',
        'focus_area' => 'آموزش',
    ]);

    $db->prepare(
        'INSERT INTO sharaf_issues (id, title_fa, subtitle_fa, commission_name, description_fa, priority_level, icon, is_active)
         VALUES (:id, :title, :sub, :comm, :desc, "high", "calendar", 1)'
    )->execute([
        'id' => $testIssueId,
        'title' => 'مسئله تستی محتوا و میز کار',
        'sub' => 'زیرعنوان تستی',
        'comm' => 'کمیسیون تستی برنامه و بودجه',
        'desc' => 'توضیح تستی برای تست AdminSharafContentService.',
    ]);

    // 1. Events CRUD & toggle reflected in SharafHomeService::getEvents
    $ev = $adminContent->createEvent([
        'issue_id' => $testIssueId,
        'target_role_id' => 'academia',
        'badge_label_fa' => 'نشست تستی کمیسیون',
        'title_fa' => 'بررسی بسته محتوایی تستی ادمین',
        'summary_fa' => 'توضیح نشست تستی.',
        'schedule_label_fa' => 'شنبه‌ها · ساعت ۱۸:۰۰',
        'location_fa' => 'تالار آزمایشی',
        'sort_order' => 5,
        'is_active' => true,
    ]);
    $createdEventId = (int) ($ev['id'] ?? 0);

    $publicVisible = $homeService->getEvents(null, $testIssueId, null);
    $adminContent->toggleEvent($createdEventId, ['is_active' => 0]);
    $publicHidden = $homeService->getEvents(null, $testIssueId, null);
    $adminContent->deleteEvent($createdEventId);
    $createdEventId = 0;

    $evNotFound = false;
    try {
        $adminContent->getEvent(99999999);
    } catch (RuntimeException $e) {
        $evNotFound = $e->getMessage() === 'EVENT_NOT_FOUND';
    }

    assertAdminContent(
        '1. Events CRUD & toggle dynamically update SharafHomeService::getEvents',
        count($publicVisible) === 1
        && ($publicVisible[0]['title_fa'] ?? '') === 'بررسی بسته محتوایی تستی ادمین'
        && count($publicHidden) === 0
        && $evNotFound,
        json_encode(['visible' => count($publicVisible), 'hidden' => count($publicHidden)])
    );

    // 2. Presskit briefs editor -> live update in SharafCivicMediaService::getPresskit + reset fallback
    $savedBrief = $adminContent->savePresskitBrief($testIssueId, [
        'background_summary' => 'خلاصه سفارشی ویرایش‌شده از پنل ادمین.',
        'verified_statistics' => [
            ['label' => 'شاخص تستی ۱', 'value' => '۴۲ درصد'],
        ],
        'parliament_hearing' => [
            'session_date' => '۱۴۰۴/۰۲/۱۰',
            'topic' => 'استماع تستی اول',
            'invited' => 'مرکز پژوهش‌ها',
        ],
        'controversy_points' => ['چالش اول تستی', 'چالش دوم تستی'],
    ]);
    $publicKitCustom = $civicService->getPresskit($testIssueId);
    $pkList = $adminContent->listPresskits($testIssueId);

    $adminContent->deletePresskitBrief($testIssueId);
    $publicKitFallback = $civicService->getPresskit($testIssueId);

    assertAdminContent(
        '2. Presskit brief edit reflects immediately in SharafCivicMediaService::getPresskit and resets cleanly to fallback',
        ($savedBrief['brief']['has_saved_brief'] ?? false) === true
        && ($publicKitCustom['background_summary'] ?? '') === 'خلاصه سفارشی ویرایش‌شده از پنل ادمین.'
        && ($publicKitCustom['verified_statistics'][0]['value'] ?? '') === '۴۲ درصد'
        && ($publicKitCustom['parliament_hearing']['topic'] ?? '') === 'استماع تستی اول'
        && count($publicKitCustom['key_controversy_points'] ?? []) === 2
        && ($pkList['items'][0]['has_saved_brief'] ?? false) === true
        && str_contains((string) ($publicKitFallback['background_summary'] ?? ''), 'مسئله تستی محتوا و میز کار')
        && ($publicKitFallback['parliament_hearing'] ?? null) === null,
        json_encode(['custom' => $publicKitCustom['background_summary'] ?? null, 'fallbackStats' => count($publicKitFallback['verified_statistics'] ?? [])], JSON_UNESCAPED_UNICODE)
    );

    // 3. Workspace messages moderation + official secretariat post + school masking detection
    $secMsg = $adminContent->postWorkspaceMessage([
        'issue_id' => $testIssueId,
        'message_text' => 'اطلاعیه تستی دبیرخانه برای آغاز جمع‌بندی.',
    ]);
    $createdSecMsgId = (int) ($secMsg['id'] ?? 0);

    // Insert a sample masked school message directly to simulate workspace participant post
    $db->prepare(
        'INSERT INTO sharaf_workspace_messages (issue_id, user_id, author_name, author_role, message_text)
         VALUES (:issue, :uid, "دانش‌آموز پژوهشگر", "دانش‌آموز", "پیام تست دانش‌آموز در میز کار")'
    )->execute(['issue' => $testIssueId, 'uid' => $schoolUserId]);
    $schoolMsgId = (int) $db->lastInsertId();

    $msgsRes = $adminContent->listWorkspaceMessages(['issue_id' => $testIssueId]);
    $items = $msgsRes['items'] ?? [];
    $byId = [];
    foreach ($items as $it) {
        $byId[(int) $it['id']] = $it;
    }

    $adminContent->deleteWorkspaceMessage($createdSecMsgId);
    $afterDelete = $adminContent->listWorkspaceMessages(['issue_id' => $testIssueId]);

    assertAdminContent(
        '3. Workspace moderation lists messages with school/official badges, posts announcements, and deletes safely',
        count($items) === 2
        && ($byId[$createdSecMsgId]['is_official'] ?? false) === true
        && ($byId[$schoolMsgId]['is_school_masked'] ?? false) === true
        && count($afterDelete['items'] ?? []) === 1,
        json_encode(['beforeCount' => count($items), 'afterCount' => count($afterDelete['items'] ?? [])])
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
