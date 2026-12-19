#!/usr/bin/env bash
set -euo pipefail

STAMP="20261219_105641Z"
APP="/var/www/parlinkapp"
BACKEND="${APP}/parlink_backend"
ADMIN="${APP}/admin"
EXTRACT="/tmp/parlink_deploy_extract"
TAR="/tmp/parlink_deploy_d73cc8e.tar.gz"

echo "=== 1. code snapshot for rollback ==="
SNAP="/var/backups/parlinkapp/code_pre_remediation_${STAMP}.tar.gz"
tar -czf "$SNAP" --exclude='parlink_backend/uploads' --exclude='parlink_backend/storage/logs' -C "$APP" parlink_backend admin
chmod 600 "$SNAP"
ls -l "$SNAP"

echo "=== 2. extract deploy set ==="
rm -rf "$EXTRACT"
mkdir -p "$EXTRACT"
tar -xzf "$TAR" -C "$EXTRACT"
find "$EXTRACT" -type f | sort

echo "=== 3. install migration scripts only ==="
for f in run_sharaf_p1_1_migration.php run_sharaf_p1_2_migration.php run_sharaf_p1_3_migration.php run_sharaf_p1_4_migration.php; do
  install -o www-data -g www-data -m 644 "$EXTRACT/xampp/htdocs/parlink_backend/database/$f" "$BACKEND/database/$f"
done

echo "=== 4. confirm target DB before migration ==="
cd "$BACKEND"
php -r 'require "core/Database.php"; $b=require "config/config.php"; $l=require "config/config.local.php"; $c=array_replace_recursive($b,$l); $pdo=\Parlink\Core\Database::connection($c); $db=$pdo->query("SELECT DATABASE()")->fetchColumn(); echo "TARGET_DB=", $db, " / MySQL ", $pdo->query("SELECT VERSION()")->fetchColumn(), PHP_EOL; if ($db !== "parlink") { fwrite(STDERR, "Refusing: target is not parlink\n"); exit(3); }'

echo "=== 5. run migrations P1.1 -> P1.4 on parlink ==="
for m in run_sharaf_p1_1_migration.php run_sharaf_p1_2_migration.php run_sharaf_p1_3_migration.php run_sharaf_p1_4_migration.php; do
  echo "--- $m ---"
  php "database/$m"
done

echo "=== 6. verify production schema ==="
php -r '
require "core/Database.php";
$b=require "config/config.php"; $l=require "config/config.local.php"; $c=array_replace_recursive($b,$l);
$pdo=\Parlink\Core\Database::connection($c);
$db=$pdo->query("SELECT DATABASE()")->fetchColumn();
if ($db !== "parlink") { exit(4); }
echo "tables=", $pdo->query("SELECT COUNT(*) FROM information_schema.tables WHERE table_schema=\"parlink\"")->fetchColumn(), "\n";
$rows=$pdo->query("SELECT table_name FROM information_schema.tables WHERE table_schema=\"parlink\" AND table_name LIKE \"sharaf_workgroup%\" ORDER BY table_name")->fetchAll(PDO::FETCH_COLUMN);
echo "workgroup_tables=", implode(",", $rows), "\n";
$keys=$pdo->query("SELECT DISTINCT index_name FROM information_schema.statistics WHERE table_schema=\"parlink\" AND index_name LIKE \"uk_sharaf_wg%\" ORDER BY index_name")->fetchAll(PDO::FETCH_COLUMN);
echo "unique_keys=", implode(",", $keys), "\n";
$cols=$pdo->query("SELECT column_name FROM information_schema.columns WHERE table_schema=\"parlink\" AND table_name=\"sharaf_workgroups\" ORDER BY ordinal_position")->fetchAll(PDO::FETCH_COLUMN);
echo "wg_columns=", implode(",", $cols), "\n";
foreach (["sharaf_workgroups","sharaf_users","sharaf_roles","sharaf_issues","sharaf_workgroup_members","sharaf_workgroup_applications","sharaf_workgroup_invitations","sharaf_workgroup_activity_log"] as $t) {
  echo "count_", $t, "=", $pdo->query("SELECT COUNT(*) FROM `$t`")->fetchColumn(), "\n";
}
'

echo "=== 7. install backend and admin deploy files ==="
while IFS= read -r src; do
  rel="${src#"$EXTRACT/xampp/htdocs/"}"
  dest="${APP}/${rel}"
  install -o www-data -g www-data -m 644 "$src" "$dest"
  echo "installed ${rel}"
done < <(find "$EXTRACT/xampp/htdocs" -type f | sort)

echo "=== 8. syntax check deployed PHP files ==="
for rel in parlink_backend/index.php parlink_backend/bootstrap.php parlink_backend/middleware/SharafAuthMiddleware.php parlink_backend/models/SharafInvitation.php parlink_backend/api/sharaf/SharafProfileController.php parlink_backend/api/sharaf/SharafInvitationsController.php parlink_backend/api/sharaf/SharafWorkgroupsController.php parlink_backend/services/SharafInvitationService.php parlink_backend/services/SharafWorkgroupApplicationService.php parlink_backend/services/SharafWorkgroupInvitationService.php parlink_backend/services/SharafWorkgroupManagementService.php; do
  php -l "${APP}/${rel}"
done

echo "=== 9. deployed file hashes ==="
sha256sum \
  "${BACKEND}/index.php" \
  "${BACKEND}/bootstrap.php" \
  "${BACKEND}/middleware/SharafAuthMiddleware.php" \
  "${BACKEND}/models/SharafInvitation.php" \
  "${BACKEND}/api/sharaf/SharafProfileController.php" \
  "${BACKEND}/api/sharaf/SharafInvitationsController.php" \
  "${BACKEND}/api/sharaf/SharafWorkgroupsController.php" \
  "${BACKEND}/services/SharafInvitationService.php" \
  "${BACKEND}/services/SharafWorkgroupApplicationService.php" \
  "${BACKEND}/services/SharafWorkgroupInvitationService.php" \
  "${BACKEND}/services/SharafWorkgroupManagementService.php" \
  "${ADMIN}/index.html" \
  "${ADMIN}/js/app.js" \
  "${ADMIN}/js/modules/sharaf-workgroups.js"

echo "=== 10. check production config untouched ==="
stat -c '%n %s %y' "${BACKEND}/config/config.local.php"

echo "=== 11. reload php-fpm ==="
systemctl reload php8.3-fpm
systemctl is-active php8.3-fpm

echo "DEPLOY_DONE"
