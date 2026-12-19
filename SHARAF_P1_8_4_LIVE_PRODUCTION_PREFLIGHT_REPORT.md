# Phase P1.8.4 — Live Production Preflight Report

**Date:** 2026-12-16  
**Target Host:** `parlinkapp.ir` (`srv5856293126`)  
**Final Classification:** **GO FOR BACKUP PHASE** *(does NOT authorize migrations or deployment)*

---

## 1. Executive Summary

A strictly read-only live preflight inspection was performed via SSH on `parlinkapp.ir` (`srv5856293126`). Production runs **Ubuntu 24.04.4 LTS** and **MySQL 8.0.46-0ubuntu0.24.04.6** (`parlink` database, 134/134 base tables using `InnoDB`, total size `987.03 MB`, `32 GB` free disk space). Production `config.local.php` is properly configured (`app_env = production`, `app_debug = NO`, JWT secret & DB credentials configured, CORS restricted, no localhost URL). None of the 4 new P1 workgroup tables exist yet, `sharaf_workgroups` has 7 rows with `0` orphaned issue references, and `mysqldump --single-transaction` is confirmed safe for all 134 InnoDB tables.

---

## 2. SSH Access and Server Identity (**VERIFIED**)

- **Hostname:** `srv5856293126`
- **OS / Kernel:** `Ubuntu 24.04.4 LTS (Noble Numbat)` / `Linux 6.8.0-149-generic x86_64`
- **SSH Identity:** `uid=0(root)`
- **Server Time:** `Wed Dec 16 16:52:29 +0330 2026`
- **Deployment Path:** `/var/www/parlinkapp/parlink_backend` (`www-data:www-data`)

---

## 3. Production Database Version (**VERIFIED**)

- **Engine & Version:** `MySQL 8.0.46-0ubuntu0.24.04.6` (`DATABASE() = parlink`)
- **Default Storage Engine:** `InnoDB` (134/134 base tables in `parlink` are `InnoDB`)
- **Character Set / Collation:** `utf8mb4` / `utf8mb4_0900_ai_ci` (all Sharaf tables explicitly use `utf8mb4_unicode_ci`)
- **Transaction Isolation:** `REPEATABLE-READ`
- **SQL Mode:** `ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION`
- **Data Directory:** `/var/lib/mysql/`

---

## 4. Production Schema Inspection (**VERIFIED**)

| Table | Exists on Prod | Engine | Approx Rows | Size (KB) | Collation | Notes |
|---|---|---|---|---|---|---|
| `sharaf_issues` | **YES** | `InnoDB` | 4 | 16.0 | `utf8mb4_unicode_ci` | Pre-P1 base table |
| `sharaf_roles` | **YES** | `InnoDB` | 16 | 16.0 | `utf8mb4_unicode_ci` | Pre-P1 base table |
| `sharaf_users` | **YES** | `InnoDB` | 29 | 48.0 | `utf8mb4_unicode_ci` | Pre-P1 base table |
| `sharaf_workgroups` | **YES** | `InnoDB` | 7 | 32.0 | `utf8mb4_unicode_ci` | Has 7 columns (`id, issue_id, name_fa, lead_name, target_role, status, created_at`); missing `lead_user_id`, `updated_at` |
| `sharaf_workgroup_members` | **NO** | — | — | — | — | Will be created by `p1_1` + extended by `p1_2`, `p1_4` |
| `sharaf_workgroup_applications` | **NO** | — | — | — | — | Will be created by `p1_2` |
| `sharaf_workgroup_invitations` | **NO** | — | — | — | — | Will be created by `p1_3` |
| `sharaf_workgroup_activity_log` | **NO** | — | — | — | — | Will be created by `p1_1` |

---

## 5. Data Integrity Preflight (**VERIFIED**)

- `sharaf_workgroups` total rows: **7**
- Orphaned `sharaf_workgroups.issue_id` (`LEFT JOIN sharaf_issues WHERE i.id IS NULL`): **0** (does not block migration).
- Membership, application, invitation, and activity tables do not yet exist on production (`MISSING_TABLES`), so duplicate/orphan checks on those 4 tables are **NOT APPLICABLE** pre-migration (they will start empty upon creation).

---

## 6. Database Privileges (**VERIFIED**)

- `SHOW GRANTS FOR CURRENT_USER()` for `parlink_user@localhost`:
  - `GRANT USAGE ON *.* TO 'parlink_user'@'localhost'`
  - `GRANT ALL PRIVILEGES ON 'parlink'.* TO 'parlink_user'@'localhost'`
