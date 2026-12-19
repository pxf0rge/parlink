#!/usr/bin/env bash
set -euo pipefail

echo "=== views in parlink (privilege sanity) ==="
mysql -N -e "SELECT COUNT(*) FROM information_schema.views WHERE table_schema='parlink';"

echo "=== current grants before change ==="
mysql -N -e "SHOW GRANTS FOR 'parlink_user'@'localhost';"

echo "=== least-privilege runtime grant ==="
mysql <<'SQL'
REVOKE ALL PRIVILEGES ON `parlink`.* FROM 'parlink_user'@'localhost';
GRANT SELECT, INSERT, UPDATE, DELETE ON `parlink`.* TO 'parlink_user'@'localhost';
FLUSH PRIVILEGES;
SQL

echo "=== grants after change ==="
mysql -N -e "SHOW GRANTS FOR 'parlink_user'@'localhost';"

echo "=== install automated backup script ==="
cat > /usr/local/sbin/parlink_backup.sh <<'EOS'
#!/usr/bin/env bash
set -euo pipefail
STAMP=$(date -u +%Y%m%d_%H%M%SZ)
OUT="/var/backups/parlinkapp/parlink_daily_${STAMP}.sql.gz"
umask 077
mysqldump --single-transaction --quick --routines --triggers --events --hex-blob --default-character-set=utf8mb4 parlink | gzip -c > "${OUT}.tmp"
mv "${OUT}.tmp" "$OUT"
chmod 600 "$OUT"
sha256sum "$OUT" > "${OUT}.sha256"
chmod 600 "${OUT}.sha256"
gzip -t "$OUT"
sha256sum -c "${OUT}.sha256" >/dev/null
find /var/backups/parlinkapp -maxdepth 1 -type f -name 'parlink_daily_*.sql.gz*' -mtime +14 -delete
logger -t parlink-backup "parlink daily backup verified: ${OUT}"
echo "$(date -u +%FT%TZ) backup ok ${OUT}"
EOS
chmod 700 /usr/local/sbin/parlink_backup.sh

cat > /etc/cron.d/parlink-backup <<'EOC'
SHELL=/bin/bash
PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
15 2 * * * root /usr/local/sbin/parlink_backup.sh >> /var/log/parlink_backup.log 2>&1
EOC
chmod 644 /etc/cron.d/parlink-backup

echo "=== run automated backup once to prove it ==="
/usr/local/sbin/parlink_backup.sh
ls -l /var/backups/parlinkapp/parlink_daily_* | tail -3
cat /etc/cron.d/parlink-backup

echo "=== live authorization negatives with workgroup_lead token (non-mutating) ==="
php -r '
$b = require "/var/www/parlinkapp/parlink_backend/config/config.php";
$l = require "/var/www/parlinkapp/parlink_backend/config/config.local.php";
$c = array_replace_recursive($b, $l);
$secret = (string) ($c["jwt"]["secret"] ?? "");
if ($secret === "") { fwrite(STDERR, "No jwt secret\n"); exit(1); }
$pdo = new PDO("mysql:host=127.0.0.1;dbname=parlink;charset=utf8mb4", $c["database"]["username"], $c["database"]["password"], [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]);
$row = $pdo->query("SELECT id, role_id FROM sharaf_users WHERE role_id = \"workgroup_lead\" ORDER BY id LIMIT 1")->fetch(PDO::FETCH_ASSOC);
if (!$row) { fwrite(STDERR, "No workgroup_lead user\n"); exit(1); }
require "/var/www/parlinkapp/parlink_backend/utils/Jwt.php";
$payload = ["sub" => (int) $row["id"], "role" => (string) $row["role_id"], "iat" => time(), "exp" => time() + 3600];
$token = \Parlink\Utils\Jwt::encode($payload, $secret);
$results = [];
function callApi(string $method, string $url, string $token, ?string $body = null): array {
    $ch = curl_init($url);
    curl_setopt_array($ch, [
        CURLOPT_CUSTOMREQUEST => $method,
        CURLOPT_RETURNTRANSFER => true,
        CURLOPT_HTTPHEADER => array_merge(["Authorization: Bearer " . $token], $body !== null ? ["Content-Type: application/json"] : []),
    ]);
    if ($body !== null) { curl_setopt($ch, CURLOPT_POSTFIELDS, $body); }
    $resp = curl_exec($ch);
    $code = curl_getinfo($ch, CURLINFO_HTTP_CODE);
    curl_close($ch);
    return [$code, (string) $resp];
}
[$c1, $r1] = callApi("GET", "https://parlinkapp.ir/parlink_backend/api/sharaf/admin/users", $token);
$j1 = json_decode($r1, true);
echo "SEC01_GET_USERS_STATUS={$c1} code=" . ($j1["code"] ?? "?") . "\n";
[$c2, $r2] = callApi("POST", "https://parlinkapp.ir/parlink_backend/api/sharaf/admin/users/role", $token, json_encode(["user_id" => 999999999, "role_id" => "student"]));
$j2 = json_decode($r2, true);
echo "SEC01_PROMOTE_STATUS={$c2} code=" . ($j2["code"] ?? "?") . "\n";
[$c3, $r3] = callApi("GET", "https://parlinkapp.ir/parlink_backend/api/sharaf/workgroups/1/stats", $token);
$j3 = json_decode($r3, true);
echo "STATS_NONMANAGER_STATUS={$c3} code=" . ($j3["code"] ?? "?") . "\n";
$roleBefore = $pdo->query("SELECT role_id FROM sharaf_users WHERE id = " . (int) $row["id"])->fetchColumn();
echo "TOKEN_ROLE_UNCHANGED=" . ($roleBefore === "workgroup_lead" ? "yes" : "no") . "\n";
'

echo "=== app smoke after privilege reduction ==="
for u in parlink_backend/api/sharaf/workgroups parlink_backend/api/sharaf/issues admin/; do
  code=$(curl -s -o /dev/null -w "%{http_code}" "https://parlinkapp.ir/${u}")
  echo "SMOKE /${u} -> ${code}"
done
echo "HARDENING_DONE"
