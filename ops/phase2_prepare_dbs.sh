#!/usr/bin/env bash
set -euo pipefail

STAMP="20261219_105641Z"
BACKUP="/var/backups/parlinkapp/parlink_full_remediation_${STAMP}.sql.gz"
RESTORE_DB="parlink_restore_rem_${STAMP}"
REHEARSAL_DB="parlink_rehearsal_rem_${STAMP}"
TEST_DB="parlink_test_rem_${STAMP}"

for db in "$RESTORE_DB" "$REHEARSAL_DB" "$TEST_DB"; do
  if [ "$db" = "parlink" ]; then echo "Refusing to touch parlink"; exit 1; fi
  mysql -e "DROP DATABASE IF EXISTS \`${db}\`; CREATE DATABASE \`${db}\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
done
echo "Created isolated DBs: $RESTORE_DB $REHEARSAL_DB $TEST_DB"

echo "--- restore backup into restore DB (proof of usability) ---"
zcat "$BACKUP" | mysql "$RESTORE_DB"
echo "--- restore backup into rehearsal DB (fresh clone) ---"
zcat "$BACKUP" | mysql "$REHEARSAL_DB"
echo "--- restore backup into test DB (fresh clone) ---"
zcat "$BACKUP" | mysql "$TEST_DB"

for db in "$RESTORE_DB" "$REHEARSAL_DB" "$TEST_DB"; do
  echo "--- verify $db ---"
  mysql -N -e "SELECT CONCAT('tables=', COUNT(*)) FROM information_schema.tables WHERE table_schema='${db}';"
  mysql -N -e "SELECT CONCAT('workgroups=', COUNT(*)) FROM \`${db}\`.sharaf_workgroups;"
  mysql -N -e "SELECT CONCAT('users=', COUNT(*)) FROM \`${db}\`.sharaf_users;"
  mysql -N -e "SELECT CONCAT('roles=', COUNT(*)) FROM \`${db}\`.sharaf_roles;"
  mysql -N -e "SELECT CONCAT('issues=', COUNT(*)) FROM \`${db}\`.sharaf_issues;"
  mysql -N -e "SELECT CONCAT('columns=', GROUP_CONCAT(column_name ORDER BY ordinal_position)) FROM information_schema.columns WHERE table_schema='${db}' AND table_name='sharaf_workgroups';"
done

echo "--- predeploy check: sharaf_invitations columns relevant to SEC-02 ---"
mysql -N -e "SELECT column_name FROM information_schema.columns WHERE table_schema='parlink' AND table_name='sharaf_invitations' ORDER BY ordinal_position;" | tr "\n" " "; echo
echo "DONE"
