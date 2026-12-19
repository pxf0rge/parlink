# Phase P1.8.1 — Production Pre-Deployment Verification Report

**Date:** 2026-12-16  
**Previous Classification (P1.8):** `CONDITIONAL GO`  
**Final Classification (P1.8.1):** **CONDITIONAL GO**  
**Strict Compliance:** No source code modified, no database modified, no migration executed, no deployment executed, no `git push` executed, and `api/sharaf/SharafWorkgroupsController.php` was left untouched.

---

## 1. Executive Summary

P1.8.1 resolved local Flutter release readiness (`flutter build apk --release` exit `0`, 159.0 MB APK built), verified live local Apache+PHP HTTP routing (`200`, `404`, `401`), verified local `10.4.32-MariaDB` InnoDB engine compatibility, and uncovered a **critical Git tracking gap**: `SharafWorkgroupsController.php` is currently **untracked in Git** (`?? xampp/htdocs/parlink_backend/api/sharaf/SharafWorkgroupsController.php`) while all other Sharaf controllers are tracked under lowercase `api/sharaf/`. Because no authorized production SSH/DB credentials exist in this local workspace, production DB version, production pre-migration data checks, production backup completion, and production `config.local.php` remain **UNVERIFIED** for operator execution.

---

## 2. Previous P1.8 Conditions Matrix

| # | Condition | Original Status (P1.8) | New Evidence (P1.8.1) | Verification Status | Remaining Operator Action | Blocks Deploy? |
|---|---|---|---|---|---|---|
| 1 | Production DB version | UNVERIFIED | Local verified: `10.4.32-MariaDB` (`InnoDB`, `utf8mb4_unicode_ci`). No production DB access locally. | **UNVERIFIED** (Prod) / **VERIFIED** (Local) | Run `SELECT VERSION();` on production (`MariaDB >= 10.2` or `MySQL >= 5.7` required) | **YES** |
| 2 | Pre-migration backup & data checks | UNVERIFIED | Exact read-only `SELECT` pre-checks & `mysqldump --single-transaction` command prepared below. | **UNVERIFIED** | Execute pre-check queries + `mysqldump` + verify backup before P1.1–P1.4 migrations | **YES** |
| 3 | Production configuration | UNVERIFIED | Local `config.local.php` exists; `config.php` has local defaults. Remote `config.local.php` inaccessible locally. | **UNVERIFIED** | Verify `app.env='production'`, `app.debug=false`, `jwt.secret`, restricted CORS on server | **YES** |
| 4 | Linux case-sensitivity & Git tracking | Medium condition | **NEW FINDING:** `SharafWorkgroupsController.php` is **untracked** in Git (`git ls-files` returned empty); `bootstrap.php` autoloader resolves casing dynamically at runtime if file is present. | **FAILED** (Git tracking) / **VERIFIED** (autoloader) | Run `git add xampp/htdocs/parlink_backend/api/sharaf/SharafWorkgroupsController.php` & commit before any Git-based deploy | **YES** (for Git deploys) |
| 5 | Live HTTP router & Flutter release build | UNVERIFIED | Local HTTP smoke checks (`200`, `404`, `401`) passed; `flutter build apk --release` exited `0` (`159.0MB` APK); `ApiConfig.productionBaseUrl = 'https://parlinkapp.ir/parlink_backend'`. | **CONDITIONALLY VERIFIED** (Local HTTP & Release APK verified; Prod HTTP pending post-deploy) | Run read-only smoke checks against `https://parlinkapp.ir/parlink_backend` after deploy | Post-deploy gate |

---

## 3. Database Compatibility

- **Local Environment (`VERIFIED`):** `10.4.32-MariaDB`; all 5 tables (`sharaf_workgroups`, `sharaf_workgroup_members`, `sharaf_workgroup_applications`, `sharaf_workgroup_invitations`, `sharaf_workgroup_activity_log`) use `InnoDB` and `utf8mb4_unicode_ci`.
- **Production Environment (`UNVERIFIED`):** Operator must execute on production:
  ```sql
  SELECT VERSION();
  SHOW TABLE STATUS WHERE Name IN ('sharaf_workgroups', 'sharaf_users', 'sharaf_issues');
  ```
  - Requires `MariaDB >= 10.2` or `MySQL >= 5.7` (`GENERATED ALWAYS AS (...) VIRTUAL` + `UNIQUE KEY` on nullable virtual columns + `InnoDB` for `SELECT ... FOR UPDATE` and FKs).

