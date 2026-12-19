#!/usr/bin/env bash
set -euo pipefail

DB="parlink_ui_acceptance_20261219"
BACKUP="/var/backups/parlinkapp/parlink_daily_20261219_110856Z.sql.gz"
STAGE="/tmp/parlink_ui_stage"
DOCROOT="${STAGE}/xampp/htdocs"
BACKEND="${DOCROOT}/parlink_backend"

if [ "$DB" = "parlink" ] || [ "$DB" = "parlinkapp_wp" ]; then echo "Refusing $DB"; exit 1; fi

echo "--- restore disposable UI DB ---"
mysql -e "DROP DATABASE IF EXISTS \`${DB}\`; CREATE DATABASE \`${DB}\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
zcat "$BACKUP" | mysql "$DB"
mysql -e "GRANT ALL PRIVILEGES ON \`${DB}\`.* TO 'parlink_user'@'localhost'; FLUSH PRIVILEGES;"
mysql -N -e "SELECT CONCAT('tables=', COUNT(*)) FROM information_schema.tables WHERE table_schema='${DB}';"

echo "--- extract staging code ---"
rm -rf "$STAGE"
mkdir -p "$STAGE"
tar -xf /tmp/parlink_ui_code.tar.gz -C "$STAGE"
cp /tmp/ui_stage_router.php "${STAGE}/router.php"

echo "--- staging config ---"
umask 077
TEST_DB="$DB" STAGE_BACKEND="$BACKEND" php /tmp/make_stage_config.php

echo "--- set staging-only admin password ---"
cd "$BACKEND"
php tools/ensure_admin_password.php admin 'StageAccept2026!' 2>&1

echo "--- start staging server ---"
pkill -f "php -S 127.0.0.1:8899" 2>/dev/null || true
nohup php -S 127.0.0.1:8899 -t "$DOCROOT" "${STAGE}/router.php" > /tmp/parlink_ui_server.log 2>&1 &
sleep 2
echo "health=$(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:8899/parlink_backend/api/sharaf/workgroups)"
echo "admin=$(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:8899/admin/)"
echo "admin_js=$(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:8899/admin/js/modules/sharaf-workgroups.js)"
echo "UI_STAGE_READY db=${DB}"
