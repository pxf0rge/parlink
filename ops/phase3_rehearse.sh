#!/usr/bin/env bash
set -euo pipefail

STAMP="20261219_105641Z"
REHEARSAL_DB="parlink_rehearsal_rem_${STAMP}"
TEST_DB="parlink_test_rem_${STAMP}"
STAGE_PARENT="/tmp/parlink_stage_d73cc8e"
BACKEND="${STAGE_PARENT}/xampp/htdocs/parlink_backend"
export STAGE_BACKEND="$BACKEND"

echo "--- extract staging code ---"
rm -rf "$STAGE_PARENT"
mkdir -p "$STAGE_PARENT"
tar -xzf /tmp/parlink_stage_d73cc8e.tar.gz -C "$STAGE_PARENT"
ls "$BACKEND/api/sharaf/SharafWorkgroupsController.php"

echo "=== MIGRATION REHEARSAL on ${REHEARSAL_DB} ==="
umask 077
TEST_DB="$REHEARSAL_DB" php /tmp/make_stage_config.php
cd "$BACKEND"
php -r 'require "core/Database.php"; $b=require "config/config.php"; $l=require "config/config.local.php"; $c=array_replace_recursive($b,$l); $pdo=\Parlink\Core\Database::connection($c); echo "REHEARSAL CONNECTED: ", $pdo->query("SELECT DATABASE()")->fetchColumn(), " / MySQL ", $pdo->query("SELECT VERSION()")->fetchColumn(), PHP_EOL;'
for m in run_sharaf_p1_1_migration.php run_sharaf_p1_2_migration.php run_sharaf_p1_3_migration.php run_sharaf_p1_4_migration.php; do
  echo "--- running $m ---"
  php "database/$m"
done

echo "--- rehearsal schema verification ---"
cd "$BACKEND"
php -r '
require "core/Database.php";
$b=require "config/config.php"; $l=require "config/config.local.php"; $c=array_replace_recursive($b,$l);
$pdo=\Parlink\Core\Database::connection($c);
$db=$pdo->query("SELECT DATABASE()")->fetchColumn();
echo "DB=", $db, "\n";
echo "tables=", $pdo->query("SELECT COUNT(*) FROM information_schema.tables WHERE table_schema=".$pdo->quote($db))->fetchColumn(), "\n";
$rows=$pdo->query("SELECT table_name FROM information_schema.tables WHERE table_schema=".$pdo->quote($db)." AND table_name LIKE \"sharaf_workgroup%\" ORDER BY table_name")->fetchAll(PDO::FETCH_COLUMN);
echo "workgroup_tables=", implode(",", $rows), "\n";
$keys=$pdo->query("SELECT DISTINCT index_name FROM information_schema.statistics WHERE table_schema=".$pdo->quote($db)." AND index_name LIKE \"uk_sharaf_wg%\" ORDER BY index_name")->fetchAll(PDO::FETCH_COLUMN);
echo "unique_keys=", implode(",", $keys), "\n";
$cols=$pdo->query("SELECT column_name FROM information_schema.columns WHERE table_schema=".$pdo->quote($db)." AND table_name=\"sharaf_workgroups\" ORDER BY ordinal_position")->fetchAll(PDO::FETCH_COLUMN);
echo "wg_columns=", implode(",", $cols), "\n";
foreach (["sharaf_workgroups","sharaf_users","sharaf_roles","sharaf_issues","sharaf_workgroup_members","sharaf_workgroup_applications","sharaf_workgroup_invitations","sharaf_workgroup_activity_log"] as $t) {
  echo "count_", $t, "=", $pdo->query("SELECT COUNT(*) FROM `$t`")->fetchColumn(), "\n";
}
'

echo "--- idempotency re-run ---"
for m in run_sharaf_p1_1_migration.php run_sharaf_p1_2_migration.php run_sharaf_p1_3_migration.php run_sharaf_p1_4_migration.php; do
  php "database/$m" > /dev/null
done
echo "IDEMPOTENT_RERUN_OK"

echo "=== BACKEND TEST SUITES on disposable ${TEST_DB} ==="
TEST_DB="$TEST_DB" php /tmp/make_stage_config.php
cd "$BACKEND"
php -r 'require "core/Database.php"; $b=require "config/config.php"; $l=require "config/config.local.php"; $c=array_replace_recursive($b,$l); $pdo=\Parlink\Core\Database::connection($c); $db=$pdo->query("SELECT DATABASE()")->fetchColumn(); echo "TEST CONNECTED: ", $db, " / MySQL ", $pdo->query("SELECT VERSION()")->fetchColumn(), PHP_EOL; if ($db === "parlink") { exit(2); }'

for t in SharafP0SecurityTest SharafP11FoundationTest SharafP12ApplicationTest SharafP13InvitationTest SharafP14ManagementTest SharafP17IntegrationTest; do
  echo "--- $t ---"
  set +e
  php "tests/${t}.php" > "/tmp/${t}_out.txt" 2>&1
  rc=$?
  set -e
  tail -6 "/tmp/${t}_out.txt"
  echo "EXIT_${t}=${rc}"
done
echo "STAGE_DONE"
