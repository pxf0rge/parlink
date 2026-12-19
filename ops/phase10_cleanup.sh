#!/usr/bin/env bash
set -euo pipefail
DB="parlink_ui_acceptance_20261219"
if [ "$DB" = "parlink" ] || [ "$DB" = "parlinkapp_wp" ]; then echo "Refusing $DB"; exit 1; fi
pkill -f "php -S 127.0.0.1:8899" 2>/dev/null || true
mysql -e "REVOKE ALL PRIVILEGES ON \`${DB}\`.* FROM 'parlink_user'@'localhost';" 2>/dev/null || true
mysql -e "DROP DATABASE IF EXISTS \`${DB}\`; FLUSH PRIVILEGES;"
rm -rf /tmp/parlink_ui_stage /tmp/parlink_ui_code.tar.gz /tmp/parlink_flutter_src.tar \
  /tmp/make_stage_config.php /tmp/ui_stage_router.php /tmp/phase9_ui_stage_setup.sh \
  /tmp/http_e2e.php /tmp/db_invariants.php /tmp/Sharaf*_out.txt /tmp/http_e2e_ui_out*.txt
echo "=== DBs ==="
mysql -N -e "SELECT table_schema, COUNT(*) FROM information_schema.tables WHERE table_schema NOT IN ('information_schema','mysql','performance_schema','sys') GROUP BY table_schema ORDER BY table_schema;"
echo "=== grants ==="
mysql -N -e "SHOW GRANTS FOR 'parlink_user'@'localhost';"
echo "=== prod counts (tables,workgroups,users,members,apps,invites,activity) ==="
mysql -N -e "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema='parlink'; SELECT COUNT(*) FROM parlink.sharaf_workgroups; SELECT COUNT(*) FROM parlink.sharaf_users; SELECT COUNT(*) FROM parlink.sharaf_workgroup_members; SELECT COUNT(*) FROM parlink.sharaf_workgroup_applications; SELECT COUNT(*) FROM parlink.sharaf_workgroup_invitations; SELECT COUNT(*) FROM parlink.sharaf_workgroup_activity_log;"
echo "=== config mtime ==="
stat -c "%n %s %y" /var/www/parlinkapp/parlink_backend/config/config.local.php
echo "=== server process ==="
pgrep -af "php -S 127.0.0.1:8899" || echo no-staging-server
echo "=== backup cron state ==="
date
ls -la /var/log/parlink_backup.log 2>&1 || true
ls -la /var/backups/parlinkapp/parlink_daily_*
