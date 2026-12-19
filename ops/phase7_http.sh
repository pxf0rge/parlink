#!/usr/bin/env bash
set -euo pipefail

STAMP="20261219_105641Z"
BACKUP="/var/backups/parlinkapp/parlink_full_remediation_${STAMP}.sql.gz"
HTTP_DB="parlink_http_rem_${STAMP}"
STAGE_PARENT="/tmp/parlink_stage_d73cc8e"
BACKEND="${STAGE_PARENT}/xampp/htdocs/parlink_backend"
export STAGE_BACKEND="$BACKEND"

echo "=== create fresh disposable HTTP test DB ==="
mysql -e "DROP DATABASE IF EXISTS \`${HTTP_DB}\`; CREATE DATABASE \`${HTTP_DB}\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
zcat "$BACKUP" | mysql "$HTTP_DB"
mysql -e "GRANT ALL PRIVILEGES ON \`${HTTP_DB}\`.* TO 'parlink_user'@'localhost'; FLUSH PRIVILEGES;"
mysql -N -e "SELECT CONCAT('tables=', COUNT(*)) FROM information_schema.tables WHERE table_schema='${HTTP_DB}';"

echo "=== stage config for HTTP DB and run migrations ==="
umask 077
TEST_DB="$HTTP_DB" php /tmp/make_stage_config.php
cd "$BACKEND"
for m in run_sharaf_p1_1_migration.php run_sharaf_p1_2_migration.php run_sharaf_p1_3_migration.php run_sharaf_p1_4_migration.php; do
  php "database/$m" > /dev/null
done
mysql -N -e "SELECT CONCAT('tables_after_migrate=', COUNT(*)) FROM information_schema.tables WHERE table_schema='${HTTP_DB}';"

echo "=== start PHP built-in server on loopback ==="
pkill -f "php -S 127.0.0.1:8899" 2>/dev/null || true
nohup php -S 127.0.0.1:8899 -t "$BACKEND" "$BACKEND/index.php" > /tmp/parlink_http_server.log 2>&1 &
SERVER_PID=$!
sleep 2
echo "server pid=$SERVER_PID"
curl -s -o /dev/null -w "loopback_health=%{http_code}\n" http://127.0.0.1:8899/api/sharaf/workgroups || true

echo "=== run HTTP integration suite ==="
set +e
php /tmp/http_e2e.php http://127.0.0.1:8899 > /tmp/http_e2e_out.txt 2>&1
rc=$?
set -e
cat /tmp/http_e2e_out.txt
echo "HTTP_SUITE_EXIT=${rc}"

echo "=== server log tail ==="
tail -20 /tmp/parlink_http_server.log || true

kill "$SERVER_PID" 2>/dev/null || pkill -f "php -S 127.0.0.1:8899" 2>/dev/null || true
echo "HTTP_PHASE_DONE rc=${rc}"
exit $rc
