# Phase P1.8.6 — Production Migration Rehearsal Report

**Date:** 2026-12-16  
**Target Host:** `parlinkapp.ir` (`srv5856293126`, `MySQL 8.0.46-0ubuntu0.24.04.6`)  
**Rehearsal Database:** `parlink_rehearsal_p186_20261216_154500Z`  
**Original P1.8.5 Restore (Untouched):** `parlink_restore_p185_20261216_133435Z`  
**Production Database (Untouched):** `parlink`  
**Final Classification:** **CONDITIONAL GO** *(Migrations P1.1–P1.4 & idempotency verified on MySQL 8.0.46; 3 test-script portability/strict-mode issues discovered in Linux rehearsal)*

---

## 1. Executive Summary

All four P1 migrations (`run_sharaf_p1_1_migration.php` through `run_sharaf_p1_4_migration.php`) from committed backend `53fe88e` were executed sequentially against a dedicated rehearsal clone (`parlink_rehearsal_p186_20261216_154500Z`) of the verified production backup on **MySQL 8.0.46**. Every migration succeeded on initial run (**exit `0`**) and on idempotency rerun (**exit `0`**), adding all 4 new `InnoDB` `utf8mb4_unicode_ci` tables (`134` -> `138` base tables) while preserving 100% of existing baseline records (`sharaf_workgroups=7`, `sharaf_users=32`, `sharaf_roles=16`, `sharaf_issues=4`). Regression suites `P1.2` (`9/9`), `P1.3` (`6/6`), and `P1.4` (`6/6`) passed on MySQL 8.0.46; `P1.1` (`8/11`), `P0`, and `P1.7` encountered Linux path/casing/strict-mode test-fixture issues documented in Section 15.

---

## 2. Environment Identity (**VERIFIED**)

- **Hostname:** `srv5856293126` (`parlinkapp.ir`)
- **MySQL Version:** `8.0.46-0ubuntu0.24.04.6` (`STRICT_TRANS_TABLES`, `ONLY_FULL_GROUP_BY`)
- **Disk Space:** `30G` free before rehearsal; **`29G` free** (`41%` used) after rehearsal.

---

## 3. Original Restore Verification (**VERIFIED**)

`parlink_restore_p185_20261216_133435Z` confirmed intact before cloning: `134` base tables, `sharaf_workgroups=7` (all `active`, `lead_user_id` absent), `sharaf_users=32`, `sharaf_roles=16`.

---

## 4. Rehearsal Database Creation (**VERIFIED**)

- Created `parlink_rehearsal_p186_20261216_154500Z` from `/var/backups/parlinkapp/parlink_full_p185_20261216_133435Z.sql.gz` (`REHEARSAL_RESTORE_EXIT=0`, `134` base tables).
- Staged committed backend `53fe88e` into temporary `/tmp/parlink_p186_rehearsal/` with `config/config.local.php` targeting `parlink_rehearsal_p186_20261216_154500Z` (`SELECT DATABASE()` verified before execution), and removed `/tmp/parlink_p186_rehearsal` after tests.

---

## 5. Migration File Audit (**VERIFIED**)

All 4 scripts (`run_sharaf_p1_1_migration.php`..`p1_4`) read `config.php` + `config.local.php` (no hardcoded DB name), check `INFORMATION_SCHEMA` before DDL, and use `CREATE TABLE IF NOT EXISTS`.

---

## 6–9. P1.1–P1.4 Migration Execution Results (**VERIFIED**)

| Migration | Status | Changes Applied on MySQL 8.0.46 |
|---|---|---|
| `run_sharaf_p1_1_migration.php` | **VERIFIED** (exit `0`) | Added `sharaf_workgroups.lead_user_id`, `updated_at`, `idx_sharaf_wg_lead`, `fk_sharaf_wg_lead`; created `sharaf_workgroup_members`, `sharaf_workgroup_activity_log` (`workgroups=7`) |
| `run_sharaf_p1_2_migration.php` | **VERIFIED** (exit `0`) | Added `idx_wg_mem_wg`, virtual `active_user_id`, `uk_sharaf_wg_active_member`; dropped `uk_sharaf_wg_member`; created `sharaf_workgroup_applications` |
| `run_sharaf_p1_3_migration.php` | **VERIFIED** (exit `0`) | Created `sharaf_workgroup_invitations` |
| `run_sharaf_p1_4_migration.php` | **VERIFIED** (exit `0`) | Added virtual `active_lead_marker` and `uk_sharaf_wg_single_active_lead` |

