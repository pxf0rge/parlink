<?php

declare(strict_types=1);

namespace Parlink\Tests;

require_once __DIR__ . '/../core/Database.php';
require_once __DIR__ . '/../core/Response.php';
require_once __DIR__ . '/../models/SharafUser.php';
require_once __DIR__ . '/../models/SharafIssue.php';
require_once __DIR__ . '/../models/SharafInvitation.php';
require_once __DIR__ . '/../models/SharafCollaboration.php';
require_once __DIR__ . '/../models/SharafRecord.php';
require_once __DIR__ . '/../models/SharafFeedback.php';
require_once __DIR__ . '/../services/SharafIssueService.php';
require_once __DIR__ . '/../services/SharafInvitationService.php';
require_once __DIR__ . '/../services/SharafRecordService.php';
require_once __DIR__ . '/../services/SharafReviewService.php';
require_once __DIR__ . '/../services/AdminSharafIssuesService.php';

use Parlink\Core\Database;
use Parlink\Models\SharafUser;
use Parlink\Services\AdminSharafIssuesService;
use Parlink\Services\SharafIssueService;
use Parlink\Services\SharafRecordService;
use Throwable;

$config = require __DIR__ . '/../config/config.php';
if (is_file(__DIR__ . '/../config/config.local.php')) {
    $config = array_replace_recursive($config, require __DIR__ . '/../config/config.local.php');
}

$db = Database::connection($config);

echo "====================================================\n";
echo "   PARLINK SHARAF - ISSUES & PROPOSALS E2E TESTS\n";
echo "====================================================\n\n";

$passed = 0;
$failed = 0;
function assertIssueTest(string $label, bool $ok, string $detail = ''): void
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

$testPhone = '09129990088';
$createdIssueIds = [];

$cleanup = static function () use ($db, $testPhone, &$createdIssueIds): void {
    foreach ($createdIssueIds as $iid) {
        $db->prepare('DELETE FROM sharaf_workgroups WHERE issue_id = ?')->execute([$iid]);
        $db->prepare('DELETE FROM sharaf_invitations WHERE issue_id = ?')->execute([$iid]);
        $db->prepare('DELETE FROM sharaf_collaborations WHERE issue_id = ?')->execute([$iid]);
        $db->prepare('DELETE FROM sharaf_issues WHERE id = ?')->execute([$iid]);
    }
    $db->prepare('DELETE FROM sharaf_user_badges WHERE user_id IN (SELECT id FROM sharaf_users WHERE phone = ?)')->execute([$testPhone]);
    $db->prepare('DELETE FROM sharaf_feedbacks WHERE record_id IN (SELECT id FROM sharaf_records WHERE user_id IN (SELECT id FROM sharaf_users WHERE phone = ?))')->execute([$testPhone]);
    $db->prepare('DELETE FROM sharaf_record_versions WHERE record_id IN (SELECT id FROM sharaf_records WHERE user_id IN (SELECT id FROM sharaf_users WHERE phone = ?))')->execute([$testPhone]);
    $db->prepare('DELETE FROM sharaf_records WHERE user_id IN (SELECT id FROM sharaf_users WHERE phone = ?)')->execute([$testPhone]);
    $db->prepare('DELETE FROM sharaf_collaborations WHERE user_id IN (SELECT id FROM sharaf_users WHERE phone = ?)')->execute([$testPhone]);
    $db->prepare('DELETE FROM sharaf_users WHERE phone = ?')->execute([$testPhone]);
};

$cleanup();

