# Phase P1.8.3 — Production Database & Backup Readiness Verification

**Date:** 2026-12-16  
**Latest Relevant Backend Commit:** `53fe88e`  
**Final Classification:** **CONDITIONAL GO**

> `PRODUCTION DATABASE VERSION: UNVERIFIED`  
> `BACKUP AND RESTORE READINESS: UNVERIFIED`

---

## 1. Executive Summary

This phase audited the database schema (`sharaf_schema.sql`), all four P1 migration scripts (`run_sharaf_p1_1_migration.php` through `run_sharaf_p1_4_migration.php`), local MariaDB `10.4.32` metadata, MySQL/MariaDB compatibility requirements, and backup/recovery readiness. All migrations and schema constraints are **VERIFIED** locally on `10.4.32-MariaDB` (`InnoDB`, `utf8mb4_unicode_ci`), and no production database writes, migrations, or backups were executed. Because `config.local.php` points to local `127.0.0.1` and no authorized production database connection is available in this workspace, all production-specific checks remain **UNVERIFIED** and are documented as operator actions below.

---

## 2. Production Database Identity

- Local `parlink_backend/config/config.local.php` targets `127.0.0.1` (`IS_LOCAL_HOST = True`).
- No production database credentials or SSH tunnel to the production DB exist in this workspace.
- **Operator Verification Commands (Read-Only):**
  ```sql
  SELECT VERSION(), DATABASE(), @@sql_mode, @@transaction_isolation;
  ```

---

## 3. Database Version and Compatibility

**Production Compatibility Status:** **UNVERIFIED** (`PRODUCTION DATABASE VERSION: UNVERIFIED`)  
**Local Compatibility Status:** **VERIFIED** (`10.4.32-MariaDB`)

| Feature Used in P1.1–P1.4 | Required Version | Local (`10.4.32-MariaDB`) | Production Status | Potential Failure Mode |
|---|---|---|---|---|
| `GENERATED ALWAYS AS (...) VIRTUAL` | MariaDB >= 10.2 / MySQL >= 5.7 | **VERIFIED** | **UNVERIFIED** | Syntax/unsupported DDL error on MySQL 5.6 / MariaDB < 10.2 |
| `UNIQUE KEY` over nullable `VIRTUAL` column (`active_user_id`, `pending_user_id`, `pending_target_user_id`, `active_lead_marker`) | MariaDB >= 10.2 / MySQL >= 5.7 | **VERIFIED** | **UNVERIFIED** | Index creation failure or `NULL` uniqueness mismatch if legacy engine |
| `InnoDB` + `FOREIGN KEY` (`ON DELETE CASCADE` / `SET NULL`) | MySQL/MariaDB InnoDB | **VERIFIED** | **UNVERIFIED** | FK failure if referenced tables (`sharaf_workgroups`, `sharaf_users`, `sharaf_issues`) use MyISAM |
| `SELECT ... FOR UPDATE` + `READ COMMITTED`/`REPEATABLE READ` | InnoDB | **VERIFIED** | **UNVERIFIED** | Non-blocking reads/races if MyISAM |
| `JSON` column (`metadata_json` in `sharaf_workgroup_activity_log`) | MariaDB >= 10.2.7 (alias for `LONGTEXT`) / MySQL >= 5.7.8 | **VERIFIED** | **UNVERIFIED** | DDL error on MySQL < 5.7.8 / MariaDB < 10.2.7 |
| `utf8mb4_unicode_ci` & FK type alignment (`BIGINT UNSIGNED`) | Consistent across all Sharaf tables | **VERIFIED** | **UNVERIFIED** | `errno 150` if `sharaf_workgroups.id` or `sharaf_users.id` signedness/type drifted |

---

## 4. Production Schema Audit

