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
require_once __DIR__ . '/../services/SharafCivicMediaService.php';
require_once __DIR__ . '/../services/SharafParliamentService.php';

use Parlink\Core\Database;
use Parlink\Models\SharafRecord;
use Parlink\Models\SharafUser;
use Parlink\Services\SharafCivicMediaService;
use Parlink\Services\SharafParliamentService;
use Throwable;

$config = require __DIR__ . '/../config/config.php';
if (is_file(__DIR__ . '/../config/config.local.php')) {
    $config = array_replace_recursive($config, require __DIR__ . '/../config/config.local.php');
}

$db = Database::connection($config);

echo "==========================================================\n";
echo "   PARLINK SHARAF - PRESSKIT & PARLIAMENT E2E TESTS\n";
echo "==========================================================\n\n";

$passed = 0;
$failed = 0;
function assertStep4(string $label, bool $ok, string $detail = ''): void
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

$testPhones = ['09129990061', '09129990062', '09129990063'];
$testIssueId = 'test_step4_e2e';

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
        'full_name' => 'دکتر تست رسانه و کارگروه',
        'organization' => 'دانشگاه تست',
        'job_title' => 'پژوهشگر',
        'focus_area' => 'سیاست‌گذاری',
    ]);
    $mpId = $userModel->create([
        'phone' => $testPhones[1],
        'role_id' => 'mp_office',
        'full_name' => 'دفتر نماینده تست',
        'organization' => 'کمیسیون مجلس',
        'job_title' => 'نماینده مجلس',
        'focus_area' => 'نظارت',
    ]);
    $schoolId = $userModel->create([
        'phone' => $testPhones[2],
        'role_id' => 'school',
        'full_name' => 'نام محرمانه دانش‌آموز گام۴',
        'organization' => 'دبیرستان محرمانه تست',
        'job_title' => 'دانش‌آموز',
        'focus_area' => 'محیط زیست',
    ]);

    $db->prepare(
        'INSERT INTO sharaf_issues (id, title_fa, subtitle_fa, commission_name, description_fa, priority_level, icon, is_active)
         VALUES (:id, :title, :sub, :comm, :desc, "high", "target", 1)'
    )->execute([
        'id' => $testIssueId,
        'title' => 'مسئله تستی گام ۴ پارلینک شرف',
        'sub' => 'زیرعنوان تستی',
        'comm' => 'کمیسیون تخصصی تست',
        'desc' => 'توضیحات مسئله تستی برای آزمون خودکار گام ۴.',
    ]);

    $expertUser = $userModel->findById($expertId);
    $mpUser = $userModel->findById($mpId);

    $civicService = new SharafCivicMediaService($db);
    $parliamentService = new SharafParliamentService($db);
    $recordModel = new SharafRecord($db);

    // 1. Seeded strategic issues presskits (access & innovation)
    $accessKit = $civicService->getPresskit('access');
    $innovationKit = $civicService->getPresskit('innovation');
    assertStep4(
        '1. getPresskit supports seeded access and innovation issues',
        !empty($accessKit['issue']['title_fa'])
        && !empty($accessKit['issue']['title'])
        && !empty($accessKit['verified_statistics'])
        && !empty($accessKit['parliament_hearing'])
        && !empty($innovationKit['verified_statistics'])
        && !empty($innovationKit['key_controversy_points']),
        'Missing seeded presskit sections'
    );

    // 2. Dynamic custom issue fallback stats & structured + legacy media inquiry persistence
    $structuredRes = $civicService->submitJournalisticInquiry($expertUser, [
        'issue_id' => $testIssueId,
        'title' => 'پرسش ساختاریافته رسانه',
        'press_angle' => 'زاویه نظارت بودجه‌ای',
        'target_commission' => 'کمیسیون برنامه و بودجه',
        'evidence_summary' => 'چرا سهم اعتبارات پروژه‌های استانی در سال جاری تخصیص کامل نیافت؟',
    ]);
    $legacyRes = $civicService->submitJournalisticInquiry($expertUser, [
        'issue_id' => $testIssueId,
        'questions' => 'پرسش قدیمی رسانه‌ای با کلید questions برای سازگاری کامل',
        'target_ministry' => 'وزارت نیرو',
    ]);
    $structuredRec = $recordModel->findById((string) $structuredRes['record_id']);
    $legacyRec = $recordModel->findById((string) $legacyRes['record_id']);
    $customKit = $civicService->getPresskit($testIssueId);
    assertStep4(
        '2. submitJournalisticInquiry supports structured and legacy payloads + dynamic Admin issue stats',
        !empty($structuredRes['record_id'])
        && ($structuredRec['fields_data']['press_angle'] ?? '') === 'زاویه نظارت بودجه‌ای'
        && ($structuredRec['fields_data']['target_commission'] ?? '') === 'کمیسیون برنامه و بودجه'
        && ($legacyRec['fields_data']['target_commission'] ?? '') === 'وزارت نیرو'
        && ($customKit['network_summary']['total_records'] ?? 0) === 2
        && !empty($customKit['verified_statistics']),
        json_encode(['structured' => $structuredRec['fields_data'] ?? null, 'metrics' => $customKit['network_summary'] ?? null], JSON_UNESCAPED_UNICODE)
    );

    // 3. Draft exclusion & student privacy shield in getPipeline
    $draftRecId = $recordModel->createRecord(
        $expertId,
        $testIssueId,
        'policy',
        'پیش‌نویس مخفی از خط‌سیر مجلس',
        ['summary' => 'نباید در شمارش خط‌سیر محاسبه شود'],
        'group_only',
        'draft'
    );
    $schoolRecId = $recordModel->createRecord(
        $schoolId,
        $testIssueId,
        'student',
        'پژوهش مدرسه در مسئله تستی',
        ['summary' => 'پیشنهاد صرفه‌جویی مدرسه'],
        'group_only',
        'submitted'
    );
    $recordModel->setStatus($schoolRecId, 'approved');

    // Compile packet via MP / Coordinator user
    $compileRes = $parliamentService->compilePacket($mpUser, [
        'issue_id' => $testIssueId,
        'title' => 'بسته تستی گام ۴',
        'summary' => 'تلفیق پیشنهاد تستی گام ۴',
        'record_ids' => [$schoolRecId],
    ]);

    $pipelineBeforeInquiry = $parliamentService->getPipeline($testIssueId);
    $approvedRows = $pipelineBeforeInquiry['approved_records'] ?? [];
    $firstApproved = $approvedRows[0] ?? [];
    assertStep4(
        '3. getPipeline excludes drafts, returns pipeline_steps & steps, and masks school students',
        !empty($compileRes['packet_id'])
        && ($pipelineBeforeInquiry['records_summary']['total_submitted'] ?? -1) === 3
        && ($pipelineBeforeInquiry['records_summary']['total_approved'] ?? -1) === 1
        && ($pipelineBeforeInquiry['pipeline_steps'] ?? []) === ($pipelineBeforeInquiry['steps'] ?? [])
        && count($pipelineBeforeInquiry['pipeline_steps'] ?? []) === 5
        && ($firstApproved['author_name'] ?? '') === 'دانش‌آموز پژوهشگر'
        && ($firstApproved['author_org'] ?? '') === 'مدرسه'
        && ($pipelineBeforeInquiry['digest_pdf_url'] ?? '') === "/api/sharaf/parliament/digest/{$testIssueId}.pdf",
        json_encode([
            'summary' => $pipelineBeforeInquiry['records_summary'] ?? null,
            'approved' => $firstApproved,
        ], JSON_UNESCAPED_UNICODE)
    );

    // 4. MP Inquiry authorization check & persistence
    $forbiddenRejected = false;
    try {
        $parliamentService->submitMpInquiry($expertUser, (string) $compileRes['packet_id'], 'پرسش غیرمجاز');
    } catch (Throwable $e) {
        $forbiddenRejected = str_contains($e->getMessage(), 'مجاز');
    }
    $mpInquiryRes = $parliamentService->submitMpInquiry(
        $mpUser,
        (string) $compileRes['packet_id'],
        'برنامه زمان‌بندی و منابع اجرایی این بسته چگونه تامین می‌شود؟'
    );
    $pipelineAfterInquiry = $parliamentService->getPipeline($testIssueId);
    assertStep4(
        '4. submitMpInquiry rejects non-MP users and persists MP supervisory question on packet',
        $forbiddenRejected
        && ($mpInquiryRes['status'] ?? '') === 'question_received'
        && ($pipelineAfterInquiry['packet']['mp_question_text'] ?? '') === 'برنامه زمان‌بندی و منابع اجرایی این بسته چگونه تامین می‌شود؟'
        && ($pipelineAfterInquiry['pipeline_steps'][3]['status'] ?? '') === 'completed',
        'MP inquiry authorization or persistence check failed'
    );
} catch (Throwable $e) {
    $failed++;
    echo "  [ERROR] Uncaught exception: " . $e->getMessage() . "\n";
} finally {
    $cleanup();
}

echo "\nSummary => Passed: {$passed}, Failed: {$failed}\n";
exit($failed > 0 ? 1 : 0);
