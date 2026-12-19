<?php
declare(strict_types=1);

/**
 * Read-only database invariant checks (13 checks).
 * Run from production backend directory or with STAGE_BACKEND set.
 * Never writes to the database.
 */
require_once getenv('STAGE_BACKEND') . '/core/Database.php';

use Parlink\Core\Database;

$backend = getenv('STAGE_BACKEND');
$baseCfg = require $backend . '/config/config.php';
$localCfg = is_file($backend . '/config/config.local.php') ? require $backend . '/config/config.local.php' : [];
$cfg = array_replace_recursive($baseCfg, $localCfg);
$pdo = Database::connection($cfg);
$db = (string) $pdo->query('SELECT DATABASE()')->fetchColumn();
$q = fn (string $sql): string => (string) $pdo->query($sql)->fetchColumn();

$passed = 0; $failed = 0; $out = [];
function inv(string $name, bool $ok, string $detail): void {
    global $passed, $failed, $out;
    if ($ok) { $passed++; $out[] = "[PASS] {$name} ({$detail})"; }
    else { $failed++; $out[] = "[FAIL] {$name} ({$detail})"; }
}
$qdb = $pdo->quote($db);

$tables = (int) $q("SELECT COUNT(*) FROM information_schema.tables WHERE table_schema={$qdb}");
inv('1. Table count is 138', $tables === 138, "tables={$tables} db={$db}");

$newTables = $pdo->query("SELECT table_name FROM information_schema.tables WHERE table_schema={$qdb} AND table_name IN ('sharaf_workgroup_members','sharaf_workgroup_applications','sharaf_workgroup_invitations','sharaf_workgroup_activity_log')")->fetchAll(PDO::FETCH_COLUMN);
inv('2. Four P1 workgroup tables exist', count($newTables) === 4, implode(',', $newTables));

$wgCols = $pdo->query("SELECT column_name FROM information_schema.columns WHERE table_schema={$qdb} AND table_name='sharaf_workgroups' AND column_name IN ('lead_user_id','updated_at')")->fetchAll(PDO::FETCH_COLUMN);
inv('3. sharaf_workgroups has lead_user_id and updated_at', count($wgCols) === 2, implode(',', $wgCols));

$ukNames = $pdo->query("SELECT DISTINCT index_name FROM information_schema.statistics WHERE table_schema={$qdb} AND index_name LIKE 'uk_sharaf_wg%'")->fetchAll(PDO::FETCH_COLUMN);
$expectedUk = ['uk_sharaf_wg_active_member','uk_sharaf_wg_single_active_lead','uk_sharaf_wg_pending_app','uk_sharaf_wg_pending_inv'];
sort($ukNames);
sort($expectedUk);
$legacyGone = count(array_filter($ukNames, fn ($n) => $n === 'uk_sharaf_wg_member')) === 0;
inv('4. Expected unique keys exist; legacy member key removed', $ukNames === $expectedUk && $legacyGone, implode(',', $ukNames));

$gen = $pdo->query("SELECT CONCAT(table_name,'.',column_name) FROM information_schema.columns WHERE table_schema={$qdb} AND table_name LIKE 'sharaf_workgroup%' AND generation_expression <> '' ORDER BY table_name, column_name")->fetchAll(PDO::FETCH_COLUMN);
$expectedGen = ['sharaf_workgroup_applications.pending_user_id','sharaf_workgroup_invitations.pending_target_user_id','sharaf_workgroup_members.active_lead_marker','sharaf_workgroup_members.active_user_id'];
sort($gen);
inv('5. Generated columns present', $gen === $expectedGen, implode(',', $gen));

$fkCount = (int) $q("SELECT COUNT(DISTINCT table_name, constraint_name) FROM information_schema.key_column_usage WHERE table_schema={$qdb} AND referenced_table_name IS NOT NULL AND table_name LIKE 'sharaf_workgroup%'");
inv('6. Workgroup foreign keys present', $fkCount >= 11, "fk_count={$fkCount}");

$dupActive = (int) $q("SELECT COUNT(*) FROM (SELECT workgroup_id, user_id FROM sharaf_workgroup_members WHERE status='active' GROUP BY workgroup_id, user_id HAVING COUNT(*) > 1) t");
inv('7. No duplicate active memberships', $dupActive === 0, "violations={$dupActive}");

$dupLead = (int) $q("SELECT COUNT(*) FROM (SELECT workgroup_id FROM sharaf_workgroup_members WHERE status='active' AND role='lead' GROUP BY workgroup_id HAVING COUNT(*) > 1) t");
inv('8. At most one active lead membership per workgroup', $dupLead === 0, "violations={$dupLead}");

$orphanLead = (int) $q("SELECT COUNT(*) FROM sharaf_workgroups w LEFT JOIN sharaf_users u ON u.id = w.lead_user_id WHERE w.lead_user_id IS NOT NULL AND u.id IS NULL");
inv('9. lead_user_id references an existing user', $orphanLead === 0, "orphans={$orphanLead}");

$dupPendingApps = (int) $q("SELECT COUNT(*) FROM (SELECT workgroup_id, user_id FROM sharaf_workgroup_applications WHERE status='pending' GROUP BY workgroup_id, user_id HAVING COUNT(*) > 1) t");
inv('10. No duplicate pending applications', $dupPendingApps === 0, "violations={$dupPendingApps}");

$dupPendingInv = (int) $q("SELECT COUNT(*) FROM (SELECT workgroup_id, target_user_id FROM sharaf_workgroup_invitations WHERE status='pending' GROUP BY workgroup_id, target_user_id HAVING COUNT(*) > 1) t");
inv('11. No duplicate pending invitations', $dupPendingInv === 0, "violations={$dupPendingInv}");

$orphans = (int) $q("SELECT
  (SELECT COUNT(*) FROM sharaf_workgroup_members m LEFT JOIN sharaf_workgroups w ON w.id=m.workgroup_id LEFT JOIN sharaf_users u ON u.id=m.user_id WHERE w.id IS NULL OR u.id IS NULL)
+ (SELECT COUNT(*) FROM sharaf_workgroup_applications a LEFT JOIN sharaf_workgroups w ON w.id=a.workgroup_id LEFT JOIN sharaf_users u ON u.id=a.user_id WHERE w.id IS NULL OR u.id IS NULL)
+ (SELECT COUNT(*) FROM sharaf_workgroup_invitations i LEFT JOIN sharaf_workgroups w ON w.id=i.workgroup_id LEFT JOIN sharaf_users u ON u.id=i.target_user_id LEFT JOIN sharaf_users iu ON iu.id=i.inviter_user_id WHERE w.id IS NULL OR u.id IS NULL OR iu.id IS NULL)
+ (SELECT COUNT(*) FROM sharaf_workgroup_activity_log l LEFT JOIN sharaf_workgroups w ON w.id=l.workgroup_id WHERE w.id IS NULL)");
inv('12. No orphan rows in P1 child tables', $orphans === 0, "orphans={$orphans}");

$leadMismatch = (int) $q("SELECT COUNT(*) FROM sharaf_workgroups w WHERE w.lead_user_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM sharaf_workgroup_members m WHERE m.workgroup_id = w.id AND m.user_id = w.lead_user_id AND m.status='active' AND m.role='lead')");
inv('13. lead_user_id matches an active lead membership when set', $leadMismatch === 0, "mismatches={$leadMismatch}");

foreach ($out as $line) { echo $line . "\n"; }
echo "\nSummary: {$passed} passed, {$failed} failed. DB={$db}\n";
exit($failed > 0 ? 1 : 0);
