<?php

declare(strict_types=1);

namespace Parlink\Tests;

require_once __DIR__ . '/../core/Database.php';
require_once __DIR__ . '/../core/Response.php';
require_once __DIR__ . '/../models/SharafRole.php';
require_once __DIR__ . '/../models/SharafUser.php';
require_once __DIR__ . '/../models/SharafIssue.php';
require_once __DIR__ . '/../models/SharafInvitation.php';
require_once __DIR__ . '/../models/SharafCollaboration.php';
require_once __DIR__ . '/../models/SharafRecord.php';
require_once __DIR__ . '/../services/SharafInvitationService.php';
require_once __DIR__ . '/../services/SharafGamificationService.php';
require_once __DIR__ . '/../services/SharafHomeService.php';

use Parlink\Core\Database;
use Parlink\Models\SharafCollaboration;
use Parlink\Models\SharafRecord;
use Parlink\Models\SharafUser;
use Parlink\Services\SharafGamificationService;
use Parlink\Services\SharafHomeService;
use Throwable;

$config = require __DIR__ . '/../config/config.php';
if (is_file(__DIR__ . '/../config/config.local.php')) {
    $config = array_replace_recursive($config, require __DIR__ . '/../config/config.local.php');
}

$db = Database::connection($config);

echo "====================================================\n";
echo "   PARLINK SHARAF - HOME & EVENTS END-TO-END TESTS\n";
echo "====================================================\n\n";

$passed = 0;
$failed = 0;
function assertHome(string $label, bool $ok, string $detail = ''): void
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

$testPhone = '09129990071';
$testIssueId = 'test_step5_home';

$cleanup = static function () use ($db, $testPhone, $testIssueId): void {
    $db->prepare('DELETE FROM sharaf_invitations WHERE issue_id = ?')->execute([$testIssueId]);
    $db->prepare('DELETE FROM sharaf_record_versions WHERE record_id IN (SELECT id FROM sharaf_records WHERE issue_id = ?)')->execute([$testIssueId]);
    $db->prepare('DELETE FROM sharaf_records WHERE issue_id = ?')->execute([$testIssueId]);
    $db->prepare('DELETE FROM sharaf_collaborations WHERE issue_id = ?')->execute([$testIssueId]);
    $db->prepare('DELETE FROM sharaf_issues WHERE id = ?')->execute([$testIssueId]);

    $stmt = $db->prepare('SELECT id FROM sharaf_users WHERE phone = ?');
    $stmt->execute([$testPhone]);
    $uid = $stmt->fetchColumn();
    if ($uid) {
        $db->prepare('DELETE FROM sharaf_user_badges WHERE user_id = ?')->execute([$uid]);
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
    $uid = $userModel->create([
        'phone' => $testPhone,
        'role_id' => 'academia',
        'full_name' => 'دکتر تست صفحه خانه',
        'organization' => 'دانشگاه تست',
        'job_title' => 'استاد',
        'focus_area' => 'حکمرانی آب',
    ]);
    $user = $userModel->findById($uid);

    $db->prepare(
        'INSERT INTO sharaf_issues (id, title_fa, subtitle_fa, commission_name, description_fa, priority_level, icon, is_active)
         VALUES (:id, :title, :sub, :comm, :desc, "high", "target", 1)'
    )->execute([
        'id' => $testIssueId,
        'title' => 'مسئله تستی گام ۵ خانه شرف',
        'sub' => 'زیرعنوان تستی',
        'comm' => 'کمیسیون تست',
        'desc' => 'توضیحات مسئله تستی گام ۵.',
    ]);

    $db->prepare(
        'INSERT INTO sharaf_invitations (issue_id, target_role_id, title_fa, task_description_fa, required_skills, status)
         VALUES (:issue_id, "academia", "دعوت تستی صفحه خانه", "توضیح دعوت تستی", "تحلیل سیاستی", "open")'
    )->execute(['issue_id' => $testIssueId]);

    $homeService = new SharafHomeService($db);
    $gamificationService = new SharafGamificationService($db);
    $recordModel = new SharafRecord($db);
    $collabModel = new SharafCollaboration($db);

    // 1. Events schema & role-prioritized retrieval
    $events = $homeService->getEvents($user);
    assertHome(
        '1. getEvents ensures sharaf_events schema and prioritizes academia event first',
        count($events) >= 8 && (($events[0]['target_role_id'] ?? '') === 'academia'),
        'First event: ' . json_encode($events[0] ?? null, JSON_UNESCAPED_UNICODE)
    );

    // 2. Draft record does not complete quest_first_record; continue_work shows draft
    $draftId = $recordModel->createRecord(
        $uid,
        $testIssueId,
        'research',
        'پیش‌نویس تستی صفحه خانه',
        ['abstract' => 'متن پیش‌نویس تستی'],
        'group_only',
        'draft'
    );
    $statusWithDraft = $gamificationService->getStatus($user);
    $firstRecordQuest = null;
    foreach ($statusWithDraft['quests'] as $q) {
        if (($q['id'] ?? '') === 'quest_first_record') {
            $firstRecordQuest = $q;
            break;
        }
    }
    $ovDraft = $homeService->getHomeOverview($user);
    assertHome(
        '2. Draft does not satisfy quest_first_record and surfaces in continue_work with real profile_completion',
        $firstRecordQuest !== null
        && $firstRecordQuest['completed'] === false
        && ($ovDraft['continue_work']['primary_item']['item_type'] ?? '') === 'draft'
        && ($ovDraft['continue_work']['primary_item']['title'] ?? '') === 'پیش‌نویس تستی صفحه خانه'
        && ($ovDraft['continue_work']['counts']['drafts'] ?? 0) === 1
        && ($ovDraft['unread_invitations_count'] ?? 0) >= 1
        && (float) ($ovDraft['user']['profile_completion'] ?? 0) >= 0.8,
        json_encode($ovDraft['continue_work'] ?? null, JSON_UNESCAPED_UNICODE)
    );

    // 3. Revision takes highest priority; submitting completes quest_first_record
    $collabModel->setStatus($uid, $testIssueId, 'accepted', null, true);
    $recordModel->updateDraft($draftId, 'پیش‌نویس تستی ارسال‌شده', ['abstract' => 'متن نهایی تستی'], 'group_only', true);
    $recordModel->setStatus($draftId, 'revise_requested');

    $ovRevision = $homeService->getHomeOverview($user);
    $revQuest = null;
    foreach (($ovRevision['gamification']['quests'] ?? []) as $q) {
        if (($q['id'] ?? '') === 'quest_first_record') {
            $revQuest = $q;
            break;
        }
    }
    assertHome(
        '3. revise_requested outranks collaborations in continue_work and completes quest_first_record',
        $revQuest !== null
        && $revQuest['completed'] === true
        && ($ovRevision['continue_work']['primary_item']['item_type'] ?? '') === 'revision'
        && ($ovRevision['continue_work']['counts']['revisions'] ?? 0) === 1
        && ($ovRevision['continue_work']['counts']['active_collaborations'] ?? 0) === 1,
        json_encode($ovRevision['continue_work'] ?? null, JSON_UNESCAPED_UNICODE)
    );
} catch (Throwable $e) {
    $failed++;
    echo "  [ERROR] Uncaught exception: " . $e->getMessage() . "\n";
} finally {
    $cleanup();
}

echo "\nSummary => Passed: {$passed}, Failed: {$failed}\n";
exit($failed > 0 ? 1 : 0);