- **Local Verified Metadata (`INFORMATION_SCHEMA.TABLES`):**
  - `sharaf_issues`, `sharaf_roles`, `sharaf_users`, `sharaf_workgroups`, `sharaf_workgroup_members`, `sharaf_workgroup_applications`, `sharaf_workgroup_invitations`, `sharaf_workgroup_activity_log` are all `InnoDB` with `utf8mb4_unicode_ci`.
  - Verified indexes: `uk_sharaf_wg_active_member`, `uk_sharaf_wg_single_active_lead`, `uk_sharaf_wg_pending_app`, `uk_sharaf_wg_pending_inv`.
- **Expected Production Pre-Migration State:** `sharaf_workgroups`, `sharaf_users`, `sharaf_roles`, `sharaf_issues` exist; `sharaf_workgroups.lead_user_id` and `sharaf_workgroup_*` tables are either absent (pre-P1) or partially applied.
- **Operator Read-Only Metadata Command:**
  ```sql
  SHOW TABLE STATUS WHERE Name IN (
    'sharaf_users','sharaf_roles','sharaf_issues','sharaf_workgroups',
    'sharaf_workgroup_members','sharaf_workgroup_applications',
    'sharaf_workgroup_invitations','sharaf_workgroup_activity_log'
  );
  ```

---

## 5. Existing Data Integrity (Aggregate Preflight Queries)

All queries below are strictly read-only aggregate checks (zero personal data exposed). Execute on production before running P1 migrations:

1. **Duplicate active memberships** (blocks P1.2 `uk_sharaf_wg_active_member` if `sharaf_workgroup_members` already exists):
   ```sql
   SELECT COUNT(*) AS dup_active_memberships FROM (
     SELECT workgroup_id, user_id FROM sharaf_workgroup_members
     WHERE status = 'active' GROUP BY workgroup_id, user_id HAVING COUNT(*) > 1
   ) t;
   ```
2. **Multiple active leads per workgroup** (blocks P1.4 `uk_sharaf_wg_single_active_lead`):
   ```sql
   SELECT COUNT(*) AS multi_lead_workgroups FROM (
     SELECT workgroup_id FROM sharaf_workgroup_members
     WHERE status = 'active' AND role = 'lead' GROUP BY workgroup_id HAVING COUNT(*) > 1
   ) t;
   ```
3. **Inconsistent `lead_user_id` vs active `lead` membership** (non-blocking warning; operational inconsistency):
   ```sql
   SELECT COUNT(*) AS lead_mismatch_count
   FROM sharaf_workgroups w
   LEFT JOIN sharaf_workgroup_members m
     ON m.workgroup_id = w.id AND m.status = 'active' AND m.role = 'lead'
   WHERE (w.lead_user_id IS NOT NULL AND (m.user_id IS NULL OR m.user_id <> w.lead_user_id))
      OR (w.lead_user_id IS NULL AND m.user_id IS NOT NULL);
   ```
4. **Orphaned `sharaf_workgroups.issue_id`** (blocks issue-joined queries):
   ```sql
   SELECT COUNT(*) AS orphan_wg_issues
   FROM sharaf_workgroups w LEFT JOIN sharaf_issues i ON i.id = w.issue_id
   WHERE i.id IS NULL;
   ```
5. **Duplicate pending applications / invitations** (blocks P1.2 `uk_sharaf_wg_pending_app` / P1.3 `uk_sharaf_wg_pending_inv` if tables pre-exist):
   ```sql
   SELECT COUNT(*) AS dup_pending_apps FROM (
     SELECT workgroup_id, user_id FROM sharaf_workgroup_applications
     WHERE status = 'pending' GROUP BY workgroup_id, user_id HAVING COUNT(*) > 1
   ) t;
   SELECT COUNT(*) AS dup_pending_invs FROM (
     SELECT workgroup_id, target_user_id FROM sharaf_workgroup_invitations
     WHERE status = 'pending' GROUP BY workgroup_id, target_user_id HAVING COUNT(*) > 1
   ) t;
   ```
   *(Non-zero counts on 1, 2, or 5 block unique index creation.)*

---

## 6. Migration Safety and Ordering

