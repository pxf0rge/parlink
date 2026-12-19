#!/usr/bin/env bash
set -euo pipefail

STAMP=$(date -u +%Y%m%d_%H%M%SZ)
OUT="/var/backups/parlinkapp/parlink_full_remediation_${STAMP}.sql.gz"
echo "STAMP=${STAMP}"
echo "OUT=${OUT}"

echo "--- disk space ---"
df -h /var/backups /tmp | cat

echo "--- config keys ---"
php -r '$c = require "/var/www/parlinkapp/parlink_backend/config/config.local.php"; echo "top=" . implode(",", array_keys($c)) . "\n"; if (isset($c["database"]) && is_array($c["database"])) { echo "db_keys=" . implode(",", array_keys($c["database"])) . "\n"; }'

echo "--- mysql dump ---"
umask 077
mysqldump --single-transaction --quick --routines --triggers --events --hex-blob --default-character-set=utf8mb4 parlink | gzip -c > "$OUT"
chmod 600 "$OUT"
sha256sum "$OUT" > "${OUT}.sha256"
chmod 600 "${OUT}.sha256"

echo "--- verify ---"
sha256sum -c "${OUT}.sha256"
gzip -t "$OUT" && echo "GZIP_OK"
ls -l "$OUT" "${OUT}.sha256"

echo "--- header sanity ---"
zcat "$OUT" | head -40 | grep -E "MySQL dump|CREATE DATABASE|USE " || true

echo "DONE ${OUT}"
