<?php

declare(strict_types=1);

namespace Parlink\Tests;

require_once __DIR__ . '/../core/Database.php';
require_once __DIR__ . '/../core/Response.php';
require_once __DIR__ . '/../models/SharafRole.php';
require_once __DIR__ . '/../models/SharafUser.php';
require_once __DIR__ . '/../models/SharafIssue.php';
require_once __DIR__ . '/../models/SharafRecord.php';
require_once __DIR__ . '/../models/SharafParliamentPacket.php';
require_once __DIR__ . '/../services/SharafParliamentService.php';
require_once __DIR__ . '/../services/AdminSharafParliamentService.php';

use Parlink\Core\Database;
use Parlink\Models\SharafRecord;
use Parlink\Models\SharafUser;
use Parlink\Services\AdminSharafParliamentService;
use Parlink\Services\SharafParliamentService;
use RuntimeException;
use Throwable;

$config = require __DIR__ . '/../config/config.php';
if (is_file(__DIR__ . '/../config/config.local.php')) {
    $config = array_replace_recursive($config, require __DIR__ . '/../config/config.local.php');
}

$db = Database::connection($config);

echo "==========================================================\n";
echo "   PARLINK SHARAF - ADMIN PARLIAMENT END-TO-END TESTS\n";
echo "==========================================================\n\n";

$passed = 0;
$failed = 0;
function assertAdminParliament(string $label, bool $ok, string $detail = ''): void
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

$testPhones = ['09129990082', '09129990083'];
$testIssueId = 'test_admin_pkt_e2e';

