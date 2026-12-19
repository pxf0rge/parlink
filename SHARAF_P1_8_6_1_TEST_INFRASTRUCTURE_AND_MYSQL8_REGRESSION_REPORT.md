# Phase P1.8.6.1 — Test Infrastructure Remediation & MySQL 8 Regression Report

**Date:** 2026-12-18
**Scope:** Backend test infrastructure and MySQL 8 regression verification only.
**Production changes:** None.
**Git commits / push:** None.

---

## 1. Executive Summary

Three backend test infrastructure defects were independently reproduced, root-caused, and fixed:

1. `SharafP11FoundationTest.php` hardcoded Windows paths and uppercase `api/Sharaf/` in its subprocess script.
2. `SharafP0SecurityTest.php` used uppercase `api/Sharaf/` for a controller that is tracked as lowercase `api/sharaf/`.
3. `SharafP17IntegrationTest.php` fixtures omitted required `NOT NULL` columns on `sharaf_users` and `sharaf_issues`.

After the fixes, the complete required Sharaf backend regression suite was executed against a disposable clone of the verified P1.8.6 rehearsal database on **MySQL 8.0.46** (production engine version). All six required suites passed: **70 passed, 0 failed, 0 skipped**. Explicit positive and negative database invariant checks passed **13/13**. Production `parlink`, the P1.8.5 restore, and the P1.8.6 rehearsal database were not modified.

**Final Classification: VERIFIED — MYSQL 8 REGRESSION**

---

## 2. Repository and Git Baseline

| Item | Value | Status |
|---|---|---|
| Repository root | `C:/Parlink` (single monorepo) | VERIFIED |
| Branch | `master` | VERIFIED |
| HEAD | `53fe88ec1f873685fab65e77e2f4e25b4c2be2af` | VERIFIED |
| HEAD subject | `fix(sharaf): track workgroup controller for deployment` | VERIFIED |
| Tracked files modified before phase | None | VERIFIED |
| Untracked files before phase | 24 `SHARAF_*.md` reports, `deploy-tooling/`, 2 `.docx` files | VERIFIED |
| Local PHP | PHP 8.2.12 CLI (`xampp/php/php.exe`) | VERIFIED |
| Local DB | MariaDB 10.4.32 | VERIFIED |
| Production PHP | PHP 8.3.6 CLI | VERIFIED |
| Production DB | MySQL 8.0.46-0ubuntu0.24.04.6 | VERIFIED |
| Test runner | Custom PHP CLI test scripts (no PHPUnit) | VERIFIED |

Pre-existing untracked files were preserved. No reset, clean, stash, checkout, or history rewrite was performed.

---

## 3. Initial Test Failures (Historical P1.8.6 Baseline)

Reported by `SHARAF_P1_8_6_PRODUCTION_MIGRATION_REHEARSAL_REPORT.md`:

| Suite | Reported result | Reported cause |
|---|---|---|
| `SharafP11FoundationTest.php` | 8 passed, 3 failed | 3 subprocess tests hardcode `c:/Parlink/...` |
| `SharafP17IntegrationTest.php` | Fatal at line 94 | `Field 'organization' doesn't have a default value` under MySQL 8 strict mode |
| `SharafP0SecurityTest.php` | Fatal at line 32 | `require_once` uses uppercase `api/Sharaf/` on case-sensitive Linux |

These claims were re-checked against the source files and the MySQL 8 schema before changing anything.

---

## 4. Root Cause A — `SharafP11FoundationTest.php`

**Finding (VERIFIED):**
- `runPromoteSubprocess()` generated a temporary PHP script containing absolute Windows paths:
  `require 'c:/Parlink/xampp/htdocs/parlink_backend/...'` for 10 files.
- The same script also used uppercase `api/Sharaf/SharafProfileController.php`.
- The script unconditionally required `config/config.local.php`.
- The test itself is a subprocess test for `SharafProfileController::promoteRole()` global-role authorization. It needs the real backend files, not a runtime artifact.

**Fix:**
- Resolve the backend root from `realpath(__DIR__ . '/..')` at runtime.
- Embed that resolved path into the generated subprocess script with `var_export()`.
- Use the canonical lowercase path `api/sharaf/SharafProfileController.php`.
- Check all required files and `PHP_BINARY` before running; throw a clear diagnostic if any is missing.
- Make `config/config.local.php` optional in the subprocess, matching the main test script.
- Updated the usage comment to `php tests/SharafP11FoundationTest.php`.

**Why this is stronger:** the test now works from any working directory and on both Windows and Linux, and fails with an explicit message if the repository layout is incomplete instead of a generic PHP fatal error.

---

## 5. Root Cause B — `SharafP0SecurityTest.php`

