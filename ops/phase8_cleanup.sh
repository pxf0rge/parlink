#!/usr/bin/env bash
set -euo pipefail

echo "=== confirmed backups retained ==="
ls -l /var/backups/parlinkapp/parlink_full_remediation_20261219_105641Z.sql.gz /var/backups/parlinkapp/parlink_daily_20261219_110856Z.sql.gz /var/backups/parlinkapp/code_pre_remediation_20261219_105641Z.tar.gz

DBS=(
  parlink_restore_p185_20261216_133435Z
  parlink_rehearsal_p186_20261216_154500Z
  parlink_restore_rem_20261219_105641Z
  parlink_rehearsal_rem_20261219_105641Z
  parlink_test_rem_20261219_105641Z
  parlink_http_rem_20261219_105641Z
)
for db in "${DBS[@]}"; do
  if [ "$db" = "parlink" ] || [ "$db" = "parlinkapp_wp" ]; then echo "Refusing $db"; exit 1; fi
  echo "--- dropping ${db} ---"
  mysql -e "REVOKE ALL PRIVILEGES ON \`${db}\`.* FROM 'parlink_user'@'localhost';" 2>/dev/null || true
  mysql -e "DROP DATABASE IF EXISTS \`${db}\`;"
done
mysql -e "FLUSH PRIVILEGES;"

echo "=== remaining application databases ==="
mysql -N -e "SELECT table_schema, COUNT(*) FROM information_schema.tables WHERE table_schema NOT IN ('information_schema','mysql','performance_schema','sys') GROUP BY table_schema ORDER BY table_schema;"

echo "=== final grants ==="
mysql -N -e "SHOW GRANTS FOR 'parlink_user'@'localhost';"

echo "=== remove staged copies and temp artifacts ==="
rm -rf /tmp/parlink_stage_d73cc8e /tmp/parlink_deploy_extract /tmp/parlink_stage_d73cc8e.tar.gz /tmp/parlink_deploy_d73cc8e.tar.gz /tmp/parlink_lib_d73cc8e.tar.gz /tmp/parlink_testfix.tar.gz /tmp/make_stage_config.php /tmp/http_e2e.php /tmp/http_e2e_out.txt /tmp/parlink_http_server.log /tmp/SharafP0SecurityTest_out.txt /tmp/SharafP11FoundationTest_out.txt /tmp/SharafP12ApplicationTest_out.txt /tmp/SharafP13InvitationTest_out.txt /tmp/SharafP14ManagementTest_out.txt /tmp/SharafP17IntegrationTest_out.txt /tmp/legacy_collab_out.txt /tmp/db_invariants.php
ls /tmp | grep -i parlink || echo "TEMP_CLEAN"

echo "=== final production schema + smoke ==="
mysql -N -e "SELECT CONCAT('parlink_tables=', COUNT(*)) FROM information_schema.tables WHERE table_schema='parlink';"
mysql -N -e "SELECT CONCAT('workgroups=', COUNT(*)) FROM parlink.sharaf_workgroups;"
mysql -N -e "SELECT CONCAT('users=', COUNT(*)) FROM parlink.sharaf_users;"
for u in parlink_backend/api/sharaf/workgroups parlink_backend/api/sharaf/workgroups/1 parlink_backend/api/sharaf/workgroups/1/stats parlink_backend/api/sharaf/issues admin/ admin/js/modules/sharaf-workgroups.js; do
  code=$(curl -s -o /dev/null -w "%{http_code}" "https://parlinkapp.ir/${u}")
  echo "FINAL_SMOKE /${u} -> ${code}"
done
echo "=== backup cron + log ==="
cat /etc/cron.d/parlink-backup
ls -l /var/log/parlink_backup.log 2>/dev/null || echo "log written only on cron run"
echo "CLEANUP_DONE"
