# Parlink — Database Migration Plan (P1.1–P1.4)

**Planning date:** 2026-12-19
**Mode:** Read-only plan. No migration was executed. Production is unchanged.
**Production facts re-verified 2026-12-19:** MySQL `8.0.46-ubuntu0.24.04.6`; database `parlink`; 134 tables; `sharaf_workgroups` has 7 rows and pre-P1 columns `id, issue_id, name_fa, lead_name, target_role, status, created_at`; 0 of 4 P1 tables exist; existing `uk_sharaf_wg_*` keys absent; `sharaf_users` 32, `sharaf_roles` 16, `sharaf_issues` 4.
**Reference rehearsal DB still present:** `parlink_rehearsal_p186_20261216_154500Z` with 138 tables and all P1 tables/keys. It is evidence of rehearsal only, not a substitute for a fresh rehearsal against the new pre-migration backup.

---

## 1. Migration Inventory and Dependencies

Scripts live in `xampp/htdocs/parlink_backend/database/` and are run with PHP CLI. Each connects using `config/config.php` merged with `config/config.local.php`, so the active database is whatever that config points to. The scripts have **no `SELECT DATABASE()` guard** and **no transaction** (DDL auto-commits in MySQL). Execution must be controlled by the operator.

| Order | Script | Creates / alters | Depends on | Type | Destructive? |
|---|---|---|---|---|---|
| 1 | `run_sharaf_p1_1_migration.php` | Alters `sharaf_workgroups` (adds `lead_user_id BIGINT UNSIGNED NULL`, `updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP`, index `idx_sharaf_wg_lead`, FK `fk_sharaf_wg_lead` → `sharaf_users(id)` ON DELETE SET NULL). Creates `sharaf_workgroup_members` (unique `uk_sharaf_wg_member (workgroup_id,user_id)`, indexes `idx_wg_mem_user`, `idx_wg_mem_status`, FKs). Creates `sharaf_workgroup_activity_log` (indexes `idx_wg_act_wg_time`, `idx_wg_act_actor`, `idx_wg_act_target`, FKs). | Existing `sharaf_workgroups`, `sharaf_users` | Additive | No |
| 2 | `run_sharaf_p1_2_migration.php` | On `sharaf_workgroup_members`: adds index `idx_wg_mem_wg`, adds virtual generated column `active_user_id BIGINT UNSIGNED AS (CASE WHEN status='active' THEN user_id ELSE NULL END)`, adds unique `uk_sharaf_wg_active_member (workgroup_id, active_user_id)`, **drops unique `uk_sharaf_wg_member`**. Creates `sharaf_workgroup_applications` with virtual generated `pending_user_id` + unique `uk_sharaf_wg_pending_app (workgroup_id, pending_user_id)`, indexes `idx_wga_wg_status`, `idx_wga_user`, FKs to workgroups/users/reviewer. | P1.1 (`sharaf_workgroup_members`) | Additive + one index drop on a table created empty by P1.1 | Drop is non-destructive of rows; on an empty table it is benign. If rows exist with duplicates, unique additions could fail. |
| 3 | `run_sharaf_p1_3_migration.php` | Creates `sharaf_workgroup_invitations` with `target_role ENUM('member','reviewer','observer')`, virtual generated `pending_target_user_id`, unique `uk_sharaf_wg_pending_inv (workgroup_id, pending_target_user_id)`, indexes `idx_wgi_wg_status`, `idx_wgi_target`, `idx_wgi_inviter`, FKs to workgroups/users (inviter, target). | `sharaf_workgroups`, `sharaf_users` | Additive | No |
| 4 | `run_sharaf_p1_4_migration.php` | On `sharaf_workgroup_members`: adds virtual generated column `active_lead_marker TINYINT(1) AS (CASE WHEN status='active' AND role='lead' THEN 1 ELSE NULL END)`, adds unique `uk_sharaf_wg_single_active_lead (workgroup_id, active_lead_marker)`. | P1.1 (members table), ideally after P1.2 | Additive | No |

**Canonical order is mandatory:** P1.1 → P1.2 → P1.3 → P1.4. P1.3 is technically independent of P1.2 but keeps the documented order. P1.4 needs P1.1 and works best after P1.2.

---

## 2. Expected Final State