- **Finding (Medium, Non-Blocking):** Runtime DB user `parlink_user` holds `ALL PRIVILEGES` on `parlink.*` (including DDL), so runtime and migration privileges are not separated.

---

## 7. Production Configuration (**VERIFIED** — Booleans Only)

- `config_local_exists`: **YES**
- `app_env`: **production**
- `app_debug`: **NO**
- `jwt_secret_configured`: **YES**
- `db_host_configured`: **YES**
- `db_name_configured`: **YES**
- `db_creds_configured`: **YES**
- `cors_restricted`: **YES**
- `no_localhost_public_url`: **YES**

---

## 8. Disk Space and Capacity (**VERIFIED**)

- **Filesystem (`/`):** `48G` total, `16G` used, **`32G` available** (`33%` used).
- **Backup Directory:** `/var/backups/parlinkapp` exists (`drwx------`, `root:root`).
- **Memory:** `1967 MB` RAM (`1078 MB` available) + `2047 MB` swap (`1529 MB` free).
- **Database Size:** `987.03 MB` total across 134 `InnoDB` tables. Compressed backup estimate: ~150–350 MB (`32G` free is >90x required space).

---

## 9. Backup and Restore Procedure (**UNVERIFIED** Until Executed)

Because 134/134 base tables in `parlink` are `InnoDB`, `mysqldump --single-transaction` is safe and consistent without global table locks.

**Prepared Operator Backup Command (Not Executed):**
```bash
mysqldump --host=<DB_HOST> --user=<DB_USER> --password \
  --single-transaction --routines --triggers --events \
  --default-character-set=utf8mb4 --hex-blob \
  <DB_NAME> | gzip -c > <BACKUP_PATH>/sharaf_p1_pre_migration_$(date +%Y%m%d_%H%M%S).sql.gz
chmod 600 <BACKUP_PATH>/sharaf_p1_pre_migration_*.sql.gz
sha256sum <BACKUP_PATH>/sharaf_p1_pre_migration_*.sql.gz > <BACKUP_PATH>/sharaf_p1_pre_migration.sha256
```
- **Verification:** `gzip -t` + `zcat ... | tail -n 5` (`-- Dump completed`) + `sha256sum -c`.
- **Isolated Restore:** Restore into an isolated temporary database (`parlink_restore_test`), verify `SHOW TABLES` and row counts (`sharaf_workgroups=7`, `sharaf_users=29`, `sharaf_issues=4`).

---

## 10. Migration Compatibility (**VERIFIED** for MySQL 8.0.46)

- **Version Compatibility:** `MySQL 8.0.46` natively supports `GENERATED ALWAYS AS (...) VIRTUAL`, `UNIQUE KEY` on nullable virtual columns, `JSON`, `InnoDB` FKs (`ON DELETE CASCADE`/`SET NULL`), `SELECT ... FOR UPDATE`, and `utf8mb4_unicode_ci`.
- **Execution Order:** `run_sharaf_p1_1_migration.php` -> `p1_2` -> `p1_3` -> `p1_4`.
- **Locking/Downtime:** `sharaf_workgroups` has 7 rows (`32 KB`); metadata locks will complete in milliseconds.
- **Rollback Limitation:** DDL auto-commits; full revert requires restoring from the pre-migration backup.

---

## 11. Findings by Severity

| Severity | Finding | Status | Blocks Backup? |
|---|---|---|---|
| **Medium** | `parlink_user@localhost` has `ALL PRIVILEGES` on `parlink.*` (no runtime/migration separation) | **VERIFIED** | No |
| **Low** | `sharaf_workgroups` (`7` rows) has `lead_name` without `lead_user_id` yet (`p1_1` adds nullable `lead_user_id`) | **VERIFIED** | No |

---

## 12. Remaining Operator Actions

1. Execute the production backup (`mysqldump --single-transaction ...`) in a dedicated backup phase.
2. Verify backup integrity (`gzip -t`, `sha256sum -c`, isolated restore test).
3. Only after verified backup, proceed to authorized deployment & P1.1–P1.4 migration phase.

---

## 13. Final Classification: **GO FOR BACKUP PHASE**

All read-only production server, MySQL `8.0.46`, schema, data preflight, configuration, and disk capacity checks passed. An authorized backup operation can safely proceed as the next separate phase.