**Finding (VERIFIED):**
- Line 32: `require_once __DIR__ . '/../api/Sharaf/SharafWorkspaceController.php';`
- Line 236: `file_get_contents(__DIR__ . '/../api/Sharaf/SharafWorkspaceController.php')`
- Actual tracked path is lowercase `xampp/htdocs/parlink_backend/api/sharaf/SharafWorkspaceController.php`.
- No duplicate uppercase `api/Sharaf/` directory exists on disk.
- `bootstrap.php` resolves directory casing dynamically on Linux, so production loading is not broken. The defect is limited to the test file.
- `SharafP11FoundationTest.php` had the same uppercase casing inside its subprocess script (fixed under Defect A).

**Fix:**
- Changed both references to lowercase `api/sharaf/SharafWorkspaceController.php`.
- Did not create a duplicate directory, rename controllers, or change `bootstrap.php`.

---

## 6. Root Cause C — `SharafP17IntegrationTest.php`

**Finding (VERIFIED against MySQL 8 schema):**
- `sharaf_users` has `organization`, `job_title`, and `focus_area` as `NOT NULL` with no default. The fixture inserted only `role_id, full_name, phone, created_at`.
- `sharaf_issues` has `subtitle_fa` and `description_fa` as `NOT NULL` with no default. The fixture inserted only `id, title_fa, commission_name, priority_level, is_active, created_at`.
- This is a test fixture defect, not an application defect. Production code paths use valid values.

**Fix:**
- Added `organization`, `job_title`, `focus_area` with realistic test values to the `sharaf_users` fixture.
- Added `subtitle_fa` and `description_fa` with realistic test values to the `sharaf_issues` fixture.
- Did not disable foreign key checks, did not disable strict SQL mode, did not add database defaults, did not change production columns, and did not remove assertions.

---

## 7. Changes Made

Only three files were modified:

| File | Change |
|---|---|
| `xampp/htdocs/parlink_backend/tests/SharafP11FoundationTest.php` | Portable backend root resolution, lowercase controller path, required-file diagnostics, optional local config in subprocess |
| `xampp/htdocs/parlink_backend/tests/SharafP0SecurityTest.php` | Lowercase `api/sharaf/` controller path in `require_once` and `file_get_contents` |
| `xampp/htdocs/parlink_backend/tests/SharafP17IntegrationTest.php` | Complete `NOT NULL` fixture values for `sharaf_users` and `sharaf_issues` |

No production application code, migrations, configuration, Flutter, Admin, or Representatives files were changed. No commit or push was made.

---

## 8. MySQL 8 Test Environment

| Item | Value | Status |
|---|---|---|
| Host | `parlinkapp.ir` (`srv5856293126`) | VERIFIED |
| MySQL version | `8.0.46-0ubuntu0.24.04.6` | VERIFIED |
| SQL mode | `ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION` | VERIFIED |
| PHP CLI | PHP 8.3.6 with `pdo_mysql`, `json`, `mbstring` | VERIFIED |
| Test database | `parlink_test_p1861_20261218_093739Z` | VERIFIED |
| Test database source | Disposable clone of `parlink_rehearsal_p186_20261216_154500Z` | VERIFIED |
| Test database tables | 138 base tables | VERIFIED |
| Test database baseline counts | `sharaf_workgroups=7`, `sharaf_users=32`, `sharaf_roles=16`, `sharaf_issues=4` | VERIFIED |
| Connection target check | PHP `SELECT DATABASE()` returned `parlink_test_p1861_20261218_093739Z` | VERIFIED |
| Staging location | `/tmp/parlink_p1861_stage` (removed after tests) | VERIFIED |
| Test DB cleanup | Dropped after tests | VERIFIED |

The staging `config.local.php` pointed only to the disposable test database. The test database was cloned from the rehearsal database, not from production or the original restore.

---

## 9. Database Isolation Evidence

- Target name was checked before creation: not `parlink`, not `parlink_restore_p185_20261216_133435Z`, not `parlink_rehearsal_p186_20261216_154500Z`.
- Target did not exist before creation (`TARGET_ALREADY_EXISTS` guard).
- Clone command: `mysqldump --single-transaction --databases` was not used; dump was restored into the named test database only.
- PHP connection check printed `DB=parlink_test_p1861_20261218_093739Z VERSION=8.0.46-0ubuntu0.24.04.6`.
- Invariant script also asserted `SELECT DATABASE()` equals the test database before running.
- After tests, the test database was dropped. Remaining databases: `parlink`, `parlinkapp_wp`, `parlink_restore_p185_20261216_133435Z`, `parlink_rehearsal_p186_20261216_154500Z`.

---

## 10. Individual Test Results

