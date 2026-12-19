#!/usr/bin/env bash
set -euo pipefail

echo "=== LIVE PROBES ==="
probe() {
  local path="$1"
  local code
  code=$(curl -s -o /tmp/resp_body.txt -w "%{http_code}" "https://parlinkapp.ir/${path}")
  echo "GET /${path} -> ${code}"
}
for u in \
  parlink_backend/api/sharaf/workgroups \
  parlink_backend/api/sharaf/workgroups/1 \
  parlink_backend/api/sharaf/workgroups/applications/my \
  parlink_backend/api/sharaf/workgroups/invitations/my \
  parlink_backend/api/sharaf/workgroups/1/members \
  parlink_backend/api/sharaf/workgroups/1/activity \
  parlink_backend/api/sharaf/workgroups/1/stats \
  parlink_backend/api/sharaf/issues \
  parlink_backend/api/sharaf/admin/users \
  admin/ \
  admin/js/modules/sharaf-workgroups.js; do
  probe "$u"
done

echo "--- workgroups list body ---"
curl -s https://parlinkapp.ir/parlink_backend/api/sharaf/workgroups | head -c 600
echo

echo "=== ADMIN WIRING ==="
curl -s https://parlinkapp.ir/admin/index.html | grep -o 'sharaf-workgroups[^"]*' | head -3

echo "=== HASHES local HEAD ==="
cd /c/Parlink
for p in \
  xampp/htdocs/parlink_backend/index.php \
  xampp/htdocs/parlink_backend/bootstrap.php \
  xampp/htdocs/parlink_backend/api/sharaf/SharafProfileController.php \
  xampp/htdocs/parlink_backend/api/sharaf/SharafWorkgroupsController.php \
  xampp/htdocs/parlink_backend/services/SharafInvitationService.php \
  xampp/htdocs/parlink_backend/services/SharafWorkgroupManagementService.php \
  xampp/htdocs/admin/index.html \
  xampp/htdocs/admin/js/app.js \
  xampp/htdocs/admin/js/modules/sharaf-workgroups.js; do
  echo "$p $(git show HEAD:$p | sha256sum | cut -d' ' -f1)"
done

echo "=== DEPLOYED LOGS ==="
ssh -o BatchMode=yes root@parlinkapp.ir 'ls -t /var/www/parlinkapp/parlink_backend/storage/logs/*.log 2>/dev/null | head -5; echo "--nginx--"; tail -5 /var/log/nginx/error.log 2>/dev/null; echo "--app-log-tail--"; tail -20 /var/www/parlinkapp/parlink_backend/storage/logs/app.log 2>/dev/null' 2>&1 | tail -40