---

## 4. Existing Data Validation (Production Pre-Flight Queries)

No production DB access exists locally. Operator must execute these **read-only** queries on production before running `run_sharaf_p1_1_migration.php`–`p1_4`:

1. **Multiple active leads per workgroup (blocks P1.4 `uk_sharaf_wg_single_active_lead` if table already exists):**
   ```sql
   SELECT workgroup_id, COUNT(*) AS lead_cnt
   FROM sharaf_workgroup_members
   WHERE status = 'active' AND role = 'lead'
   GROUP BY workgroup_id HAVING lead_cnt > 1;
   ```
2. **Duplicate active memberships (blocks P1.2 `uk_sharaf_wg_active_member` if table already exists):**
   ```sql
   SELECT workgroup_id, user_id, COUNT(*) AS cnt
   FROM sharaf_workgroup_members
   WHERE status = 'active'
   GROUP BY workgroup_id, user_id HAVING cnt > 1;
   ```
3. **Orphaned `sharaf_workgroups.issue_id` (would fail `JOIN sharaf_issues` queries):**
   ```sql
   SELECT w.id, w.issue_id FROM sharaf_workgroups w
   LEFT JOIN sharaf_issues i ON i.id = w.issue_id WHERE i.id IS NULL;
   ```
*(Non-empty result on 1 or 2 blocks migration until resolved; P1.3 `sharaf_workgroup_invitations` and P1.2 `sharaf_workgroup_applications` are brand-new tables.)*

---

## 5. Backup and Restore Readiness (`UNVERIFIED`)

The P1 migration scripts do not create automatic backups. Before running P1.1–P1.4 migrations, the operator must run:
```bash
mysqldump --single-transaction --routines --triggers --hex-blob -u <USER> -p <DB_NAME> > /var/backups/parlinkapp/sharaf_p1_pre_migration_$(date +%Y%m%d_%H%M%S).sql
```
- `--single-transaction` is appropriate because all Sharaf tables use `InnoDB`.
- **Verification:** Check non-zero exit code, `gzip -t` (if compressed), and `tail -n 5` shows `-- Dump completed`.
- **Isolated Restore Test:** Restore into a temporary local/staging DB (`mysql <tmp_db> < backup.sql`) and verify row counts match `sharaf_workgroups`, `sharaf_users`, `sharaf_issues`.

---

## 6. Production Configuration (`UNVERIFIED`)

Remote `parlink_backend/config/config.local.php` is inaccessible locally. Operator checklist (report boolean only, never print secrets):
- `app.env === 'production'`: **UNVERIFIED** (Operator check required)
- `app.debug === false`: **UNVERIFIED** (Operator check required)
- `jwt.secret` non-empty & non-default: **UNVERIFIED** (Operator check required)
- `cors.allowed_origins` restricted (not `['*']` if browser-restricted): **UNVERIFIED** (Operator check required)
- `database.*` points to production host/DB: **UNVERIFIED** (Operator check required)
- Flutter `ApiConfig.productionBaseUrl`: `'https://parlinkapp.ir/parlink_backend'` (**VERIFIED** in `parlink/lib/core/config/api_config.dart`).

---

## 7. Linux Case-Sensitivity & Git Tracking Audit

