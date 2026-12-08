<?php

declare(strict_types=1);

namespace Parlink\Tests;

require_once __DIR__ . '/../core/Database.php';
require_once __DIR__ . '/../core/Response.php';
require_once __DIR__ . '/../models/SharafRole.php';
require_once __DIR__ . '/../models/SharafUser.php';
require_once __DIR__ . '/../models/SharafIssue.php';
require_once __DIR__ . '/../models/SharafCollaboration.php';
require_once __DIR__ . '/../models/SharafRecord.php';
require_once __DIR__ . '/../models/SharafFeedback.php';
require_once __DIR__ . '/../services/SharafRecordService.php';

use Parlink\Core\Database;
use Parlink\Models\SharafCollaboration;
use Parlink\Models\SharafUser;
use Parlink\Services\SharafRecordService;
use Throwable;

$config = require __DIR__ . '/../config/config.php';
if (is_file(__DIR__ . '/../config/config.local.php')) {
    $config = array_replace_recursive($config, require __DIR__ . '/../config/config.local.php');
}

$db = Database::connection($config);

echo "====================================================\n";
echo "   PARLINK SHARAF - WORKSPACE END-TO-END TESTS\n";
echo "====================================================\n\n";

$passed = 0;
$failed = 0;
function assertWsTest(string $label, bool $ok, string $detail = ''): void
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

$testPhones = ['09129990051', '09129990052'];
$cleanup = static function () use ($db, $testPhones): void {
    $ph = implode(',', array_fill(0, count($testPhones), '?'));
    $stmt = $db->prepare("SELECT id FROM sharaf_users WHERE phone IN ({$ph})");
    $stmt->execute($testPhones);
    $ids = $stmt->fetchAll(\PDO::FETCH_COLUMN);
    if ($ids) {
        $iph = implode(',', array_fill(0, count($ids), '?'));
        $db->prepare("DELETE FROM sharaf_workspace_messages WHERE user_id IN ({$iph})")->execute($ids);
        $db->prepare("DELETE FROM sharaf_user_badges WHERE user_id IN ({$iph})")->execute($ids);
        $db->prepare("DELETE FROM sharaf_record_versions WHERE record_id IN (SELECT id FROM sharaf_records WHERE user_id IN ({$iph}))")->execute($ids);
        $db->prepare("DELETE FROM sharaf_records WHERE user_id IN ({$iph})")->execute($ids);
        $db->prepare("DELETE FROM sharaf_collaborations WHERE user_id IN ({$iph})")->execute($ids);
        $db->prepare("DELETE FROM sharaf_users WHERE id IN ({$iph})")->execute($ids);
    }
};

$cleanup();

set_error_handler(static function (int $severity, string $message, string $file, int $line): bool {
    throw new \ErrorException($message, 0, $severity, $file, $line);
});

try {
    $userModel = new SharafUser($db);
    $expertId = $userModel->create([
        'phone' => $testPhones[0],
        'role_id' => 'academia',
        'full_name' => 'دکتر تست کارگروه',
        'organization' => 'پژوهشکده آب',
        'job_title' => 'پژوهشگر',
        'focus_area' => 'آب',
    ]);
    $schoolId = $userModel->create([
        'phone' => $testPhones[1],
        'role_id' => 'school',
        'full_name' => 'نام محرمانه دانش‌آموز',
        'organization' => 'دبیرستان نمونه محرمانه',
        'job_title' => 'دانش‌آموز',
        'focus_area' => 'آب',
    ]);

    $collabModel = new SharafCollaboration($db);
    $collabModel->setStatus($expertId, 'water', 'accepted', null, true);
    $collabModel->setStatus($schoolId, 'water', 'pending', null, false);

    $recordService = new SharafRecordService($db);
    $expertUser = $userModel->findById($expertId);
    $recordService->create($expertUser, [
        'issue_id' => 'water',
        'kind' => 'output',
        'title' => 'جمع‌بندی کارگروه تست',
        'fields' => ['summary' => 'متن خروجی تستی کارگروه'],
    ]);
    $recordService->create($expertUser, [
        'issue_id' => 'water',
        'kind' => 'output',
        'title' => 'پیش‌نویس پنهان کارگروه',
        'status' => 'draft',
        'fields' => ['summary' => 'نباید در لیست عمومی بیاید'],
    ]);

    // Verify members query & school shield
    $memberStmt = $db->prepare(
        'SELECT u.id, u.full_name, u.role_id, u.organization, c.join_status
         FROM sharaf_collaborations c
         JOIN sharaf_users u ON u.id = c.user_id
         WHERE c.issue_id = "water" AND c.user_id IN (?, ?)
         ORDER BY FIELD(c.join_status, "accepted", "pending")'
    );
    $memberStmt->execute([$expertId, $schoolId]);
    $rows = $memberStmt->fetchAll(\PDO::FETCH_ASSOC);
    assertWsTest('Workspace members list fetches accepted and pending collaborators', count($rows) === 2 && $rows[0]['join_status'] === 'accepted');

    // Verify recent non-draft output query matches SharafWorkspaceController::overview SQL
    $outStmt = $db->prepare(
        'SELECT id, title, status FROM sharaf_records
         WHERE issue_id = "water" AND user_id = ? AND status IN ("submitted", "reviewing", "approved", "packet_ready")'
    );
    $outStmt->execute([$expertId]);
    $outs = $outStmt->fetchAll(\PDO::FETCH_ASSOC);
    $titles = array_column($outs, 'title');
    assertWsTest('Workspace overview excludes draft outputs and shows submitted outputs',
        in_array('جمع‌بندی کارگروه تست', $titles, true)
        && !in_array('پیش‌نویس پنهان کارگروه', $titles, true)
    );

    // Insert workspace message & verify retrieval
    $db->prepare(
        'INSERT INTO sharaf_workspace_messages (issue_id, user_id, author_name, author_role, message_text)
         VALUES ("water", ?, ?, ?, ?)'
    )->execute([$expertId, 'دکتر تست کارگروه', 'اندیشه‌ورزان', 'سلام همکاران تست کارگروه']);

    $msgStmt = $db->prepare('SELECT author_name, message_text FROM sharaf_workspace_messages WHERE issue_id = "water" AND user_id = ?');
    $msgStmt->execute([$expertId]);
    $msgs = $msgStmt->fetchAll(\PDO::FETCH_ASSOC);
    assertWsTest('Workspace chat message saved and retrieved cleanly', count($msgs) === 1 && $msgs[0]['message_text'] === 'سلام همکاران تست کارگروه');

    $cleanup();
} catch (Throwable $e) {
    $cleanup();
    echo "\nERROR: " . $e->getMessage() . "\n";
    exit(1);
}

echo "\nPassed: {$passed}, Failed: {$failed}\n";
exit($failed === 0 ? 0 : 1);