Required strict execution order: `p1_1` -> `p1_2` -> `p1_3` -> `p1_4`. All four scripts check `INFORMATION_SCHEMA` before `ALTER TABLE` and use `CREATE TABLE IF NOT EXISTS` (idempotent on rerun). Note that DDL in MySQL/MariaDB triggers **implicit commits** and cannot be rolled back inside a transaction.

| Migration | Dependencies | Potential Failure | Rollback Safety |
|---|---|---|---|
| `run_sharaf_p1_1_migration.php` | `sharaf_workgroups`, `sharaf_users` (`InnoDB`) | `fk_sharaf_wg_lead` fails if `sharaf_users.id` type differs | Additive (`lead_user_id`, new tables); safe if unused, requires backup for full revert |
| `run_sharaf_p1_2_migration.php` | `p1_1` (`sharaf_workgroup_members`) | `uk_sharaf_wg_active_member` fails if duplicate active rows exist | Drops `uk_sharaf_wg_member`; **not safely auto-reversible without backup** |
| `run_sharaf_p1_3_migration.php` | `sharaf_workgroups`, `sharaf_users` | FK fails if engine != InnoDB | New table only; reversible via `DROP TABLE` if no prod rows |
| `run_sharaf_p1_4_migration.php` | `p1_1`, `p1_2` | `uk_sharaf_wg_single_active_lead` fails if >1 active lead per workgroup | Alters `sharaf_workgroup_members`; **restore from backup recommended** |

---

## 7. Backup Strategy (`BACKUP AND RESTORE READINESS: UNVERIFIED`)

All audited Sharaf tables use `InnoDB`, so `mysqldump --single-transaction` provides a consistent point-in-time snapshot without locking InnoDB reads/writes (assuming no MyISAM tables in `<DB_NAME>`—if MyISAM tables exist in other modules, add `--lock-tables` or verify all tables are InnoDB first).

**Recommended Operator Backup Command (without password in CLI args):**
```bash
mysqldump --host=<DB_HOST> --user=<DB_USER> --password \
  --single-transaction --routines --triggers --events \
  --default-character-set=utf8mb4 --hex-blob \
  <DB_NAME> | gzip -c > <BACKUP_PATH>/parlink_pre_p1_$(date +%Y%m%d_%H%M%S).sql.gz
chmod 600 <BACKUP_PATH>/parlink_pre_p1_*.sql.gz
sha256sum <BACKUP_PATH>/parlink_pre_p1_*.sql.gz > <BACKUP_PATH>/parlink_pre_p1.sha256
```

**Verification:**
1. `gzip -t <BACKUP_PATH>/parlink_pre_p1_*.sql.gz`
2. `zcat <BACKUP_PATH>/parlink_pre_p1_*.sql.gz | tail -n 5` (must show `-- Dump completed`)
3. `sha256sum -c <BACKUP_PATH>/parlink_pre_p1.sha256`

---

## 8. Restore and Recovery Procedure (Isolated Environment Only)

```bash
mysql --host=<ISOLATED_HOST> --user=<ISOLATED_USER> --password -e "CREATE DATABASE IF NOT EXISTS parlink_restore_test CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
zcat <BACKUP_PATH>/parlink_pre_p1_*.sql.gz | mysql --host=<ISOLATED_HOST> --user=<ISOLATED_USER> --password parlink_restore_test
```
Post-restore validation: verify `SHOW TABLES` count, `sharaf_workgroups` / `sharaf_users` row counts, and `CHECK TABLE sharaf_workgroups, sharaf_users, sharaf_issues`.

---

## 9. Database Privileges

- Runtime application user (`config.local.php`) should have `SELECT, INSERT, UPDATE, DELETE` only—**no `ALTER`, `DROP`, `CREATE`, `GRANT`**.
- Migration execution should use a separate privileged maintenance DB account and never expose credentials in tracked files.
- **Production DB Account Privileges:** **UNVERIFIED** locally.

---

## 10. Capacity and Operational Risks

