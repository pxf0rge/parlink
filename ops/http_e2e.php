<?php
declare(strict_types=1);

/**
 * Real HTTP integration / API-level E2E test against a running PHP server
 * backed by a disposable MySQL 8 database. No mocks. No production writes.
 *
 * Run on server:
 *   TEST_DB=<disposable_db> php http_e2e.php http://127.0.0.1:8899
 */

require_once getenv('STAGE_BACKEND') . '/core/Database.php';
require_once getenv('STAGE_BACKEND') . '/utils/Jwt.php';

use Parlink\Core\Database;
use Parlink\Utils\Jwt;

$base = rtrim($argv[1] ?? 'http://127.0.0.1:8899', '/');
$backend = getenv('STAGE_BACKEND');
$baseCfg = require $backend . '/config/config.php';
$localCfg = require $backend . '/config/config.local.php';
$cfg = array_replace_recursive($baseCfg, $localCfg);
$pdo = Database::connection($cfg);
date_default_timezone_set((string) ($cfg['app']['timezone'] ?? 'Asia/Tehran'));
$dbName = (string) $pdo->query('SELECT DATABASE()')->fetchColumn();
if ($dbName === 'parlink' || str_starts_with($dbName, 'parlink_restore') || $dbName === 'parlinkapp_wp') {
    fwrite(STDERR, "Refusing to run on non-disposable DB: {$dbName}\n");
    exit(2);
}
$secret = (string) ($cfg['jwt']['secret'] ?? '');
if ($secret === '') { fwrite(STDERR, "Missing jwt secret\n"); exit(2); }

$passed = 0; $failed = 0; $lines = [];
function check(string $name, bool $cond, string $detail = ''): void {
    global $passed, $failed, $lines;
    if ($cond) { $passed++; $lines[] = "[PASS] {$name}"; }
    else { $failed++; $lines[] = "[FAIL] {$name}" . ($detail !== '' ? " :: {$detail}" : ''); }
}
function req(string $method, string $path, ?string $token = null, ?array $body = null): array {
    global $base;
    $ch = curl_init($base . $path);
    $headers = ['Accept: application/json'];
    if ($token !== null) { $headers[] = 'Authorization: Bearer ' . $token; }
    $opts = [
        CURLOPT_CUSTOMREQUEST => $method,
        CURLOPT_RETURNTRANSFER => true,
        CURLOPT_HTTPHEADER => $headers,
        CURLOPT_TIMEOUT => 20,
    ];
    if ($body !== null) {
        $headers[] = 'Content-Type: application/json';
        $opts[CURLOPT_HTTPHEADER] = $headers;
        $opts[CURLOPT_POSTFIELDS] = json_encode($body, JSON_UNESCAPED_UNICODE);
    }
    curl_setopt_array($ch, $opts);
    $raw = curl_exec($ch);
    $code = (int) curl_getinfo($ch, CURLINFO_HTTP_CODE);
    curl_close($ch);
    $json = is_string($raw) ? json_decode($raw, true) : null;
    return [$code, $json, (string) $raw];
}
function tokenFor(array $user): string {
    global $secret;
    return Jwt::encode([
        'sub' => (int) $user['id'],
        'role' => (string) $user['role_id'],
        'iat' => time(),
        'exp' => time() + 3600,
    ], $secret);
}

$suffix = bin2hex(random_bytes(4));
$issueId = 'httpissue_' . $suffix;
$wgId = 0; $userIds = [];
$legacyInvIds = [];