try {
    $userModel = new SharafUser($db);
    $issueService = new SharafIssueService($db);
    $recordService = new SharafRecordService($db);
    $adminIssues = new AdminSharafIssuesService($db);

    $uid = $userModel->create([
        'phone' => $testPhone,
        'role_id' => 'university_prof',
        'full_name' => 'دکتر آزمون مسائل',
        'organization' => 'دانشگاه آزمون',
        'job_title' => 'عضو هیئت علمی',
        'focus_area' => 'شهرسازی',
    ]);
    $user = $userModel->findById($uid);

    // 1. Seeded enriched issues check
    $list = $issueService->listIssues(null, null, null, $user);
    $ids = array_column($list, 'id');
    assertIssueTest(
        'Enriched issues list contains water, access, innovation, energy',
        in_array('water', $ids, true)
            && in_array('access', $ids, true)
            && in_array('innovation', $ids, true)
            && in_array('energy', $ids, true),
        'IDs: ' . implode(',', $ids)
    );

    $accessArr = array_values(array_filter($list, static fn ($i) => $i['id'] === 'access'));
    $access = $accessArr[0] ?? null;
    assertIssueTest(
        'Access issue returns role_reason_fa, summary_fa, and skills array',
        $access !== null
            && $access['role_reason_fa'] === 'پژوهش و شواهد لازم برای تصمیم'
            && !empty($access['summary_fa'])
            && in_array('شهرسازی', $access['skills'] ?? [], true)
    );

    // 2. Detail includes normalized role invitations and workgroups
    $detail = $issueService->getIssueDetail('access', $user);
    assertIssueTest(
        'Issue detail returns active workgroups and normalized academia invitation for university_prof',
        count($detail['workgroups']) >= 1 && count($detail['invitations']) >= 1,
        'wg=' . count($detail['workgroups']) . ', inv=' . count($detail['invitations'])
    );

    // 3. Apply and Admin accept collaborator flow
    $applyRes = $issueService->applyForIssue($uid, 'access');
    assertIssueTest('User apply sets pending status', ($applyRes['join_status'] ?? '') === 'pending');

    $adminDetail = $adminIssues->getIssueDetail('access');
    $collabRows = array_values(array_filter(
        $adminDetail['collaborators'] ?? [],
        static fn ($c) => (int) $c['user_id'] === $uid
    ));
    assertIssueTest('Admin sees pending collaborator on issue', count($collabRows) === 1 && $collabRows[0]['join_status'] === 'pending');

    $decideRes = $adminIssues->decideCollaborator((int) $collabRows[0]['id'], ['decision' => 'accepted']);
    assertIssueTest('Admin accepts collaborator', ($decideRes['join_status'] ?? '') === 'accepted');

    $afterList = $issueService->listIssues(null, null, null, $user);
    $accessAfter = array_values(array_filter($afterList, static fn ($i) => $i['id'] === 'access'))[0] ?? [];
    assertIssueTest('Issues list reflects accepted user_join_status', ($accessAfter['user_join_status'] ?? '') === 'accepted');

    // 4. Propose a new issue (kind = 'issue') + Admin publish to sharaf_issues
    $proposalRes = $recordService->create($user, [
        'issue_id' => 'proposed',
        'kind' => 'issue',
        'title' => 'بهبود ایمنی پیاده‌روهای مدارس (تست)',
        'fields' => [
            'category' => 'اجتماعی و شهری',
            'summary' => 'پیشنهاد تستی برای بررسی موانع تردد ایمن دانش‌آموزان.',
            'evidence' => 'گزارش میدانی نمونه.',
            'output' => 'چارچوب اقدام محلی.',
        ],
        'visibility' => 'group_only',
        'status' => 'submitted',
    ]);
    $proposalId = (string) ($proposalRes['record_id'] ?? '');
    assertIssueTest('User can propose a new issue without hardcoded issue_id failure', $proposalId !== '');

    $myProps = $issueService->getMyIssueProposals($uid);
    assertIssueTest('User myProposals returns submitted issue proposal', count($myProps) === 1 && $myProps[0]['id'] === $proposalId);

    $adminProps = $adminIssues->listIssueProposals(['status' => 'submitted']);
    $foundProp = array_values(array_filter($adminProps['items'] ?? [], static fn ($p) => $p['id'] === $proposalId));
    assertIssueTest('Admin sees user issue proposal in queue', count($foundProp) === 1);

    $pubSlug = 'test_prop_' . substr(bin2hex(random_bytes(3)), 0, 6);
    $createdIssueIds[] = $pubSlug;
    $pubRes = $adminIssues->reviewIssueProposal(['role_id' => 'admin'], $proposalId, [
        'decision' => 'publish',
        'issue_slug' => $pubSlug,
        'commission_name' => 'اجتماعی و شهری',
        'skills' => ['پژوهش', 'ایمنی'],
    ]);
    assertIssueTest(
        'Admin publishes user proposal into sharaf_issues',
        !empty($pubRes['published_issue']['id']) && $pubRes['published_issue']['id'] === $pubSlug
    );

    // 5. Admin issue CRUD + workgroup CRUD
    $customId = 'test_crud_' . substr(bin2hex(random_bytes(3)), 0, 6);
    $createdIssueIds[] = $customId;
    $createdIssue = $adminIssues->createIssue([
        'id' => $customId,
        'title_fa' => 'مسئله تستی مدیریت ادمین',
        'commission_name' => 'فناوری و کسب‌وکار',
        'summary_fa' => 'خلاصه تستی',
        'skills' => 'هوش مصنوعی، حکمرانی داده',
    ]);
    assertIssueTest('Admin creates issue with CSV Persian skills', count($createdIssue['skills'] ?? []) === 2);

    $wg = $adminIssues->createWorkgroup($customId, [
        'name_fa' => 'کارگروه داده تستی',
        'lead_name' => 'دکتر تستی',
    ]);
    assertIssueTest('Admin creates workgroup on issue', (int) ($wg['id'] ?? 0) > 0);

    $adminIssues->deleteWorkgroup((int) $wg['id']);
    $toggled = $adminIssues->toggleIssue($customId, ['is_active' => 0]);
    assertIssueTest('Admin toggles issue inactive', ($toggled['is_active'] ?? true) === false);

    $adminIssues->deleteIssue($customId, true);
    assertIssueTest('Admin deletes issue cleanly', true);
} catch (Throwable $e) {
    assertIssueTest('Unexpected exception', false, $e->getMessage());
} finally {
    $cleanup();
}

echo "\nSummary: Passed={$passed}, Failed={$failed}\n";
exit($failed > 0 ? 1 : 0);