1. On Windows NTFS, `c:\Parlink\xampp\htdocs\parlink_backend\api\Sharaf` has directory name `Sharaf`, and `SharafWorkgroupsController.php` exists inside it.
2. `git ls-files xampp/htdocs/parlink_backend/api/` shows all 13 other Sharaf controllers are tracked under lowercase `xampp/htdocs/parlink_backend/api/sharaf/Sharaf*.php`, while **`SharafWorkgroupsController.php` is completely untracked in Git** (`?? xampp/htdocs/parlink_backend/api/sharaf/SharafWorkgroupsController.php`).
3. `bootstrap.php` lines 47–65 dynamically scan directory casing on Linux, so `api/sharaf/SharafWorkgroupsController.php` loads cleanly on Linux **once present on disk**, but any Git-based deployment (`git pull` / `git archive`) would **omit** `SharafWorkgroupsController.php`!
4. **Safe Remediation (for next authorized commit):**
   ```bash
   git add xampp/htdocs/parlink_backend/api/sharaf/SharafWorkgroupsController.php
   git commit -m "chore(backend): track SharafWorkgroupsController.php under api/sharaf"
   ```

---

## 8. Flutter Release Build (`VERIFIED` Locally)

- `ApiConfig.productionBaseUrl` = `'https://parlinkapp.ir/parlink_backend'` (**VERIFIED**; no localhost forced in release mode).
- `flutter build apk --release` (working dir `c:\Parlink\parlink`): **Exit `0`**, produced `build\app\outputs\flutter-apk\app-release.apk` (`159.0MB`) in `337.8s`.
- Prior P1.7.1 `flutter analyze`, `flutter test test/sharaf_workgroup_management_test.dart` (`5/5`), and `flutter test test/features/sharaf/` (`50/50`) all passed with exit `0`.

---

## 9. Backend HTTP Smoke Tests

Executed read-only against local Apache+PHP router (`http://127.0.0.1/parlink_backend`):
- `GET /api/sharaf/workgroups` -> **HTTP 200** (`VERIFIED` locally)
- `GET /api/sharaf/workgroups/999999999` -> **HTTP 404** (`VERIFIED` locally)
- `GET /api/sharaf/workgroups/1/members` (unauthenticated) -> **HTTP 401** (`VERIFIED` locally)
- `GET /api/sharaf/workgroups/1/activity` (unauthenticated) -> **HTTP 401** (`VERIFIED` locally)

Production HTTP smoke checks against `https://parlinkapp.ir/parlink_backend` remain **UNVERIFIED** until deployment.

---

## 10. Representatives Dependency Assessment (`NOT APPLICABLE`)

Searched `c:\Parlink\representatives\lib` (`*.dart`) for `sharaf|workgroup`: **0 matches**. `representatives` does not depend on any P1.1–P1.7.1 Sharaf endpoint or model and does not need to be part of this release sequence.

---

## 11. Remaining Deployment Blockers

1. **Track `SharafWorkgroupsController.php` in Git** (`api/sharaf/SharafWorkgroupsController.php` is currently untracked).
2. **Verify Production DB Version** (`MariaDB >= 10.2` or `MySQL >= 5.7`).
3. **Execute Pre-Migration Production Backup & Data Pre-Checks**.
4. **Verify Production `config.local.php`** (`env`, `debug`, `jwt.secret`, `cors`, `database`).

---

## 12. Operator Checklist

1. Commit `xampp/htdocs/parlink_backend/api/sharaf/SharafWorkgroupsController.php` to `master`.
2. Verify `SELECT VERSION();` and `SHOW TABLE STATUS` on production.
3. Run `mysqldump --single-transaction ...` and verify dump integrity.
4. Run the read-only pre-flight `SELECT` checks from Section 4.
5. Verify `config.local.php` booleans (`env=production`, `debug=false`, non-empty `jwt.secret`).
6. Run `run_sharaf_p1_1_migration.php` -> `p1_2` -> `p1_3` -> `p1_4`.
7. Deploy `parlink_backend` and `admin`, distribute `parlink` APK, and run read-only HTTP smoke tests (`GET /api/sharaf/workgroups`, `401` check on `/activity`).

---

## 13. Final Classification: **CONDITIONAL GO**

Local release build (`159.0MB` APK), local HTTP router smoke checks (`200`/`404`/`401`), and all automated suites pass, while the 4 operator/Git items in Section 11 must be completed before production deployment.