All commands were run on the server from `/tmp/parlink_p1861_stage/xampp/htdocs/parlink_backend` unless noted. Database target was `parlink_test_p1861_20261218_093739Z` on MySQL 8.0.46.

| Suite | Command | Exit code | Total | Passed | Failed | Skipped |
|---|---|---|---|---|---|---|
| P0 Security | `php tests/SharafP0SecurityTest.php` | `0` | 16 | 16 | 0 | 0 |
| P1.1 Foundation | `php tests/SharafP11FoundationTest.php` | `0` | 11 | 11 | 0 | 0 |
| P1.2 Applications | `php tests/SharafP12ApplicationTest.php` | `0` | 9 | 9 | 0 | 0 |
| P1.3 Invitations | `php tests/SharafP13InvitationTest.php` | `0` | 6 | 6 | 0 | 0 |
| P1.4 Management | `php tests/SharafP14ManagementTest.php` | `0` | 6 | 6 | 0 | 0 |
| P1.7 Integration | `php tests/SharafP17IntegrationTest.php` | `0` | 22 | 22 | 0 | 0 |

**P1.1 working-directory check (VERIFIED):**
- From backend directory: `php tests/SharafP11FoundationTest.php` -> exit `0`, 11 passed, 0 failed.
- From repository root: `php xampp/htdocs/parlink_backend/tests/SharafP11FoundationTest.php` -> exit `0`, 11 passed, 0 failed.

No SQL warnings or errors were observed in the required suites. No tests were skipped.

---

## 11. Full Regression Results

**Required Sharaf backend regression suite:** 70 passed, 0 failed, 0 skipped, all exit codes `0`.

### Additional legacy Sharaf backend tests (discovered, run on isolated test DB)

These are older E2E/model scripts outside the required P0/P1 regression suite. They were run on the isolated test database to record baseline status. They are not part of the required gate.

| Test | Exit | Result | Classification |
|---|---|---|---|
| `test_admin_sharaf.php` | 0 | 11 passed, 0 failed | VERIFIED |
| `test_sharaf_admin_content_end_to_end.php` | 0 | 3 passed, 0 failed | VERIFIED |
| `test_sharaf_admin_dashboard_audit_end_to_end.php` | 0 | 2 passed, 0 failed | VERIFIED |
| `test_sharaf_admin_members_end_to_end.php` | 0 | 4 passed, 0 failed | VERIFIED |
| `test_sharaf_admin_parliament_end_to_end.php` | 0 | 4 passed, 0 failed | VERIFIED |
| `test_sharaf_admin_school_end_to_end.php` | 0 | 4 passed, 0 failed | VERIFIED |
| `test_sharaf_auth.php` | 0 | 16 passed, 0 failed | VERIFIED |
| `test_sharaf_field_board_end_to_end.php` | 0 | 5 passed, 0 failed | VERIFIED |
| `test_sharaf_home_end_to_end.php` | 0 | 3 passed, 0 failed | VERIFIED |
| `test_sharaf_issues_end_to_end.php` | 0 | 15 passed, 0 failed | VERIFIED |
| `test_sharaf_parliament_presskit_end_to_end.php` | 0 | 4 passed, 0 failed | VERIFIED |
| `test_sharaf_workspace_end_to_end.php` | 0 | 3 passed, 0 failed | VERIFIED |
| `test_sharaf_collaborations_end_to_end.php` | 1 | 1 passed, 1 failed | Pre-existing legacy test expectation conflict |
| `test_sharaf_models.php` | 1 | 23 passed, 1 failed | Pre-existing legacy data expectation |
| `test_sharaf_section3.php` | 255 | Fatal after 14 passed | Pre-existing legacy test expectation conflict |
| `test_sharaf_section4.php` | 1 | 33 passed, 1 failed | Pre-existing legacy test expectation conflict |
| `test_sharaf_http_auth.php` | 255 | Fatal: class not found | Legacy test infrastructure defect |

**Legacy failure analysis (not MySQL 8 compatibility defects):**
- `test_sharaf_collaborations_end_to_end.php`: expects a second `accept` call to be idempotent. P1.1 intentionally changed repeat acceptance to HTTP `409` (verified by `SharafP11FoundationTest`). The test was not updated for P1.1.
- `test_sharaf_models.php`: expects `SharafRole::getAll()` to return 7 roles. The production-derived clone has 16 roles. Data expectation mismatch.
- `test_sharaf_section3.php`: expects editing a submitted record to be allowed. P0 intentionally blocks editing submitted records without a revision request. Legacy expectation conflict.
- `test_sharaf_section4.php`: one draft/student-task expectation conflicts with current P0 behavior. Legacy expectation conflict.
- `test_sharaf_http_auth.php`: does not require `SharafAuthController.php` and does not load the autoloader. Legacy test infrastructure defect.