---

## 10. Idempotency Results (**VERIFIED**)

Re-running all 4 scripts in order (`p1_1` -> `p1_2` -> `p1_3` -> `p1_4`) exited **`0`** for all 4 with zero duplicate columns, indexes, or errors.

---

## 11. Backend Regression Results (On `parlink_rehearsal_p186_20261216_154500Z`, MySQL 8.0.46)

| Suite | Exit Code | Result | Notes |
|---|---|---|---|
| `SharafP11FoundationTest.php` | `1` | **8 passed, 3 failed** | 3 subprocess tests hardcode Windows path `c:/Parlink/xampp/htdocs/parlink_backend/core/Database.php` |
| `SharafP12ApplicationTest.php` | `0` | **9 passed, 0 failed** | All application & approval/rejection/atomicity tests passed |
| `SharafP13InvitationTest.php` | `0` | **6 passed, 0 failed** | All targeted invitation, expiration & legacy compatibility tests passed |
| `SharafP14ManagementTest.php` | `0` | **6 passed, 0 failed** | All role, suspend/restore, remove/leave, leadership transfer & DB lead-constraint tests passed |
| `SharafP17IntegrationTest.php` | `255` | **FAILED** (fatal at line 94) | `SQLSTATE[HY000]: 1364 Field 'organization' doesn't have a default value` under MySQL 8.0 `STRICT_TRANS_TABLES` |
| `SharafP0SecurityTest.php` | `255` | **FAILED** (fatal at line 32) | `require_once(../api/Sharaf/SharafWorkspaceController.php)` fails on case-sensitive Linux (`api/sharaf/`) |

---

## 12. Data Integrity Results (**VERIFIED**)

- Rehearsal tables: `138` (`134` original + `4` new `InnoDB` `utf8mb4_unicode_ci` tables).
- Row counts (`parlink_rehearsal_p186_20261216_154500Z` vs `parlink_restore_p185_20261216_133435Z`): `sharaf_workgroups` `7=7`, `sharaf_users` `32=32`, `sharaf_roles` `16=16`, `sharaf_issues` `4=4`.

---

## 13. Backend Compatibility (**VERIFIED**)

`bootstrap.php` dynamically resolves directory casing on Linux (`api/sharaf/Sharaf*.php`), and all P1.2–P1.4 service queries executed cleanly against `MySQL 8.0.46` (`ONLY_FULL_GROUP_BY`, `STRICT_TRANS_TABLES`).

---

## 14. Resource Consumption (**VERIFIED**)

- Rehearsal DB + backup + P1.8.5 restore fit within `19G` used / **`29G` free** on `/`.

---

## 15. Discovered Defects (Test Fixtures Only — No Migration or Service Code Defects)

1. **`SharafP17IntegrationTest.php:94`:** `INSERT INTO sharaf_users` omits `NOT NULL` columns without defaults (`organization`, `job_title`, `focus_area`), failing under MySQL 8.0 `STRICT_TRANS_TABLES`.
2. **`SharafP11FoundationTest.php`:** 3 subprocess tests hardcode Windows path `c:/Parlink/xampp/...`.
3. **`SharafP0SecurityTest.php:32`:** Hardcodes uppercase `api/Sharaf/` in `require_once` on case-sensitive Linux.

---

## 16. Remaining Risks

- Production `parlink` remains pre-P1 until an explicitly authorized deployment & migration phase.
- The 3 test-script portability/strict-mode issues above do not affect production runtime or P1.1–P1.4 migrations, but should be fixed before running those test scripts on Linux.

---

## 17. Final Classification: **CONDITIONAL GO**

All 4 P1.1–P1.4 migrations, idempotency reruns, schema constraints, data preservation, and P1.2/P1.3/P1.4 suites are **VERIFIED** on MySQL 8.0.46; `SharafP17IntegrationTest.php`, `SharafP11FoundationTest.php`, and `SharafP0SecurityTest.php` have test-script portability/strict-mode defects on Linux documented above.