| Metric | Before | After |
|---|---|---|
| Tables in `parlink` | 134 | **138** |
| New tables | 0 | 4: `sharaf_workgroup_members`, `sharaf_workgroup_applications`, `sharaf_workgroup_invitations`, `sharaf_workgroup_activity_log` |
| Altered table | `sharaf_workgroups` (7 columns) | 9 columns (+`lead_user_id`, `updated_at`) |
| Existing unique key removed | `uk_sharaf_wg_member` on members (nonexistent before; created in P1.1 then dropped in P1.2) | Final members table has `uk_sharaf_wg_active_member` and `uk_sharaf_wg_single_active_lead`, not `uk_sharaf_wg_member` |
| Row data | workgroups 7, users 32, roles 16, issues 4 | Same row counts; no data migration or backfill |
| Existing workgroups leadership | `lead_name` text only | `lead_user_id` NULL for all existing 7 rows until assigned by a workflow |

### 2.1 Generated columns and uniqueness invariants

- `sharaf_workgroup_members.active_user_id` = user id only when `status='active'`, else NULL. Unique `(workgroup_id, active_user_id)` enforces at most one active membership per user per workgroup while allowing historical rows (`left`, `removed`, `suspended`) and preserving history.
- `sharaf_workgroup_members.active_lead_marker` = 1 only when `status='active' AND role='lead'`, else NULL. Unique `(workgroup_id, active_lead_marker)` enforces at most one active lead per workgroup. Note: `sharaf_workgroups.lead_user_id` is the authorization source in current services; the DB constraint guards membership role rows. Verify the service keeps these consistent (transferLeadership updates both, per local code inspection).
- `sharaf_workgroup_applications.pending_user_id` = user id only when `status='pending'`. Unique `(workgroup_id, pending_user_id)` enforces at most one pending application per user per workgroup.
- `sharaf_workgroup_invitations.pending_target_user_id` = target user id only when `status='pending'`. Unique `(workgroup_id, pending_target_user_id)` enforces at most one pending invitation per target per workgroup.
- MySQL 8.0 supports unique indexes on virtual generated columns; rehearsal DB confirms they were created on the same engine version.

---

## 3. Existing Data Compatibility

- All changes to existing objects are additive with NULL/default values; no UPDATE/DELETE on business data in the scripts.
- `fk_sharaf_wg_lead` on existing rows: `lead_user_id` is NULL, so FK passes.
- New tables start empty.
- Existing 7 workgroups have no `lead_user_id` and no `sharaf_workgroup_members` rows. Consequences after deployment:
  - Public listing/detail work for active workgroups.
  - Only global admins (`admin`, `network_secretary`, `coordinator`) can manage these workgroups until membership exists; `assertCanManage` requires global admin or matching `lead_user_id`.
  - `GET .../members` by a non-manager without active membership returns 403; public/anonymous detail still works (active_members_count = 0).
  - To bootstrap leadership: global admin approves a pending application (which creates an active member row) and then calls transfer-leadership to that active member, or invites a user who accepts (creates active member), then transfers. Product decision RQ-03 in deployment manifest.
- Legacy tables `sharaf_invitations`, `sharaf_collaborations`, `sharaf_issues` are not touched by P1 migrations. The SEC-02 code deployment requires `sharaf_invitations` columns used by the local model/service (`expires_at`, `target_role_id`) to exist. **Pre-check required** with `SHOW COLUMNS FROM sharaf_invitations` on the clone (and read-only on production) before deploying REM-002. If any referenced column is absent, STOP: that gap must be resolved before deployment.

---

## 4. Potential Migration Failures and Mitigations

| Failure | Cause | Prevention / handling |
|---|---|---|
| Script targets wrong database | Script reads `config.local.php`, which on production points to `parlink`; no built-in guard | Before each script, run a separate PHP check printing `SELECT DATABASE()` against the same config and confirm the name; record output. For rehearsal, use a staging copy of the backend with its own `config.local.php` pointing to the clone. |
| FK or duplicate-key error on P1.2/P1.3/P1.4 | Existing duplicate rows in new tables (only possible on re-run after data created) | First run on empty tables is safe. If re-running after data exists, check duplicates with the verification queries first. Do not "fix" by deleting rows without backup. |
| P1.2 `DROP INDEX uk_sharaf_wg_member` fails or unintended | Only drops the legacy unique key created in P1.1; does not delete rows | Confirm table exists and rows are 0 at migration time; verify index list before/after. |
| `ALTER TABLE` lock/timeout | Table size is tiny (7 workgroups; new tables empty) | Expected fast; still schedule maintenance window. If lock wait occurs, stop, assess, use backup restore path. |
| Script partially applied | DDL auto-commits per statement; a failure mid-script leaves partial changes | Scripts are idempotent by `INFORMATION_SCHEMA` checks: fix the cause and re-run the same script; it skips existing columns/indexes and continues. Verify after each script rather than only at the end. |
| Column type/length mismatch with code | Code expects `BIGINT UNSIGNED` ids, `DATETIME`, enum values | Rehearsal + backend suites catch mismatch; do not alter code/DDL in production by hand. |
| P1.1 `updated_at` with `ON UPDATE` affects old code? | Old code doesn't reference it | No issue; test smoke after deploy. |
| Migration account lacks DDL | REM-012 least-privilege split | Migrations run as separate migration account (or root) before restricting runtime account; keep separate accounts. |