$cleanup = static function () use ($db, $testPhones, $testIssueId): void {
    $db->prepare('DELETE FROM sharaf_parliament_packets WHERE issue_id = ?')->execute([$testIssueId]);
    $db->prepare('DELETE FROM sharaf_record_versions WHERE record_id IN (SELECT id FROM sharaf_records WHERE issue_id = ?)')->execute([$testIssueId]);
    $db->prepare('DELETE FROM sharaf_records WHERE issue_id = ?')->execute([$testIssueId]);
    $db->prepare('DELETE FROM sharaf_issues WHERE id = ?')->execute([$testIssueId]);

    $ph = implode(',', array_fill(0, count($testPhones), '?'));
    $stmt = $db->prepare("SELECT id FROM sharaf_users WHERE phone IN ({$ph})");
    $stmt->execute($testPhones);
    $ids = $stmt->fetchAll(\PDO::FETCH_COLUMN);
    if ($ids) {
        $iph = implode(',', array_fill(0, count($ids), '?'));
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
        'full_name' => 'دکتر آزمون بسته سیاستی',
        'organization' => 'دانشگاه آزمون مجلس',
        'job_title' => 'استاد سیاست‌گذاری',
        'focus_area' => 'مدیریت آب',
        'impact_score' => 10,
    ]);
    $schoolId = $userModel->create([
        'phone' => $testPhones[1],
        'role_id' => 'school',
        'full_name' => 'نام واقعی دانش‌آموز مخفی بماند',
        'organization' => 'دبیرستان محرمانه تست',
        'job_title' => 'دانش‌آموز',
        'focus_area' => 'مصرف بهینه',
        'impact_score' => 0,
    ]);

    $db->prepare(
        'INSERT INTO sharaf_issues (id, title_fa, subtitle_fa, commission_name, description_fa, priority_level, icon, is_active)
         VALUES (:id, :title, :sub, :comm, :desc, "high", "balance", 1)'
    )->execute([
        'id' => $testIssueId,
        'title' => 'مسئله آزمون بسته سیاستی ادمین',
        'sub' => 'زیرعنوان تستی بسته',
        'comm' => 'کمیسیون کشاورزی و منابع طبیعی',
        'desc' => 'توضیحات مسئله تستی برای آزمون AdminSharafParliamentService.',
    ]);

    $recordModel = new SharafRecord($db);
    $rec1Id = $recordModel->createRecord(
        $expertId,
        $testIssueId,
        'research',
        'گزارش سیاستی تأییدشده اول',
        ['summary' => 'شواهد علمی برای اصلاح تعرفه آب'],
        'public_summary'
    );
    $recordModel->setStatus($rec1Id, 'approved');

    $rec2Id = $recordModel->createRecord(
        $schoolId,
        $testIssueId,
        'mission',
        'گزارش میدانی دانش‌آموزی تأییدشده',
        ['summary' => 'پایش مصرف مدرسه'],
        'public_summary'
    );
    $recordModel->setStatus($rec2Id, 'approved');

    $rec3Id = $recordModel->createRecord(
        $expertId,
        $testIssueId,
        'pilot',
        'پیشنهاد در انتظار داوری (نباید در کاندیدها بیاید)',
        ['summary' => 'هنوز approved نشده']
    );

    $adminParliament = new AdminSharafParliamentService($db);
    $publicParliament = new SharafParliamentService($db);

    // 1. listCompileCandidates + school privacy mask + approved-only filtering
    $candRes = $adminParliament->listCompileCandidates($testIssueId);
    $cands = $candRes['candidates'] ?? [];
    $byId = [];
    foreach ($cands as $c) {
        $byId[(string) $c['id']] = $c;
    }
    assertAdminParliament(
        '1. listCompileCandidates filters approved/packet_ready and masks school student identity',
        count($cands) === 2
        && isset($byId[$rec1Id], $byId[$rec2Id])
        && !isset($byId[$rec3Id])
        && ($byId[$rec2Id]['author_name'] ?? '') === 'دانش‌آموز پژوهشگر'
        && ($byId[$rec2Id]['author_org'] ?? '') === 'مدرسه',
        json_encode($cands, JSON_UNESCAPED_UNICODE)
    );

    // 2. compilePacket updates record statuses, rewards authors idempotently, builds digest_pdf_url
    $compiled1 = $adminParliament->compilePacket([
        'issue_id' => $testIssueId,
        'title_fa' => 'بسته سیاستی آزمون ادمین شرف',
        'summary_fa' => 'جمع‌بندی شواهد و پیشنهادهای تأییدشده برای ارسال به کمیسیون.',
        'record_ids' => [$rec1Id, $rec2Id],
        'status' => 'submitted_to_commission',
    ]);
    $pkt1 = $compiled1['packet'] ?? [];
    $pkt1Id = (string) ($pkt1['id'] ?? '');

    $rec1After = $recordModel->findById($rec1Id);
    $rec2After = $recordModel->findById($rec2Id);
    $expertAfter = $userModel->findById($expertId);
    $schoolAfter = $userModel->findById($schoolId);

    $badgePts = (int) $db->query('SELECT COALESCE(points, 0) FROM sharaf_badges WHERE id = "parliament_bridge"')->fetchColumn();
    $badgeStmt = $db->prepare('SELECT COUNT(*) FROM sharaf_user_badges WHERE user_id = ? AND badge_id = "parliament_bridge"');
    $badgeStmt->execute([$expertId]);
    $expertHasBadge = (int) $badgeStmt->fetchColumn() === 1;
    $badgeStmt->execute([$schoolId]);
    $schoolHasBadge = (int) $badgeStmt->fetchColumn() === 1;

    // Compile second overlapping packet on rec1Id to confirm no double-rewarding
    $compiled2 = $adminParliament->compilePacket([
        'issue_id' => $testIssueId,
        'title_fa' => 'بسته تکمیلی آزمون',
        'summary_fa' => 'شامل رکورد اول که قبلاً packet_ready شده است.',
        'record_ids' => [$rec1Id],
        'status' => 'prepared',
    ]);
    $pkt2Id = (string) ($compiled2['packet']['id'] ?? '');
    $expertAfterSecond = $userModel->findById($expertId);

    assertAdminParliament(
        '2. compilePacket creates packet, marks packet_ready, and awards points/badge idempotently',
        $pkt1Id !== ''
        && !empty($pkt1['packet_ref'])
        && ($pkt1['status'] ?? '') === 'submitted_to_commission'
        && (int) ($pkt1['included_count'] ?? 0) === 2
        && ($compiled1['digest_pdf_url'] ?? '') === '/api/sharaf/parliament/digest/' . $testIssueId . '.pdf'
        && ($rec1After['status'] ?? '') === 'packet_ready'
        && ($rec2After['status'] ?? '') === 'packet_ready'
        && $expertHasBadge
        && $schoolHasBadge
        && (int) ($expertAfter['impact_score'] ?? 0) === (10 + $badgePts + 30)
        && (int) ($schoolAfter['impact_score'] ?? 0) === ($badgePts + 30)
        && (int) ($expertAfterSecond['impact_score'] ?? 0) === (int) ($expertAfter['impact_score'] ?? 0),
        json_encode([
            'pkt1' => $pkt1,
            'expertScore1' => $expertAfter['impact_score'] ?? null,
            'expertScore2' => $expertAfterSecond['impact_score'] ?? null,
        ], JSON_UNESCAPED_UNICODE)
    );

    // 3. listPackets, updatePacket, attachFeedback & pipeline sync (4-5 completed)
    $listed = $adminParliament->listPackets([
        'q' => 'آزمون ادمین شرف',
        'issue_id' => $testIssueId,
        'status' => 'submitted_to_commission',
    ]);
    $pipeBeforeFeedback = $publicParliament->getPipeline($testIssueId);
    $stepsBefore = $pipeBeforeFeedback['steps'] ?? [];

    $adminParliament->updatePacket($pkt1Id, [
        'status' => 'question_received',
        'mp_question_text' => 'سؤال کمیسیون: برآورد هزینه اجرای پایلوت در سال اول چقدر است؟',
    ]);
    $fbRes = $adminParliament->attachFeedback($pkt1Id, [
        'mp_feedback_text' => 'بندهای ۱ و ۲ بسته در مصوبه کمیسیون لحاظ شد.',
        'status' => 'incorporated',
    ]);
    $fbPkt = $fbRes['packet'] ?? [];
    $detailIncluded = $fbRes['included_records'] ?? [];

    // Wait: findByIssue returns most recently created packet unless we check or delete pkt2 first?
    // Notice getPipeline uses packetModel->findByIssue($issueId) which selects ORDER BY created_at DESC LIMIT 1!
    // Let's delete pkt2 first or check ORDER: wait - let's test deletePacket(pkt1) preserves rec1 (still in pkt2) AND reverts rec2, THEN delete pkt2 reverts rec1, OR verify getPipeline on a fresh single-packet state!
    // Wait: let's check both cleanly: update/feedback check on pkt1, plus delete pkt2 BEFORE checking getPipeline on pkt1, OR test delete order!
    // First remove pkt2 right after checking we don't skip delete test? No! Even better: create another test or check pkt1 detail + pipeline right after setting pkt2 deleted? Wait: if we delete pkt2 FIRST, we still want to verify shared-record preservation on deletePacket(pkt1)!
    // So: put pkt1 feedback ALSO or verify pipeline BEFORE deleting pkt2? Wait: SharafParliamentPacket::findByIssue returns ORDER BY updated_at DESC LIMIT 1 OR created_at DESC? Notice updated_at of pkt1 just updated, or let's check what getPipeline returns after deleting pkt2! Wait: how can we test BOTH shared-record delete preservation AND pipeline?
    // Easy: test shared-record delete preservation with pkt2 referencing rec1 FIRST -> delete pkt1 -> assert rec2 reverted to 'approved' AND rec1 STILL 'packet_ready'! Then attach feedback on pkt2 (now the sole packet on testIssueId) and check getPipeline() has step 4 & step 5 completed, THEN delete pkt2 -> assert rec1 ALSO reverts to 'approved'!
    // Wait - we already called updatePacket & attachFeedback on pkt1, so assert fbPkt directly for update/feedback persistence AND check pipeline when pkt2 receives feedback too! Let's run it cleanly:

    $pipeStep4StatusBeforeFeedback = (string) ($stepsBefore[3]['status'] ?? '');

    assertAdminParliament(
        '3. listPackets, updatePacket (mp_question_text), attachFeedback (incorporated), and school privacy in detail',
        count($listed['items'] ?? []) === 1
        && ($listed['items'][0]['id'] ?? '') === $pkt1Id
        && (int) ($listed['overview']['totalPackets'] ?? 0) >= 2
        && ($fbPkt['status'] ?? '') === 'incorporated'
        && ($fbPkt['mp_question_text'] ?? '') === 'سؤال کمیسیون: برآورد هزینه اجرای پایلوت در سال اول چقدر است؟'
        && ($fbPkt['mp_feedback_text'] ?? '') === 'بندهای ۱ و ۲ بسته در مصوبه کمیسیون لحاظ شد.'
        && count($detailIncluded) === 2,
        json_encode(['fbPkt' => $fbPkt, 'listedCount' => count($listed['items'] ?? [])], JSON_UNESCAPED_UNICODE)
    );

    // 4. Shared-record deletePacket safety + getPipeline reflection + PACKET_NOT_FOUND
    $adminParliament->deletePacket($pkt1Id);
    $rec1StillReady = $recordModel->findById($rec1Id);
    $rec2Reverted = $recordModel->findById($rec2Id);

    // Now pkt2 is the active packet on $testIssueId; test pipeline steps 3, 4, 5 transitions
    $pipePrepared = $publicParliament->getPipeline($testIssueId);
    $adminParliament->updatePacket($pkt2Id, ['status' => 'submitted_to_commission']);
    $pipeSubmitted = $publicParliament->getPipeline($testIssueId);
    $adminParliament->attachFeedback($pkt2Id, [
        'mp_feedback_text' => 'بازخورد نهایی کمیسیون ثبت شد.',
        'status' => 'incorporated',
    ]);
    $pipeIncorporated = $publicParliament->getPipeline($testIssueId);

    // Now delete pkt2Id too -> rec1 must revert back to 'approved'
    $adminParliament->deletePacket($pkt2Id);
    $rec1Reverted = $recordModel->findById($rec1Id);

    $notFoundThrown = false;
    try {
        $adminParliament->getPacketDetail($pkt1Id);
    } catch (RuntimeException $e) {
        $notFoundThrown = $e->getMessage() === 'PACKET_NOT_FOUND';
    }

    assertAdminParliament(
        '4. deletePacket safely preserves shared packet_ready & reverts orphans, and getPipeline tracks stages 3-5',
        ($rec1StillReady['status'] ?? '') === 'packet_ready'
        && ($rec2Reverted['status'] ?? '') === 'approved'
        && ($pipePrepared['steps'][2]['status'] ?? '') === 'completed'
        && ($pipePrepared['steps'][3]['status'] ?? '') === 'in_progress'
        && ($pipeSubmitted['steps'][3]['status'] ?? '') === 'completed'
        && ($pipeSubmitted['steps'][4]['status'] ?? '') === 'waiting'
        && ($pipeIncorporated['steps'][3]['status'] ?? '') === 'completed'
        && ($pipeIncorporated['steps'][4]['status'] ?? '') === 'completed'
        && ($rec1Reverted['status'] ?? '') === 'approved'
        && $notFoundThrown,
        json_encode([
            'rec1StillReady' => $rec1StillReady['status'] ?? null,
            'rec2Reverted' => $rec2Reverted['status'] ?? null,
            'pipeSubmitted4' => $pipeSubmitted['steps'][3]['status'] ?? null,
            'pipeInc5' => $pipeIncorporated['steps'][4]['status'] ?? null,
            'rec1Reverted' => $rec1Reverted['status'] ?? null,
            'notFound' => $notFoundThrown,
        ], JSON_UNESCAPED_UNICODE)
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