try {
    $pdo->prepare(
        'INSERT INTO sharaf_issues (id, title_fa, subtitle_fa, commission_name, description_fa, priority_level, is_active)
         VALUES (:id, "مسئله HTTP", "زیرعنوان", "کمیسیون تست", "توضیحات", "high", 1)'
    )->execute(['id' => $issueId]);

    $insUser = $pdo->prepare(
        'INSERT INTO sharaf_users (phone, role_id, full_name, organization, job_title, focus_area, impact_score, is_active)
         VALUES (:p, :r, :n, "سازمان", "سمت", "حوزه", 0, 1)'
    );
    $roles = [
        'applicant1' => 'student',
        'applicant2' => 'specialist',
        'outsider' => 'media',
        'lead' => 'specialist',
        'member' => 'student',
        'admin' => 'network_secretary',
        'leadglobal' => 'workgroup_lead',
    ];
    $users = [];
    foreach ($roles as $key => $role) {
        $insUser->execute(['p' => '0998' . random_int(1000000, 9999999), 'r' => $role, 'n' => "HTTP {$key} {$suffix}"]);
        $id = (int) $pdo->lastInsertId();
        $userIds[$key] = $id;
        $users[$key] = ['id' => $id, 'role_id' => $role];
    }
    $tok = [];
    foreach ($users as $k => $u) { $tok[$k] = tokenFor($u); }

    $pdo->prepare(
        'INSERT INTO sharaf_workgroups (issue_id, name_fa, lead_name, lead_user_id, status)
         VALUES (:i, :n, :ln, :lu, "active")'
    )->execute(['i' => $issueId, 'n' => "کارگروه HTTP {$suffix}", 'ln' => 'HTTP lead', 'lu' => $users['lead']['id']]);
    $wgId = (int) $pdo->lastInsertId();
    $insMem = $pdo->prepare('INSERT INTO sharaf_workgroup_members (workgroup_id, user_id, role, status) VALUES (:w, :u, :r, "active")');
    $insMem->execute(['w' => $wgId, 'u' => $users['lead']['id'], 'r' => 'lead']);
    $insMem->execute(['w' => $wgId, 'u' => $users['member']['id'], 'r' => 'member']);

    // S01/H01 — public discovery (anonymous)
    [$c, $j] = req('GET', '/api/sharaf/workgroups');
    check('H01 public workgroups list 200 and contains test workgroup', $c === 200 && is_array($j['data'] ?? null) && in_array($wgId, array_column($j['data'], 'id'), true), "status={$c}");

    [$c, $j] = req('GET', "/api/sharaf/workgroups/{$wgId}");
    check('H02 workgroup detail 200', $c === 200 && (int) ($j['data']['id'] ?? 0) === $wgId, "status={$c}");
    [$c] = req('GET', '/api/sharaf/workgroups/999999999');
    check('H02b missing workgroup 404', $c === 404, "status={$c}");

    [$c] = req('POST', "/api/sharaf/workgroups/{$wgId}/apply", null, ['message' => 'hello']);
    check('H03 apply without auth 401', $c === 401, "status={$c}");

    // S03 — application submission
    [$c, $j] = req('POST', "/api/sharaf/workgroups/{$wgId}/apply", $tok['applicant1'], ['message' => 'درخواست عضویت']);
    $appId = (int) ($j['data']['id'] ?? 0);
    check('H04 apply as user 201', $c === 201 && $appId > 0, "status={$c} body=" . substr(json_encode($j, JSON_UNESCAPED_UNICODE), 0, 200));
    [$c] = req('POST', "/api/sharaf/workgroups/{$wgId}/apply", $tok['applicant1'], ['message' => 'duplicate']);
    check('H05 duplicate pending application 409', $c === 409, "status={$c}");

    $stmt = $pdo->prepare('SELECT status FROM sharaf_workgroup_applications WHERE id = :id');
    $stmt->execute(['id' => $appId]);
    check('H04b DB pending application row', $stmt->fetchColumn() === 'pending');

    [$c, $j] = req('GET', '/api/sharaf/workgroups/applications/my', $tok['applicant1']);
    check('H06 my applications 200 contains own app', $c === 200 && in_array($appId, array_column($j['data'] ?? [], 'id'), true), "status={$c}");

    [$c] = req('GET', "/api/sharaf/workgroups/applications/{$appId}", $tok['outsider']);
    check('H07 application detail outsider denied (403/404)', in_array($c, [403, 404], true), "status={$c}");

    [$c] = req('GET', "/api/sharaf/workgroups/{$wgId}/applications", $tok['member']);
    check('H08 applications list non-manager member 403', $c === 403, "status={$c}");

    // S04 — lead approval
    [$c, $j] = req('POST', "/api/sharaf/workgroups/applications/{$appId}/approve", $tok['lead']);
    check('H09 lead approves application 200', $c === 200, "status={$c} body=" . substr(json_encode($j, JSON_UNESCAPED_UNICODE), 0, 200));
    $mStmt = $pdo->prepare('SELECT status, role FROM sharaf_workgroup_members WHERE workgroup_id = :w AND user_id = :u');
    $mStmt->execute(['w' => $wgId, 'u' => $users['applicant1']['id']]);
    $mRow = $mStmt->fetch(PDO::FETCH_ASSOC);
    check('H09b applicant1 active membership created', ($mRow['status'] ?? '') === 'active', json_encode($mRow));
    [$c] = req('POST', "/api/sharaf/workgroups/applications/{$appId}/approve", $tok['lead']);
    check('H09c repeat approve 409', $c === 409, "status={$c}");

    // S05 — invitation creation
    [$c, $j] = req('POST', "/api/sharaf/workgroups/{$wgId}/invitations", $tok['lead'], ['target_user_id' => $users['applicant2']['id'], 'target_role' => 'member', 'message' => 'دعوت', 'expires_in_days' => 7]);
    $invId = (int) ($j['data']['id'] ?? 0);
    check('H10 lead creates invitation 201', $c === 201 && $invId > 0, "status={$c} body=" . substr(json_encode($j, JSON_UNESCAPED_UNICODE), 0, 200));
    [$c] = req('POST', "/api/sharaf/workgroups/{$wgId}/invitations", $tok['lead'], ['target_user_id' => $users['applicant2']['id']]);
    check('H10b duplicate pending invitation 409', $c === 409, "status={$c}");
    [$c] = req('POST', "/api/sharaf/workgroups/{$wgId}/invitations", $tok['member'], ['target_user_id' => $users['outsider']['id']]);
    check('H10c member cannot create invitation 403', $c === 403, "status={$c}");

    // S06 — invitation acceptance
    [$c, $j] = req('GET', '/api/sharaf/workgroups/invitations/my', $tok['applicant2']);
    check('H11 target sees own invitation 200', $c === 200 && in_array($invId, array_column($j['data'] ?? [], 'id'), true), "status={$c}");
    [$c, $j] = req('POST', "/api/sharaf/workgroups/invitations/{$invId}/accept", $tok['applicant2']);
    check('H12 target accepts invitation 200', $c === 200, "status={$c} body=" . substr(json_encode($j, JSON_UNESCAPED_UNICODE), 0, 200));
    [$c] = req('POST', "/api/sharaf/workgroups/invitations/{$invId}/accept", $tok['applicant2']);
    check('H13 repeat accept 409', $c === 409, "status={$c}");
    $stmt = $pdo->prepare('SELECT status FROM sharaf_workgroup_invitations WHERE id = :id');
    $stmt->execute(['id' => $invId]);
    check('H13b invitation status accepted', $stmt->fetchColumn() === 'accepted');
    $stmt = $pdo->prepare('SELECT COUNT(*) FROM sharaf_workgroup_members WHERE workgroup_id = :w AND user_id = :u AND status = "active"');
    $stmt->execute(['w' => $wgId, 'u' => $users['applicant2']['id']]);
    check('H12b single active membership row for accepted target', (int) $stmt->fetchColumn() === 1);

    // H10d — invitation negatives on expired invitation
    $pdo->prepare("UPDATE sharaf_workgroup_invitations SET status = 'pending' WHERE id = :id")->execute(['id' => $invId]);
    // (not used further; restore accepted for state consistency)
    $pdo->prepare("UPDATE sharaf_workgroup_invitations SET status = 'accepted' WHERE id = :id")->execute(['id' => $invId]);

    // S07 — member role change
    $globalBefore = $pdo->query('SELECT role_id FROM sharaf_users WHERE id = ' . (int) $users['applicant1']['id'])->fetchColumn();
    [$c, $j] = req('PUT', "/api/sharaf/workgroups/{$wgId}/members/{$users['applicant1']['id']}/role", $tok['lead'], ['role' => 'reviewer']);
    check('H14 lead changes member role to reviewer 200', $c === 200, "status={$c} body=" . substr(json_encode($j, JSON_UNESCAPED_UNICODE), 0, 200));
    $stmt = $pdo->prepare('SELECT role FROM sharaf_workgroup_members WHERE workgroup_id = :w AND user_id = :u AND status = "active"');
    $stmt->execute(['w' => $wgId, 'u' => $users['applicant1']['id']]);
    $globalAfter = $pdo->query('SELECT role_id FROM sharaf_users WHERE id = ' . (int) $users['applicant1']['id'])->fetchColumn();
    check('H14b workgroup role updated and global role unchanged', $stmt->fetchColumn() === 'reviewer' && $globalBefore === $globalAfter);
    [$c] = req('PUT', "/api/sharaf/workgroups/{$wgId}/members/{$users['applicant1']['id']}/role", $tok['lead'], ['role' => 'lead']);
    check('H14c cannot assign lead via role change 422', $c === 422, "status={$c}");

    // S08 — leadership transfer
    [$c, $j] = req('POST', "/api/sharaf/workgroups/{$wgId}/transfer-leadership", $tok['lead'], ['target_user_id' => $users['applicant1']['id']]);
    check('H15 leadership transfer 200', $c === 200, "status={$c} body=" . substr(json_encode($j, JSON_UNESCAPED_UNICODE), 0, 200));
    $stmt = $pdo->prepare('SELECT lead_user_id FROM sharaf_workgroups WHERE id = :id');
    $stmt->execute(['id' => $wgId]);
    $leadIdNow = (int) $stmt->fetchColumn();
    $leads = $pdo->query("SELECT user_id FROM sharaf_workgroup_members WHERE workgroup_id = {$wgId} AND status='active' AND role='lead'")->fetchAll(PDO::FETCH_COLUMN);
    check('H15b lead_user_id and single active lead updated', $leadIdNow === $users['applicant1']['id'] && count($leads) === 1 && (int) $leads[0] === $users['applicant1']['id']);
    $oldLeadTok = $tok['lead'];
    $tok['newlead'] = tokenFor(['id' => $users['applicant1']['id'], 'role_id' => $users['applicant1']['role_id']]);

    // S09 — suspend / restore
    [$c, $j] = req('POST', "/api/sharaf/workgroups/{$wgId}/members/{$users['member']['id']}/suspend", $tok['newlead'], ['reason' => 'تست']);
    check('H16 suspend member 200', $c === 200, "status={$c} body=" . substr(json_encode($j, JSON_UNESCAPED_UNICODE), 0, 200));
    $stmt = $pdo->prepare('SELECT status FROM sharaf_workgroup_members WHERE workgroup_id = :w AND user_id = :u');
    $stmt->execute(['w' => $wgId, 'u' => $users['member']['id']]);
    check('H16b membership suspended', $stmt->fetchColumn() === 'suspended');
    [$c] = req('POST', "/api/sharaf/workgroups/{$wgId}/members/{$users['member']['id']}/restore", $tok['newlead']);
    check('H17 restore member 200', $c === 200, "status={$c}");
    [$c] = req('POST', "/api/sharaf/workgroups/{$wgId}/members/{$users['applicant1']['id']}/suspend", $tok['newlead'], ['reason' => 'x']);
    check('H17b owner/self suspend blocked (403/409)', in_array($c, [403, 409], true), "status={$c}");

    // H26 — stats endpoint
    [$c, $j] = req('GET', "/api/sharaf/workgroups/{$wgId}/stats", $tok['newlead']);
    check('H26 lead sees stats 200 with expected keys', $c === 200 && isset($j['data']['activeCount'], $j['data']['memberCount'], $j['data']['pendingApplications'], $j['data']['pendingInvitations']), "status={$c} body=" . substr(json_encode($j, JSON_UNESCAPED_UNICODE), 0, 200));
    [$c] = req('GET', "/api/sharaf/workgroups/{$wgId}/stats", $tok['member']);
    check('H26b member non-manager stats 403', $c === 403, "status={$c}");
    [$c] = req('GET', "/api/sharaf/workgroups/999999999/stats", $tok['newlead']);
    check('H26c missing workgroup stats 404', $c === 404, "status={$c}");
    [$c] = req('GET', "/api/sharaf/workgroups/{$wgId}/stats", null);
    check('H26d anonymous stats 401', $c === 401, "status={$c}");

    // S10 — archive / reactivate
    [$c, $j] = req('POST', "/api/sharaf/workgroups/{$wgId}/archive", $tok['newlead']);
    check('H18 archive 200', $c === 200, "status={$c}");
    [$c, $j] = req('GET', '/api/sharaf/workgroups');
    check('H18b archived workgroup hidden from public list', $c === 200 && !in_array($wgId, array_column($j['data'] ?? [], 'id'), true));
    [$c] = req('POST', "/api/sharaf/workgroups/{$wgId}/apply", $tok['outsider'], ['message' => 'late']);
    check('H18c apply to archived workgroup 422', $c === 422, "status={$c}");
    [$c, $j] = req('POST', "/api/sharaf/workgroups/{$wgId}/reactivate", $tok['newlead']);
    check('H19 reactivate 200', $c === 200, "status={$c}");

    // S11 — activity
    [$c, $j] = req('GET', "/api/sharaf/workgroups/{$wgId}/activity?limit=100", $tok['member']);
    $events = is_array($j['data'] ?? null) ? array_column($j['data'], 'event_type') : [];
    check('H20 activity log 200 and contains lifecycle events', $c === 200 && in_array('invitation_accepted', $events, true) && in_array('leadership_transferred', $events, true) && in_array('workgroup_archived', $events, true), "status={$c} events=" . implode(',', array_unique($events)));
    [$c] = req('GET', "/api/sharaf/workgroups/{$wgId}/activity", $tok['outsider']);
    check('H20b outsider activity 403', $c === 403, "status={$c}");
    [$c] = req('GET', "/api/sharaf/workgroups/{$wgId}/activity", null);
    check('H20c anonymous activity 401', $c === 401, "status={$c}");

    // S13 — SEC-01 global role escalation negatives
    [$c, $j] = req('GET', '/api/sharaf/admin/users', $tok['leadglobal']);
    check('H21 workgroup_lead global user list 403', $c === 403, "status={$c}");
    $targetBefore = $pdo->query('SELECT role_id FROM sharaf_users WHERE id = ' . (int) $users['member']['id'])->fetchColumn();
    [$c, $j] = req('POST', '/api/sharaf/admin/users/role', $tok['leadglobal'], ['user_id' => $users['member']['id'], 'role_id' => 'workgroup_lead']);
    $targetAfter = $pdo->query('SELECT role_id FROM sharaf_users WHERE id = ' . (int) $users['member']['id'])->fetchColumn();
    check('H22 workgroup_lead global role change 403 and DB unchanged', $c === 403 && $targetBefore === $targetAfter, "status={$c}");
    [$c] = req('GET', '/api/sharaf/admin/users', null);
    check('H23 anonymous admin users 401', $c === 401, "status={$c}");
    [$c] = req('POST', '/api/sharaf/admin/users/role', $tok['newlead'], ['user_id' => $users['member']['id'], 'role_id' => 'student']);
    check('H23b workgroup lead (non-global-admin) role change 403', $c === 403, "status={$c}");

    // H24/H25 — legacy invitation validation (SEC-02) on disposable DB
    $insInv = $pdo->prepare(
        'INSERT INTO sharaf_invitations (issue_id, target_role_id, title_fa, task_description_fa, required_skills, status, expires_at, created_at)
         VALUES (:i, :r, "دعوت تست", "توضیح", "مهارت", "open", :e, NOW())'
    );
    $past = date('Y-m-d H:i:s', time() - 3600);
    $future = date('Y-m-d H:i:s', time() + 3600);
    $insInv->execute(['i' => $issueId, 'r' => 'student', 'e' => $past]);
    $expiredInvId = (int) $pdo->lastInsertId();
    $legacyInvIds[] = $expiredInvId;
    [$c, $j] = req('POST', "/api/sharaf/invitations/{$expiredInvId}/respond", $tok['applicant1'], ['action' => 'accept']);
    check('H24 expired legacy invitation 410', $c === 410, "status={$c} body=" . substr(json_encode($j, JSON_UNESCAPED_UNICODE), 0, 200));

    $insInv->execute(['i' => $issueId, 'r' => 'student', 'e' => $future]);
    $validInvId = (int) $pdo->lastInsertId();
    $legacyInvIds[] = $validInvId;
    $scoreBefore = (int) $pdo->query('SELECT impact_score FROM sharaf_users WHERE id = ' . (int) $users['applicant1']['id'])->fetchColumn();
    [$c, $j] = req('POST', "/api/sharaf/invitations/{$validInvId}/respond", $tok['applicant1'], ['action' => 'accept']);
    check('H25 valid legacy invitation accept 200', $c === 200, "status={$c} body=" . substr(json_encode($j, JSON_UNESCAPED_UNICODE), 0, 200));
    [$c] = req('POST', "/api/sharaf/invitations/{$validInvId}/respond", $tok['applicant1'], ['action' => 'accept']);
    check('H25b duplicate accept 409', $c === 409, "status={$c}");
    $scoreAfter = (int) $pdo->query('SELECT impact_score FROM sharaf_users WHERE id = ' . (int) $users['applicant1']['id'])->fetchColumn();
    check('H25c impact points awarded exactly once', $scoreAfter === $scoreBefore + 10, "before={$scoreBefore} after={$scoreAfter}");

    [$c, $j, $raw] = req('POST', "/api/sharaf/invitations/{$validInvId}/respond", $tok['applicant1'], ['action' => 'invalid_action']);
    check('H28 invalid action 422 and no SQL text leaked', $c === 422 && !preg_match('/SQLSTATE|Stack trace|SELECT |INSERT /i', $raw), "status={$c}");

    // H30 — concurrent workgroup invitation acceptance (two parallel accepts)
    $insInv2 = $pdo->prepare(
        'INSERT INTO sharaf_workgroup_invitations (workgroup_id, inviter_user_id, target_user_id, target_role, message, status, expires_at)
         VALUES (:w, :inv, :t, "member", "concurrency", "pending", :e)'
    );
    $insInv2->execute(['w' => $wgId, 'inv' => $users['applicant1']['id'], 't' => $users['outsider']['id'], 'e' => $future]);
    $concInvId = (int) $pdo->lastInsertId();
    $insInv2->execute(['w' => $wgId, 'inv' => $users['applicant1']['id'], 't' => $users['member']['id'], 'e' => $future]);
    $concInvId2 = (int) $pdo->lastInsertId();
    // member already active -> accept should 409; use second fresh user? reuse outsider for concurrent accept only
    $pdo->prepare('DELETE FROM sharaf_workgroup_invitations WHERE id = :id')->execute(['id' => $concInvId2]);

    $mh = curl_multi_init();
    $handles = [];
    for ($i = 0; $i < 2; $i++) {
        $ch = curl_init($base . "/api/sharaf/workgroups/invitations/{$concInvId}/accept");
        curl_setopt_array($ch, [
            CURLOPT_POST => true,
            CURLOPT_RETURNTRANSFER => true,
            CURLOPT_HTTPHEADER => ['Content-Type: application/json', 'Authorization: Bearer ' . $tok['outsider']],
            CURLOPT_POSTFIELDS => '{}',
            CURLOPT_TIMEOUT => 20,
        ]);
        curl_multi_add_handle($mh, $ch);
        $handles[] = $ch;
    }
    do { curl_multi_exec($mh, $running); usleep(50000); } while ($running > 0);
    $codes = [];
    foreach ($handles as $ch) { $codes[] = (int) curl_getinfo($ch, CURLINFO_HTTP_CODE); curl_multi_remove_handle($mh, $ch); curl_close($ch); }
    curl_multi_close($mh);
    sort($codes);
    $stmt = $pdo->prepare('SELECT COUNT(*) FROM sharaf_workgroup_members WHERE workgroup_id = :w AND user_id = :u AND status = "active"');
    $stmt->execute(['w' => $wgId, 'u' => $users['outsider']['id']]);
    $activeCount = (int) $stmt->fetchColumn();
    check('H30 concurrent accept: one 200 one 409, single active membership', $codes === [200, 409] && $activeCount === 1, 'codes=' . implode(',', $codes) . " active={$activeCount}");

    // H31 — cross-workgroup isolation: admin global check & member cannot see manage endpoints
    [$c] = req('GET', "/api/sharaf/workgroups/{$wgId}/members", $tok['outsider']);
    // outsider is now an active member from H30, so should be allowed; check non-member leadglobal
    [$c2] = req('GET', "/api/sharaf/workgroups/{$wgId}/members", $tok['leadglobal']);
    check('H31 non-member active list 403; member list allowed', $c === 200 && $c2 === 403, "member={$c} outsider={$c2}");

} catch (Throwable $e) {
    check('UNEXPECTED_EXCEPTION', false, $e->getMessage());
} finally {
    foreach ($legacyInvIds as $id) {
        try { $pdo->prepare('DELETE FROM sharaf_invitations WHERE id = :id')->execute(['id' => $id]); } catch (Throwable) {}
    }
    if ($wgId > 0) {
        try {
            $pdo->prepare('DELETE FROM sharaf_workgroup_activity_log WHERE workgroup_id = :w')->execute(['w' => $wgId]);
            $pdo->prepare('DELETE FROM sharaf_workgroup_invitations WHERE workgroup_id = :w')->execute(['w' => $wgId]);
            $pdo->prepare('DELETE FROM sharaf_workgroup_applications WHERE workgroup_id = :w')->execute(['w' => $wgId]);
            $pdo->prepare('DELETE FROM sharaf_workgroup_members WHERE workgroup_id = :w')->execute(['w' => $wgId]);
            $pdo->prepare('DELETE FROM sharaf_workgroups WHERE id = :id')->execute(['id' => $wgId]);
        } catch (Throwable) {}
    }
    try { $pdo->prepare('DELETE FROM sharaf_collaborations WHERE issue_id = :i')->execute(['i' => $issueId]); } catch (Throwable) {}
    try { $pdo->prepare('DELETE FROM sharaf_issues WHERE id = :id')->execute(['id' => $issueId]); } catch (Throwable) {}
    foreach ($userIds as $uid) {
        try { $pdo->prepare('DELETE FROM sharaf_users WHERE id = :id')->execute(['id' => $uid]); } catch (Throwable) {}
    }
}

foreach ($lines as $l) { echo $l . "\n"; }
echo "\nSummary: {$passed} passed, {$failed} failed. DB={$dbName}\n";
exit($failed > 0 ? 1 : 0);