**Not run (documented):**
- `GapGptMigrationTest.php`: requires live GapGPT external API and still contains hardcoded Windows paths. Outside the three-defect scope.
- `sharaf_api_production_test.php`: production-oriented and AI-related; not run to avoid any risk to production.
- `test_sharaf_ai_end_to_end.php` and `test_sharaf_section5.php`: AI-dependent tests; not run to avoid external AI calls.

---

## 12. Database Invariant Results

Executed on `parlink_test_p1861_20261218_093739Z` with explicit `SELECT DATABASE()` guard. Result: **13 passed, 0 failed, exit 0**.

| Check | Type | Result |
|---|---|---|
| Active lead and member insert | Positive | PASS |
| Duplicate active membership blocked (`23000`) | Negative | PASS |
| Historical `left` row preserved with new active row | Positive | PASS |
| Second active lead blocked (`23000`) | Negative | PASS |
| Invalid membership role rejected | Negative | PASS |
| Invalid membership status rejected | Negative | PASS |
| Duplicate pending application blocked (`23000`) | Negative | PASS |
| Duplicate pending invitation blocked (`23000`) | Negative | PASS |
| Invalid workgroup FK rejected (`23000`) | Negative | PASS |
| Invalid `lead_user_id` FK rejected (`23000`) | Negative | PASS |
| Activity log allows `NULL` actor with admin metadata | Positive | PASS |
| Activity log invalid workgroup FK rejected (`23000`) | Negative | PASS |
| Membership role changes do not alter global `role_id` | Positive | PASS |

Service-level authorization, virtual admin attribution, leadership transfer atomicity, and activity log scoping were also verified by `SharafP17IntegrationTest` (22/22 passed).

---

## 13. Test Quality Audit

- No assertions were removed or weakened.
- No expected values were relaxed.
- No exception handling was added to hide failures.
- No SQL errors are silently swallowed.
- No tests were skipped to get a green result.
- No production code paths were bypassed.
- No fake success responses were introduced.
- Fixtures now satisfy the real MySQL 8 schema (`NOT NULL` columns and foreign keys).
- Security tests still detect the original security failures: global-role escalation returns `403` for `workgroup_lead` and normal members, and `200` for an authorized admin.
- The P1.1 subprocess tests now execute the real controller and real database on Linux/MySQL 8 instead of failing before execution.
- The P0 test now loads the real lowercase controller path on case-sensitive Linux.
- The P1.7 test now reaches all 22 assertions instead of failing during fixture setup.

---

## 14. Remaining Application Defects

- No application defect was found in the required P0/P1.1–P1.4/P1.7 regression suite on MySQL 8.0.46.
- The legacy test failures listed in Section 11 are test expectation or test infrastructure issues, not MySQL 8 compatibility defects.
- `GapGptMigrationTest.php` still contains hardcoded Windows paths and uppercase `api/Sharaf/` in its subprocess script. This is a test infrastructure defect outside the three-defect scope of this phase and was not changed.
- Production remains pre-P1. No production migration is authorized by this report.

---

## 15. Production Safety Confirmation

| Requirement | Confirmation |
|---|---|
| Production `parlink` not modified | VERIFIED: 134 tables, `sharaf_workgroups=7`, `sharaf_users=32`, `sharaf_roles=16`, `sharaf_issues=4`, 0 P1 workgroup tables |
| Original P1.8.5 restore not modified | VERIFIED: 134 tables, `sharaf_workgroups=7`, `sharaf_users=32` |
| Original P1.8.6 rehearsal preserved | VERIFIED: 138 tables, `sharaf_workgroups=7`, `sharaf_users=32` |
| All tests used an isolated database | VERIFIED: `parlink_test_p1861_20261218_093739Z`, dropped after tests |
| No production migration executed | VERIFIED |
| No production configuration modified | VERIFIED |
| No deployment occurred | VERIFIED |
| No Git push occurred | VERIFIED |
| No existing backup overwritten or deleted | VERIFIED: backup SHA-256 unchanged `917705fe34b6bc248e4b9f1b3838ee845f2120cab3bd8ff024f3079f84302411`, size `146,101,346`, mode `600`, `root:root` |
| All test results and failures reported honestly | VERIFIED |

---

## 16. Final Classification

**VERIFIED — MYSQL 8 REGRESSION**

All three test infrastructure defects are fixed. The required Sharaf backend regression suite passes 70/70 on MySQL 8.0.46. Database isolation is confirmed. Database invariants pass 13/13. No assertions were weakened. Production, the original restore, and the P1.8.6 rehearsal database were not modified.

The project is ready to proceed to independent verification of the existing P1.8.6 migration rehearsal.
