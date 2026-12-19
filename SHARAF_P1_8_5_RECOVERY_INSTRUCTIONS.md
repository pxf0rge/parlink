# Phase P1.8.5 — Verified Backup Recovery Instructions

**Backup Artifact:** `/var/backups/parlinkapp/parlink_full_p185_20261216_133435Z.sql.gz`  
**Checksum File:** `/var/backups/parlinkapp/parlink_full_p185_20261216_133435Z.sql.gz.sha256`  
**SHA-256:** `917705fe34b6bc248e4b9f1b3838ee845f2120cab3bd8ff024f3079f84302411`  
**MySQL Version:** `8.0.46-0ubuntu0.24.04.6` (`utf8mb4`, `InnoDB`)  
**Verified Isolated DB:** `parlink_restore_p185_20261216_133435Z`

> **AUTHORIZATION NOTICE:** Restoring into the live production `parlink` database requires separate explicit operator authorization and maintenance window approval. Never overwrite `parlink` without first stopping write traffic and verifying integrity on an isolated database.

---

## 1. Prerequisites & Required Privileges

- SSH access as authorized administrator (`root` or sudoer with access to `/var/backups/parlinkapp`).
- MySQL privileges: `CREATE`, `ALTER`, `DROP`, `INSERT`, `REFERENCES`, `INDEX` on `<TARGET_DB>` (or local `root` `auth_socket`).
- Sufficient free disk space (`>= 2 GB` free for decompression/InnoDB data files).

---

## 2. Pre-Restore Integrity Verification

```bash
sha256sum -c /var/backups/parlinkapp/parlink_full_p185_20261216_133435Z.sql.gz.sha256
gzip -t /var/backups/parlinkapp/parlink_full_p185_20261216_133435Z.sql.gz
```

---

## 3. Isolated Restore Command Template

```bash
mysql --host=<DB_HOST> --user=<DB_USER> --password -e \
  "CREATE DATABASE IF NOT EXISTS \`<ISOLATED_TARGET_DB>\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"

zcat /var/backups/parlinkapp/parlink_full_p185_20261216_133435Z.sql.gz | \
  mysql --host=<DB_HOST> --user=<DB_USER> --password --default-character-set=utf8mb4 <ISOLATED_TARGET_DB>
```
- **Isolation Guard:** Verify `<ISOLATED_TARGET_DB>` != `parlink` before running. The dump contains `0` `CREATE DATABASE` or `USE` statements, so all objects stay strictly inside `<ISOLATED_TARGET_DB>`.

---

## 4. Production Recovery Procedure (Explicit Authorization Only)

1. Put application into maintenance mode / stop PHP-FPM & cron workers writing to `parlink`.
2. Capture a forensic copy of the current failed state if needed.
3. Restore into a fresh staging/recovery database first, validate, then swap or restore into `parlink` using the verified stream.
4. Re-enable workers and run read-only smoke checks.

---

## 5. Post-Restore Validation Steps

```sql
SELECT COUNT(*) FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA='<TARGET_DB>' AND TABLE_TYPE='BASE TABLE'; -- Expect 134
SELECT COUNT(*) FROM `<TARGET_DB>`.`sharaf_workgroups`; -- Expect 7 (pre-P1 baseline)
SELECT COUNT(*) FROM `<TARGET_DB>`.`sharaf_users`;      -- Expect 32
SELECT COUNT(*) FROM `<TARGET_DB>`.`sharaf_roles`;      -- Expect 16
SELECT COUNT(*) FROM `<TARGET_DB>`.`sharaf_issues`;     -- Expect 4
```