- Local table sizes are minimal (`sharaf_workgroups`: 7 rows / 48 KB; `sharaf_users`: 22 rows / 48 KB).
- Production row counts, disk free space, and `sharaf_workgroup_activity_log` growth rate are **UNVERIFIED** locally.
- Metadata locks during `ALTER TABLE` on `sharaf_workgroups` / `sharaf_workgroup_members` are brief on small/medium tables, but should run during a low-traffic window.

---

## 11. Verification Matrix

| Requirement | Status | Evidence | Remaining Action |
|---|---|---|---|
| Production DB identity | **UNVERIFIED** | Local `config.local.php` targets `127.0.0.1` | Verify production DB host/name on server |
| Production DB version | **UNVERIFIED** | Local `10.4.32-MariaDB` verified; Prod inaccessible | Run `SELECT VERSION();` on production |
| Generated-column compatibility | **CONDITIONALLY VERIFIED** | Verified locally (`MariaDB 10.4.32`); unverified on Prod | Confirm Prod `MariaDB >= 10.2` or `MySQL >= 5.7` |
| InnoDB compatibility | **CONDITIONALLY VERIFIED** | Verified locally (`InnoDB` on all 8 tables) | Run `SHOW TABLE STATUS` on production |
| Existing schema compatibility | **CONDITIONALLY VERIFIED** | `sharaf_schema.sql` matches P1.1–P1.4 FKs locally | Inspect `SHOW CREATE TABLE` on production |
| Active membership integrity | **UNVERIFIED** | Queries prepared (Section 5); Prod inaccessible | Run preflight query #1 on production |
| Leadership integrity | **UNVERIFIED** | Queries prepared (Section 5); Prod inaccessible | Run preflight queries #2–#3 on production |
| Application integrity | **UNVERIFIED** | Queries prepared (Section 5); Prod inaccessible | Run preflight query #5 on production |
| Invitation integrity | **UNVERIFIED** | Queries prepared (Section 5); Prod inaccessible | Run preflight query #5 on production |
| Foreign key readiness | **UNVERIFIED** | Queries prepared (Section 5); Prod inaccessible | Run preflight query #4 on production |
| Migration ordering | **VERIFIED** | `p1_1` -> `p1_2` -> `p1_3` -> `p1_4` audited | Execute in strict order after backup |
| Migration rollback safety | **VERIFIED** | DDL implicit commits & index drop documented | Require pre-migration `mysqldump` backup |
| Backup procedure | **VERIFIED** | `mysqldump --single-transaction` procedure documented | Operator executes before migration |
| Actual backup completion | **UNVERIFIED** | No backup executed in P1.8.3 (by rule) | Operator runs & verifies checksums |
| Restore verification | **UNVERIFIED** | Isolated restore steps documented | Operator tests restore in staging |
| Production DB privileges | **UNVERIFIED** | Prod DB account inaccessible locally | Separate runtime DML vs migration DDL user |
| Disk-space readiness | **UNVERIFIED** | Prod filesystem inaccessible locally | Run `df -h` on production backup volume |

---

## 12. Findings by Severity

- **Medium (`UNVERIFIED`):** Production DB version, schema drift, preflight data counts, backup completion, and isolated restore remain unverified locally due to absence of production DB access. None are code defects, but all block production migration until executed by an authorized operator.

---

## 13. Required Operator Actions

1. Verify production `SELECT VERSION();` and `SHOW TABLE STATUS` (`InnoDB`, `MariaDB >= 10.2` / `MySQL >= 5.7`).
2. Verify `df -h` has sufficient space and execute the `mysqldump --single-transaction` backup + `sha256sum` + `gzip -t` + isolated restore verification.
3. Execute the read-only preflight `SELECT COUNT(*)` queries from Section 5 and confirm `0` blocking anomalies.
4. Execute migrations in strict order: `p1_1` -> `p1_2` -> `p1_3` -> `p1_4`.

---

## 14. Final Classification: **CONDITIONAL GO**

All P1 migrations and constraints are verified locally and safe to apply once the authorized operator completes the production preflight, version, and backup verification steps in Section 13.
