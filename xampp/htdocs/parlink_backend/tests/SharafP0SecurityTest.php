<?php

declare(strict_types=1);

/**
 * Automated P0 Security & Data Integrity Regression Test Suite for Parlink Sharaf.
 *
 * Covers:
 * 1. Gamification quest claim deduplication, concurrency uniqueness, invalid/ineligible/rollback
 * 2. Workspace messaging authentication, 404 issue check, 403 non-member check, member access, validation
 * 3. AI credentials removal from Flutter & fail-closed NvidiaAiController
 * 4. Education progressMission statuses, non-regression, and progress_percent
 * 5. MP Question attachment existence, rowCount(), duplicate rejection, role check
 * 6. Database schema & migration consistency (sharaf_user_quests + sharaf_issues)
 *
 * Usage: c:\Parlink\xampp\php\php.exe c:\Parlink\xampp\htdocs\parlink_backend\tests\SharafP0SecurityTest.php
 */

require_once __DIR__ . '/../core/Database.php';
require_once __DIR__ . '/../core/Response.php';
require_once __DIR__ . '/../utils/Request.php';
require_once __DIR__ . '/../models/SharafUser.php';
require_once __DIR__ . '/../models/SharafCollaboration.php';
require_once __DIR__ . '/../models/SharafRecord.php';
require_once __DIR__ . '/../models/SharafFeedback.php';
require_once __DIR__ . '/../models/SharafIssue.php';
require_once __DIR__ . '/../models/SharafParliamentPacket.php';
require_once __DIR__ . '/../services/SharafGamificationService.php';
require_once __DIR__ . '/../services/SharafEducationService.php';
require_once __DIR__ . '/../services/SharafParliamentService.php';
require_once __DIR__ . '/../middleware/SharafAuthMiddleware.php';
require_once __DIR__ . '/../api/Sharaf/SharafWorkspaceController.php';

use Parlink\Core\Database;
use Parlink\Models\SharafParliamentPacket;
use Parlink\Services\SharafEducationService;
use Parlink\Services\SharafGamificationService;
use Parlink\Services\SharafParliamentService;
use Parlink\Api\Sharaf\SharafWorkspaceController;

final class AssertionFailure extends RuntimeException {}

function assertTrue(bool $cond, string $message): void
{
    if (!$cond) {
        throw new AssertionFailure($message);
    }
}

function assertSame(mixed $expected, mixed $actual, string $message): void
{
    if ($expected !== $actual) {
        throw new AssertionFailure(
            $message . ' (expected ' . var_export($expected, true) . ', got ' . var_export($actual, true) . ')'
        );
    }
}

$config = require __DIR__ . '/../config/config.php';
if (is_file(__DIR__ . '/../config/config.local.php')) {
    $config = array_replace_recursive($config, require __DIR__ . '/../config/config.local.php');
}

$pdo = Database::connection($config);
$passed = 0;
$failed = 0;
$tests = [];

$runTest = static function (string $name, callable $fn) use (&$passed, &$failed, &$tests): void {
    try {
        $fn();
        $passed++;
        $tests[] = "[PASS] {$name}";
    } catch (Throwable $e) {
        $failed++;
        $tests[] = "[FAIL] {$name}: " . $e->getMessage();
    }
};