---

## 5. Mandatory Safety Gates (Every Production Migration)

No production migration may start unless all gates pass and are recorded:

1. **Fresh complete backup immediately before migration**
   - Logical dump of `parlink` (all 138→ actually 134 tables at this point) with consistent snapshot option:
     `mysqldump --single-transaction --routines --triggers --events --hex-blob <db> | gzip > /var/backups/parlinkapp/parlink_full_p1_<UTCstamp>.sql.gz`
     (match the established P1.8.5 dump options if different; verify with existing recovery doc).
   - Store `.sha256` alongside; file mode 600, root owner; keep existing backups untouched.
2. **SHA-256 verification**
   - `sha256sum -c <file>.sha256` must pass; record output.
3. **Archive integrity verification**
   - `gzip -t <file>.sql.gz` must pass; record size and timestamp.
4. **Confirm backup usable**
   - Restore into a fresh isolated DB (name `parlink_restore_p1_<UTCstamp>`), verify 134 tables and row counts (workgroups 7, users 32, roles 16, issues 4), run a simple SELECT on `sharaf_workgroups`. Do not reuse `parlink_restore_p185_*` as proof of the new backup.
5. **Isolated rehearsal against a fresh production clone**
   - Clone the restored DB or restore the new backup to `parlink_rehearsal_p1_<UTCstamp>`; run all four migrations in order with output captured; verify expected schema (138 tables, all keys/columns); optionally run the backend suites on a separate disposable clone. Record output. Do not proceed on any failure.
6. **Target confirmation**
   - Confirm the command will run against `parlink` only; record `SELECT DATABASE()` output before each script.
7. **Data-loss/rollback risk review**
   - This plan marks all four migrations as additive and safe, with the single index drop on a newly created table. If any of the following becomes true, mark deployment as **BLOCKED** and resolve first: pre-existing rows in new tables with duplicates; missing `sharaf_invitations` columns required by SEC-02 code; failed restore test; failed rehearsal; no fresh backup.

---

## 6. Recovery Procedure

Because DDL auto-commits, there is no transactional rollback. Choose one:

- **Partial failure after some scripts:** migrations are idempotent; diagnose, restore from backup only if data or schema is inconsistent, or re-run failed script after fix.
- **Full rollback:**
  1. Stop write traffic to application (maintenance mode / ptrace-free stop of PHP-FPM not required; disable nginx site or route) or accept data loss for writes after backup.
  2. Create a fresh safety dump of the current broken state (for forensics) into the backup directory.
  3. Restore the verified pre-migration backup into a new DB (`parlink_rollback_<stamp>`), verify 134 tables and row counts.
  4. Stop the app, restore that DB into `parlink` using the established recovery procedure (`SHARAF_P1_8_5_RECOVERY_INSTRUCTIONS.md` pattern), verify schema and counts.
  5. Restore pre-deploy application files from the code snapshot (old code works against 134-table DB).
  6. Run live smoke checks and record evidence.
- **Rollback of code only (keep migrated schema):** restore old backend/admin files. Old code ignores new tables/columns; verify old endpoints. This is the preferred first response to a code-level defect because it avoids data loss.

---

## 7. Post-Migration Verification Queries

Run read-only on `parlink` immediately after step 4 and record output:

```sql
-- 1. Table count and new tables
SELECT COUNT(*) AS total_tables
FROM information_schema.tables
WHERE table_schema = 'parlink';

SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'parlink'
  AND table_name LIKE 'sharaf_workgroup%'
ORDER BY table_name;
-- Expect 5 rows (sharaf_workgroups + 4 new tables), total_tables = 138

-- 2. sharaf_workgroups columns
SELECT column_name, column_type, is_nullable, column_default
FROM information_schema.columns
WHERE table_schema = 'parlink' AND table_name = 'sharaf_workgroups'
ORDER BY ordinal_position;
-- Expect id, issue_id, name_fa, lead_name, lead_user_id, target_role, status, created_at, updated_at

-- 3. Generated columns
SELECT table_name, column_name, generation_expression
FROM information_schema.columns
WHERE table_schema = 'parlink'
  AND table_name LIKE 'sharaf_workgroup%'
  AND generation_expression <> '';
-- Expect active_user_id (members), active_lead_marker (members), pending_user_id (applications), pending_target_user_id (invitations)

-- 4. Unique keys and indexes
SELECT table_name, index_name, GROUP_CONCAT(column_name ORDER BY seq_in_index) AS cols, non_unique
FROM information_schema.statistics
WHERE table_schema = 'parlink' AND table_name LIKE 'sharaf_workgroup%'
GROUP BY table_name, index_name, non_unique
ORDER BY table_name, index_name;
-- Expect uk_sharaf_wg_active_member, uk_sharaf_wg_single_active_lead,
--        uk_sharaf_wg_pending_app, uk_sharaf_wg_pending_inv
-- Must NOT show uk_sharaf_wg_member

-- 5. Foreign keys
SELECT table_name, constraint_name, referenced_table_name
FROM information_schema.key_column_usage
WHERE table_schema = 'parlink' AND referenced_table_name IS NOT NULL
  AND table_name LIKE 'sharaf_workgroup%'
ORDER BY table_name, constraint_name;
-- Expect fk_sharaf_wg_lead, fk_sharaf_wgm_wg, fk_sharaf_wgm_user,
--        fk_sharaf_wga_wg, fk_sharaf_wga_user, fk_sharaf_wga_reviewer,
--        fk_sharaf_wgi_wg, fk_sharaf_wgi_inviter, fk_sharaf_wgi_target,
--        fk_sharaf_wgal_wg, fk_sharaf_wgal_actor, fk_sharaf_wgal_target

-- 6. Row counts preserved and new tables empty
SELECT 'sharaf_workgroups' AS t, COUNT(*) AS c FROM sharaf_workgroups
UNION ALL SELECT 'sharaf_users', COUNT(*) FROM sharaf_users
UNION ALL SELECT 'sharaf_roles', COUNT(*) FROM sharaf_roles
UNION ALL SELECT 'sharaf_issues', COUNT(*) FROM sharaf_issues
UNION ALL SELECT 'sharaf_workgroup_members', COUNT(*) FROM sharaf_workgroup_members
UNION ALL SELECT 'sharaf_workgroup_applications', COUNT(*) FROM sharaf_workgroup_applications
UNION ALL SELECT 'sharaf_workgroup_invitations', COUNT(*) FROM sharaf_workgroup_invitations
UNION ALL SELECT 'sharaf_workgroup_activity_log', COUNT(*) FROM sharaf_workgroup_activity_log;
-- Expect 7, 32, 16, 4, 0, 0, 0, 0

-- 7. Existing workgroups unchanged apart from new columns
SELECT id, issue_id, name_fa, lead_name, target_role, status, lead_user_id
FROM sharaf_workgroups ORDER BY id;
-- Expect 7 rows; lead_user_id NULL; name/status/issue_id same as backup restore

-- 8. Idempotency check (optional, on rehearsal only): re-run scripts and confirm no errors/new changes
```

Also verify before deployment (pre-check):

```sql
SHOW COLUMNS FROM sharaf_invitations;  -- confirm expires_at, target_role_id exist for SEC-02 code
SHOW COLUMNS FROM sharaf_collaborations;
```

---

## 8. Migration Blocker Conditions

Mark deployment as BLOCKED if any of these is true:

- Fresh pre-migration backup missing, checksum mismatch, archive test fails, or restore verification fails.
- Isolated rehearsal from the fresh backup fails or does not reach 138 tables/expected keys.
- `sharaf_invitations` lacks columns required by the deployed SEC-02 service/model.
- Any non-empty P1 table has duplicate rows that would violate the new unique keys.
- Production DB version is not MySQL 8.0.x compatible with generated-column unique indexes (currently 8.0.46, acceptable).
- Migration operator cannot confirm target database before execution.
- No maintenance window/write-freeze agreement for the migration pass (recommended due to restore-based rollback losing writes).