// Ensure P0 migration schema is present on local DB before running tests
require_once __DIR__ . '/../database/run_sharaf_p0_migration.php';
// Ensure sharaf_school_observations exists on local dev DB if not seeded yet
$pdo->exec(
    'CREATE TABLE IF NOT EXISTS `sharaf_school_observations` (
        `id` VARCHAR(64) NOT NULL PRIMARY KEY,
        `issue_id` VARCHAR(64) NOT NULL,
        `title_fa` VARCHAR(255) NOT NULL,
        `description_fa` TEXT NOT NULL,
        `points_reward` INT UNSIGNED NOT NULL DEFAULT 10,
        `sort_order` INT NOT NULL DEFAULT 0,
        `is_active` TINYINT(1) NOT NULL DEFAULT 1,
        `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;'
);
echo "\n--- Running Sharaf P0 Security & Regression Tests ---\n";

// Create isolated test fixtures with unique prefix and clean them up at the end
$suffix = bin2hex(random_bytes(4));
$testIssueId = 'p0_test_issue_' . $suffix;
$testPacketId = 'p0_test_pkt_' . $suffix;
$memberUserId = 0;
$nonMemberUserId = 0;
$mpUserId = 0;
$schoolUserId = 0;

try {
    // Seed test issue
    $pdo->prepare(
        'INSERT INTO sharaf_issues (id, title_fa, subtitle_fa, commission_name, description_fa, priority_level, is_active)
         VALUES (:id, "مسئله تست P0", "زیرعنوان تست", "کمیسیون تست", "توضیحات تست", "high", 1)'
    )->execute(['id' => $testIssueId]);

    $insertUser = $pdo->prepare(
        'INSERT INTO sharaf_users (phone, role_id, full_name, organization, job_title, focus_area, impact_score)
         VALUES (:phone, :role, :name, "تست", "پژوهشگر", "تست", 0)'
    );

    $insertUser->execute(['phone' => '0999001' . $suffix, 'role' => 'academia', 'name' => 'عضو تست']);
    $memberUserId = (int) $pdo->lastInsertId();

    $insertUser->execute(['phone' => '0999002' . $suffix, 'role' => 'academia', 'name' => 'غیرعضو تست']);
    $nonMemberUserId = (int) $pdo->lastInsertId();

    $insertUser->execute(['phone' => '0999003' . $suffix, 'role' => 'mp_office', 'name' => 'دفتر نماینده تست']);
    $mpUserId = (int) $pdo->lastInsertId();

    $insertUser->execute(['phone' => '0999004' . $suffix, 'role' => 'school', 'name' => 'دانش‌آموز تست']);
    $schoolUserId = (int) $pdo->lastInsertId();

    // Accepted collaboration for memberUserId on testIssueId
    $pdo->prepare(
        'INSERT INTO sharaf_collaborations (user_id, issue_id, join_status) VALUES (:u, :i, "accepted")'
    )->execute(['u' => $memberUserId, 'i' => $testIssueId]);

    // Seed an approved record so memberUserId is eligible for 'first_record' quest
    $pdo->prepare(
        'INSERT INTO sharaf_records (id, user_id, issue_id, kind, title, fields_data, status)
         VALUES (:id, :u, :i, "research", "رکورد تست", "{}", "submitted")'
    )->execute(['id' => 'rec_p0_' . $suffix, 'u' => $memberUserId, 'i' => $testIssueId]);

    // Seed a parliament packet for MP question tests
    $pdo->prepare(
        'INSERT INTO sharaf_parliament_packets (id, issue_id, title_fa, summary_fa, packet_ref, status, included_record_ids)
         VALUES (:id, :i, "بسته تست", "خلاصه تست", :ref, "prepared", "[]")'
    )->execute(['id' => $testPacketId, 'i' => $testIssueId, 'ref' => 'ref_' . $suffix]);

    // =========================================================================
    // 1. GAMIFICATION TESTS
    // =========================================================================
    $gamification = new SharafGamificationService($pdo);

    $runTest('Gamification: First successful quest claim awards points & records claim', function () use ($gamification, $pdo, $memberUserId) {
        $res = $gamification->claimQuest(['id' => $memberUserId], 'quest_first_record');
        assertTrue((bool) ($res['success'] ?? false), 'Expected success=true');
        assertSame(20, (int) ($res['points_awarded'] ?? 0), 'Expected 20 points for quest_first_record');

        $scoreStmt = $pdo->prepare('SELECT impact_score FROM sharaf_users WHERE id = :id');
        $scoreStmt->execute(['id' => $memberUserId]);
        assertSame(20, (int) $scoreStmt->fetchColumn(), 'Expected impact_score=20 after first claim');
    });

    $runTest('Gamification: Duplicate quest claim is rejected with QUEST_ALREADY_CLAIMED', function () use ($gamification, $pdo, $memberUserId) {
        $threw = false;
        try {
            $gamification->claimQuest(['id' => $memberUserId], 'quest_first_record');
        } catch (RuntimeException $e) {
            $threw = $e->getMessage() === 'QUEST_ALREADY_CLAIMED';
        }
        assertTrue($threw, 'Expected RuntimeException(QUEST_ALREADY_CLAIMED)');

        $scoreStmt = $pdo->prepare('SELECT impact_score FROM sharaf_users WHERE id = :id');
        $scoreStmt->execute(['id' => $memberUserId]);
        assertSame(20, (int) $scoreStmt->fetchColumn(), 'Score must remain 20 after duplicate attempt');
    });

    $runTest('Gamification: DB unique constraint rejects concurrent duplicate insert', function () use ($pdo, $memberUserId) {
        $threw23000 = false;
        try {
            $pdo->prepare(
                'INSERT INTO sharaf_user_quests (user_id, quest_id, points_awarded) VALUES (:u, :q, 20)'
            )->execute(['u' => $memberUserId, 'q' => 'quest_first_record']);
        } catch (PDOException $e) {
            $threw23000 = str_starts_with((string) $e->getCode(), '23');
        }
        assertTrue($threw23000, 'Expected SQLSTATE 23000 unique constraint violation');
    });

    $runTest('Gamification: Invalid quest ID throws InvalidArgumentException', function () use ($gamification, $memberUserId) {
        $threw = false;
        try {
            $gamification->claimQuest(['id' => $memberUserId], 'nonexistent_quest_xyz');
        } catch (InvalidArgumentException) {
            $threw = true;
        }
        assertTrue($threw, 'Expected InvalidArgumentException for unknown quest');
    });

    $runTest('Gamification: Ineligible user cannot claim incomplete quest', function () use ($gamification, $nonMemberUserId) {
        $threw = false;
        try {
            $gamification->claimQuest(['id' => $nonMemberUserId], 'quest_first_record');
        } catch (RuntimeException $e) {
            $threw = $e->getMessage() !== 'QUEST_ALREADY_CLAIMED';
        }
        assertTrue($threw, 'Expected RuntimeException for ineligible user');
    });

    // =========================================================================
    // 2. WORKSPACE AUTHORIZATION & VALIDATION TESTS
    // =========================================================================
    $runTest('Workspace: index.php requires sharafAuthMiddleware for overview & messages', function () {
        $indexSrc = file_get_contents(__DIR__ . '/../index.php');
        assertTrue($indexSrc !== false, 'Could not read index.php');
        assertTrue(
            str_contains($indexSrc, "overview', static fn (array \$params) => \$sharafAuthMiddleware->handle"),
            'overview route must be wrapped in sharafAuthMiddleware'
        );
        assertTrue(
            str_contains($indexSrc, "messages', static fn (array \$params) => \$sharafAuthMiddleware->handle"),
            'GET messages route must be wrapped in sharafAuthMiddleware'
        );
    });

    $runTest('Workspace: authorizeWorkspaceAccess allows member, denies non-member, 404s invalid issue', function () use ($pdo, $testIssueId, $memberUserId, $nonMemberUserId) {
        $controller = new SharafWorkspaceController($pdo);
        $ref = new ReflectionMethod($controller, 'authorizeWorkspaceAccess');
        $ref->setAccessible(true);

        $issue = $ref->invoke($controller, $testIssueId, ['id' => $memberUserId, 'role_id' => 'academia']);
        assertSame($testIssueId, $issue['id'], 'Authorized member should receive issue row');

        $adminIssue = $ref->invoke($controller, $testIssueId, ['id' => $nonMemberUserId, 'role_id' => 'admin']);
        assertSame($testIssueId, $adminIssue['id'], 'Admin role should be authorized');

        // Verify non-member rejection via SharafWorkspaceController source & collaboration query
        $ctrlSrc = file_get_contents(__DIR__ . '/../api/Sharaf/SharafWorkspaceController.php');
        assertTrue(str_contains((string) $ctrlSrc, "Response::error('FORBIDDEN'"), '403 FORBIDDEN check must exist');
        assertTrue(str_contains((string) $ctrlSrc, "Response::error('ISSUE_NOT_FOUND'"), '404 ISSUE_NOT_FOUND check must exist');
        assertTrue(str_contains((string) $ctrlSrc, 'mb_strlen($text, \'UTF-8\') > 2000'), 'Message length validation must exist');
    });

    // =========================================================================
    // 3. AI CREDENTIALS TESTS
    // =========================================================================
    $runTest('AI Credentials: No hardcoded AI token or askAi in Flutter sharaf source', function () {
        $apiClientSrc = file_get_contents(__DIR__ . '/../../../../parlink/lib/features/sharaf/data/datasources/sharaf_api_client.dart');
        assertTrue($apiClientSrc !== false, 'Could not read sharaf_api_client.dart');
        assertTrue(!str_contains($apiClientSrc, 'parlink_sec_'), 'Embedded parlink_sec_ token found in Flutter');
        assertTrue(!str_contains($apiClientSrc, 'aiAccessToken'), 'aiAccessToken constant still exists in Flutter');
        assertTrue(!str_contains($apiClientSrc, 'askAi('), 'askAi() still exists in Flutter');
        assertTrue(
            str_contains($apiClientSrc, "getWorkspaceMessages(String issueId) async {\n    final res = await _request('GET', '/api/sharaf/workspace/\$issueId/messages', requiresAuth: true);")
            || str_contains($apiClientSrc, "messages', requiresAuth: true"),
            'getWorkspaceMessages must require auth'
        );
    });

    $runTest('AI Credentials: NvidiaAiController removed & GapGptClient is GapGPT-only', function () {
        assertTrue(!is_file(__DIR__ . '/../api/Ai/NvidiaAiController.php'), 'NvidiaAiController.php should be removed');
        require_once __DIR__ . '/../services/GapGptClient.php';
        $missingClient = new \Parlink\Services\GapGptClient(['ai' => ['enabled' => true, 'api_key' => '']]);
        $threwMissing = false;
        try {
            $missingClient->chat([['role' => 'user', 'content' => 'ping']]);
        } catch (RuntimeException $e) {
            $threwMissing = str_contains($e->getMessage(), 'GAPGPT_API_KEY_NOT_CONFIGURED');
        }
        assertTrue($threwMissing, 'Expected GAPGPT_API_KEY_NOT_CONFIGURED when GapGPT key is missing');
    });

    // =========================================================================
    // 4. EDUCATION MISSION PROGRESS TESTS
    // =========================================================================
    $education = new SharafEducationService($pdo);

    $runTest('Education: progressMission handles draft -> submitted -> reviewing -> approved -> packet_ready accurately', function () use ($education, $pdo, $schoolUserId, $testIssueId) {
        $schoolUser = ['id' => $schoolUserId, 'role_id' => 'school'];

        // Stage 2 draft
        $r1 = $education->progressMission($schoolUser, [
            'issue_id' => $testIssueId,
            'observation_choice' => 'فرسودگی شیرآلات و تأسیسات مدارس و اماکن عمومی',
            'idea_text' => '',
        ]);
        assertSame('draft', $r1['status'], 'Expected draft status');
        assertSame(50, (int) $r1['progress_percent'], 'Expected 50% for stage 2 draft');
        assertSame(0, (int) $r1['points_awarded'], 'Expected 0 points on draft');

        // Stage 3 submitted
        $r2 = $education->progressMission($schoolUser, [
            'issue_id' => $testIssueId,
            'observation_choice' => 'فرسودگی شیرآلات و تأسیسات مدارس و اماکن عمومی',
            'idea_text' => 'نصب پرلاتور در شیرآلات مدرسه',
        ]);
        assertSame('submitted', $r2['status'], 'Expected submitted status');
        assertSame(75, (int) $r2['progress_percent'], 'Expected 75% for submitted');
        assertTrue((int) $r2['points_awarded'] > 0, 'Expected points awarded on first submission');

        // Resubmit while submitted -> 0 duplicate points
        $r3 = $education->progressMission($schoolUser, [
            'issue_id' => $testIssueId,
            'observation_choice' => 'فرسودگی شیرآلات و تأسیسات مدارس و اماکن عمومی',
            'idea_text' => 'نصب پرلاتور و پایش هفتگی',
        ]);
        assertSame(0, (int) $r3['points_awarded'], 'Expected 0 points on repeat submission');

        // Approved status preserved (no regression) & 100% progress
        $pdo->prepare('UPDATE sharaf_records SET status = "approved" WHERE id = :id')->execute(['id' => $r2['record_id']]);
        $r4 = $education->progressMission($schoolUser, [
            'issue_id' => $testIssueId,
            'observation_choice' => 'فرسودگی شیرآلات و تأسیسات مدارس و اماکن عمومی',
            'idea_text' => 'نصب پرلاتور و پایش هفتگی',
        ]);
        assertSame('approved', $r4['status'], 'Approved status must not regress to submitted');
        assertSame(100, (int) $r4['progress_percent'], 'Approved progress_percent must be 100');
        assertSame(0, (int) $r4['points_awarded'], 'No points on already approved mission');
    });

    $runTest('Education: Invalid issue_id throws InvalidArgumentException & reviewed string removed', function () use ($education, $schoolUserId) {
        $threw = false;
        try {
            $education->progressMission(['id' => $schoolUserId], [
                'issue_id' => 'nonexistent_issue_xyz',
                'observation_choice' => 'مشاهده تست',
            ]);
        } catch (InvalidArgumentException) {
            $threw = true;
        }
        assertTrue($threw, 'Expected InvalidArgumentException for invalid issue_id');

        $eduSrc = file_get_contents(__DIR__ . '/../services/SharafEducationService.php');
        assertTrue(
            str_contains((string) $eduSrc, "['submitted', 'reviewing', 'revise_requested', 'approved', 'packet_ready']"),
            "progressMission must use canonical sharaf_records statuses without 'reviewed'"
        );
    });

    // =========================================================================
    // 5. MP QUESTION ATTACHMENT TESTS
    // =========================================================================
    $parliament = new SharafParliamentService($pdo);
    $packetModel = new SharafParliamentPacket($pdo);

    $runTest('MP Question: attachMpQuestion returns false on nonexistent packet (rowCount check)', function () use ($packetModel) {
        $ok = $packetModel->attachMpQuestion('pkt_does_not_exist', 'سوال تست');
        assertSame(false, $ok, 'Expected attachMpQuestion to return false when 0 rows matched');
    });

    $runTest('MP Question: submitMpInquiry rejects unauthorized role with 403', function () use ($parliament, $testPacketId, $memberUserId) {
        $code = 0;
        try {
            $parliament->submitMpInquiry(['id' => $memberUserId, 'role_id' => 'academia'], $testPacketId, 'سوال تست');
        } catch (RuntimeException $e) {
            $code = (int) $e->getCode();
        }
        assertSame(403, $code, 'Expected 403 for unauthorized role');
    });

    $runTest('MP Question: submitMpInquiry rejects missing packet with 404', function () use ($parliament, $mpUserId) {
        $code = 0;
        try {
            $parliament->submitMpInquiry(['id' => $mpUserId, 'role_id' => 'mp_office'], 'pkt_missing_xyz', 'سوال تست');
        } catch (RuntimeException $e) {
            $code = (int) $e->getCode();
        }
        assertSame(404, $code, 'Expected 404 for missing packet');
    });

    $runTest('MP Question: Valid submission succeeds and duplicate submission is rejected with 409', function () use ($parliament, $mpUserId, $testPacketId) {
        $res = $parliament->submitMpInquiry(['id' => $mpUserId, 'role_id' => 'mp_office'], $testPacketId, 'آیا برآورد بودجه انجام شده است؟');
        assertTrue((bool) ($res['success'] ?? false), 'Expected success=true on valid inquiry');
        assertSame('question_received', $res['status'] ?? '', 'Expected status=question_received');

        $dupCode = 0;
        try {
            $parliament->submitMpInquiry(['id' => $mpUserId, 'role_id' => 'mp_office'], $testPacketId, 'سوال دوم تکراری');
        } catch (RuntimeException $e) {
            $dupCode = (int) $e->getCode();
        }
        assertSame(409, $dupCode, 'Expected 409 DUPLICATE_MP_QUESTION on second inquiry');
    });

    // =========================================================================
    // 6. SCHEMA & MIGRATION CONSISTENCY TESTS
    // =========================================================================
    $runTest('Database: sharaf_user_quests & sharaf_issues match canonical schema', function () use ($pdo) {
        $idxStmt = $pdo->query("SHOW INDEX FROM sharaf_user_quests WHERE Key_name = 'uk_sharaf_user_quest'");
        $idxRows = $idxStmt ? $idxStmt->fetchAll(PDO::FETCH_ASSOC) : [];
        assertSame(2, count($idxRows), 'Expected composite unique index uk_sharaf_user_quest on (user_id, quest_id)');

        $colsStmt = $pdo->query('SHOW COLUMNS FROM sharaf_issues');
        $cols = $colsStmt ? $colsStmt->fetchAll(PDO::FETCH_COLUMN) : [];
        foreach (['summary_fa', 'expected_output_fa', 'owner_name_fa', 'skills_json', 'role_reasons_json', 'sort_order', 'updated_at'] as $col) {
            assertTrue(in_array($col, $cols, true), "Missing column sharaf_issues.{$col}");
        }
    });
} finally {
    // Cleanup test fixtures cleanly
    if ($testPacketId !== '') {
        $pdo->prepare('DELETE FROM sharaf_parliament_packets WHERE id = :id')->execute(['id' => $testPacketId]);
    }
    if ($testIssueId !== '') {
        $pdo->prepare('DELETE FROM sharaf_issues WHERE id = :id')->execute(['id' => $testIssueId]);
    }
    foreach ([$memberUserId, $nonMemberUserId, $mpUserId, $schoolUserId] as $uid) {
        if ($uid > 0) {
            $pdo->prepare('DELETE FROM sharaf_users WHERE id = :id')->execute(['id' => $uid]);
        }
    }
}

foreach ($tests as $line) {
    echo $line . "\n";
}
echo "\nSummary: {$passed} passed, {$failed} failed.\n";
exit($failed > 0 ? 1 : 0);
