# Parlink — Independent Remediation Master Plan

**Planning date:** 2026-12-19
**Prepared by:** Freebuff (independent auditor / technical reviewer, read-only)
**Previous audit classification:** NOT PRODUCTION READY
**Status of this document:** Remediation specification for the implementing agent (WorCA). Freebuff does not implement, deploy, migrate, or commit anything.

---

## 0. Scope and Evidence Base

This plan transforms the verified findings in the six original audit reports into an ordered, testable task register.

Sources re-inspected for this revision:

- Local repository at `C:\Parlink`, branch `master`, HEAD `53fe88ec1f873685fab65e77e2f4e25b4c2be2af`.
- Working tree diff, `git diff 529a435..HEAD`, and `git status`.
- Production host `parlinkapp.ir` (`srv5856293126`) via existing read-only SSH: files under `/var/www/parlinkapp`, MySQL `8.0.46-0ubuntu0.24.04.6`, backups under `/var/backups/parlinkapp`.
- Local source of the P1 controller, services, middleware, migrations, Admin module, and tests.
- All six original `FREEBUFF_*.md` reports.

No application code, configuration, database, or Git state was changed during this planning pass. Only the seven new `FREEBUFF_*.md` planning documents were added.

---

## 1. Re-Validation Result

Every prior finding was rechecked. Result: **all prior findings remain CONFIRMED.** None are RESOLVED or NO LONGER REPRODUCIBLE. Two items are PARTIALLY RESOLVED in local code only, because the fix exists in local Git but is not deployed to production.

| Prior finding | Recheck method | Result | Evidence (this pass) |
|---|---|---|---|
| P1 workgroup release not deployed (B1) | SSH file listing, route grep, MySQL table count | **CONFIRMED** | Production still has no `SharafWorkgroupsController.php`, no `SharafWorkgroup*Service.php`, no P1 migration scripts, no `admin/js/modules/sharaf-workgroups.js`. `parlink` = 134 tables. Deployed `index.php` has `workgroups` count 2 (comments/legacy only) and no workgroup routes. |
| SEC-01 global-role escalation for `workgroup_lead` (B2) | SSH read of deployed controller + route grep | **CONFIRMED** | Production `api/sharaf/SharafProfileController.php` dated 2026-11-24; `listUsers()` line 92 and `promoteRole()` line 112 still use `if ($roleId !== 'workgroup_lead' && !in_array(...))` (lines 95, 115). Routes at deployed `index.php:1418-1419`. Local fixed version exists at HEAD (`d7c9950`), not deployed. |
| SEC-02 invitation acceptance lacks validation (B3) | SSH read of deployed service | **CONFIRMED** | Production `services/SharafInvitationService.php` dated 2026-11-25: `respond()` at line 45 has no transaction, no expiry check, no status check, no role check, no issue/workgroup check, no row lock. Local fixed service exists at HEAD. |
| Production DB lacks P1 tables (B4) | MySQL `information_schema` | **CONFIRMED** | `parlink` still 134 tables; only `sharaf_workgroups` exists with pre-P1 columns `id, issue_id, name_fa, lead_name, target_role, status, created_at`. 7 workgroups. |
| No genuine E2E acceptance evidence (B5) | Source/test inspection from audit; tests unchanged | **CONFIRMED** | No new test files or commits since HEAD. P1.7 test still calls services directly; Admin test mocks `fetch`; Flutter tests use fakes. |
| No fresh backup / no scheduled backup / no rollback automation (B6, SEC-07) | SSH checksum, cron grep | **CONFIRMED** | Only `/var/backups/parlinkapp/parlink_full_p185_20261216_133435Z.sql.gz`, SHA-256 `917705fe34b6bc248e4b9f1b3838ee845f2120cab3bd8ff024f3079f84302411` unchanged. No `parlink` entry in `/etc/cron.d` or root crontab. |
| SEC-03 runtime DB user has DDL | `SHOW GRANTS` | **CONFIRMED** | `GRANT ALL PRIVILEGES ON parlink.* TO parlink_user@localhost`. |
| SEC-04 local secrets / un-ignored `deploy-tooling/` | Directory listing + `.gitignore` | **CONFIRMED** | `deploy-tooling/env.prod` present; `deploy-tooling/` not in `.gitignore`. |
| SEC-05 production clone databases | MySQL schema listing | **CONFIRMED** | `parlink_restore_p185_20261216_133435Z` (134 tables) and `parlink_rehearsal_p186_20261216_154500Z` (138 tables) still exist. |
| SEC-06 JWT fallback secret | Source read | **CONFIRMED** | Local `middleware/SharafAuthMiddleware.php` lines 49 and 131 still fall back to literal `'parlink-secret'`. |
| H2 working tree not reproducible from HEAD | `git status`, `git diff --stat` | **CONFIRMED** | Same 5 modified tracked files, 160 insertions / 19 deletions. |
| H3 Admin `/stats` calls missing backend endpoint | `grep` over backend | **CONFIRMED** | No `stats` route or method exists in `SharafWorkgroupsController.php`, `SharafWorkgroup*.php` services, or `index.php`. |
| P1.8.6 rehearsal DB state | MySQL key listing | **CONFIRMED** | Rehearsal DB has 138 tables, all four P1 tables, and unique keys `uk_sharaf_wg_active_member`, `uk_sharaf_wg_single_active_lead`, `uk_sharaf_wg_pending_app`, `uk_sharaf_wg_pending_inv`. |
| P1.8.6.1 disposable test DB | MySQL schema listing | **CONFIRMED** | `parlink_test_p1861_20261218_093739Z` is not present; it was dropped after the reported run. Reported 70/70 and 13/13 therefore remain report-only evidence until re-run (see `FREEBUFF_INDEPENDENT_TEST_EXECUTION_PLAN.md`). |
| Local code fixes for SEC-01/SEC-02 present at HEAD | Local source read | **PARTIALLY RESOLVED** | Local `SharafProfileController::isGlobalRoleAdmin()` (line 92) allows only `admin`, `network_secretary`, `coordinator`. Local `SharafInvitationService::respond()` (line 45) has transaction, locks, status/expiry/role/issue checks. Production still old. |
| Test portability fixes for backend tests | Diff inspection | **PARTIALLY RESOLVED** | Working-tree changes exist but are uncommitted; HEAD would still deploy non-portable test paths. |
| Legacy E2E expectation drift (M6) | No new changes | **CONFIRMED** | Unchanged. |
| Workgroup notifications absent | No new changes | **CONFIRMED** | Unchanged. |
| `parlink_web` and representatives have no Sharaf integration | No new changes | **CONFIRMED** | Unchanged. |
| WORCA_* documents absent | File listing | **CONFIRMED** | Still absent; `SHARAF_*` documents are the actual set. |

**Overall classification remains NOT PRODUCTION READY.**

---

## 2. Current Git and Production Baseline

| Item | Value |
|---|---|
| Branch / HEAD | `master` / `53fe88ec1f873685fab65e77e2f4e25b4c2be2af` |
| Remote | None |
| Production code baseline | Approximately commit `529a435` (2026-12-16 15:03), about 9 commits behind HEAD |
| Local commits after `529a435` | `d7c9950`, `9241e3a`, `23793a8`, `ebc1736`, `d9bd3c4`, `d7860b3`, `103e199`, `d73160f`, `53fe88e` |
| Production backend `/var/www/parlinkapp/parlink_backend/index.php` | 97,069 bytes; 2026-12-16 14:54; no workgroup routes |
| Production Admin `index.html` / `js/app.js` | 2026-12-09; no `sharaf-workgroups` references |
| Production DB | MySQL 8.0.46; `parlink` 134 tables; rows: workgroups 7, users 32, roles 16, issues 4 |
| Local PHP / Node / Flutter | PHP 8.2.12, Node v26.7.0, Flutter 3.50.2 (from prior audit) |
| Production config | `env=production`, `debug=false`, JWT secret set, CORS restricted (verified earlier, not changed) |

---

## 3. The Five Modified Tracked Files (Full Inspection)

All five are **uncommitted working-tree changes**. None were created by Freebuff. They must not be silently discarded; the handoff specifies how to preserve the `/stats` work before deciding.

### 3.1 `xampp/htdocs/parlink_backend/tests/SharafP0SecurityTest.php`

- **Git status:** `M` (modified, unstaged).
- **Diff summary:** 2 lines changed. `require_once __DIR__ . '/../api/Sharaf/SharafWorkspaceController.php'` becomes `api/sharaf/...`, and the same path fix in `file_get_contents()`.
- **Purpose:** Fix directory-name case. The real directory is `api/sharaf/`. Windows file systems are case-insensitive; Linux (production/test server) is case-sensitive.
- **Intentional:** Yes — portability fix for running on Linux.
- **Correct:** Yes.
- **Regression risk:** None. The old path fails on Linux with a fatal require error.
- **Recommendation:** **Retain and commit** (REM-004).
- **Dependencies:** `api/sharaf/SharafWorkspaceController.php` exists at that path.

### 3.2 `xampp/htdocs/parlink_backend/tests/SharafP11FoundationTest.php`

- **Git status:** `M`.
- **Diff summary:** +57/−? lines. Removes hardcoded `c:/Parlink/xampp/htdocs/parlink_backend/...` paths in the `promoteRole` subprocess script; resolves `$backendRoot = realpath(__DIR__ . '/..')`; adds preflight checks for 10 required files and `PHP_BINARY`; makes `config.local.php` optional in the subprocess; updates usage comment to `php tests/SharafP11FoundationTest.php`.
- **Purpose:** Make the security test runnable from any checkout location and on the Linux test host.
- **Intentional:** Yes — test infrastructure remediation.
- **Correct:** Yes, with one caveat: the subprocess loads `config/config.php` and optionally `config.local.php`, so the test writes to whatever database that config points to. The test itself does not assert `SELECT DATABASE()`. This is acceptable only when run with a staging/disposable `config.local.php` (see test plan); it is not a code defect in the test logic.
- **Regression risk:** Low. If `config.local.php` is absent, the test uses base `config.php` defaults (could point to a non-test DB). The isolation guard must be provided by the operator/staging layout.
- **Recommendation:** **Retain and commit**; add an explicit database-name guard requirement to the test execution plan (not necessarily a code edit).
- **Dependencies:** `api/sharaf/SharafProfileController.php`, `services/SharafProfileService.php`, models listed in the preflight array.

### 3.3 `xampp/htdocs/parlink_backend/tests/SharafP17IntegrationTest.php`

- **Git status:** `M`.
- **Diff summary:** Fixture inserts expanded. `sharaf_users` insert adds `organization, job_title, focus_area`; `sharaf_issues` insert adds `subtitle_fa, description_fa`.
- **Purpose:** Match NOT NULL columns present in the current schema under MySQL 8 strict mode.
- **Intentional:** Yes — fixture compatibility fix.
- **Correct:** Yes, provided current schema requires these columns. Verify with `SHOW COLUMNS` in the disposable test DB before running; if any added column is not required, the insert is still harmless.
- **Regression risk:** Low; affects only test fixtures.
- **Recommendation:** **Retain and commit** (REM-004).
- **Dependencies:** Workgroup tables created by P1.1–P1.4 in the test DB.

### 3.4 `xampp/htdocs/admin/js/modules/sharaf-workgroups.js`

- **Git status:** `M`; the file itself is tracked (`A` in commit `d7860b3`).
- **Diff summary:** +63 lines:
  - state adds `stats`, `loadingStats`, `statsError`;
  - `openDetail()` now `await loadStats()` after detail load;
  - new `loadStats()` calls `GET /api/sharaf/workgroups/${id}/stats`;
  - new `renderStatsPanel()` renders `memberCount`, `activeCount`, `pendingApplications`, `pendingInvitations` with loading/error states and a retry button;
  - module exports `loadStats`.
- **Purpose:** Add a workgroup statistics panel to the Admin detail view.
- **Intentional:** Yes, but **not reported in any handover or phase report**.
- **Correct as written:** The frontend handles failure safely (shows «آمار در دسترس نیست» and retry). However, the API contract is **not implemented** in the backend. A request to `/api/sharaf/workgroups/{id}/stats` matches no route in local `index.php` (all 28 workgroup routes at lines 1386–1417 were checked) and no method in `SharafWorkgroupsController.php`, `SharafWorkgroupApplicationService.php`, `SharafWorkgroupInvitationService.php`, or `SharafWorkgroupManagementService.php`. A grep for `stats` in those files returns nothing.
- **Where the request originates:** `loadStats()` in the Admin module, triggered on every `openDetail()` call.
- **Was a different endpoint intended?** Not determinable from the evidence. The closest existing data sources are `GET /api/sharaf/workgroups/{id}` (`active_members_count` only) and the list endpoints `.../applications?status=pending` and `.../invitations?status=pending`. No combined stats endpoint exists.
- **Frontend dependency:** Only the optional stats panel. The rest of the detail view still works if stats fail; the panel will consistently show the error state with a retry button in production.
- **Correct integration options:**
  1. **Recommended for P1 release (REM-005, option A):** revert the working-copy change to this file and its test, and archive the patch (for example `git diff > /tmp/...` or a local branch) for a later feature. Do not ship a panel that calls a non-existent endpoint.
  2. **Alternative (REM-005, option B):** implement a real backend endpoint `GET /api/sharaf/workgroups/{workgroup_id}/stats` in `SharafWorkgroupsController`, guarded by `assertCanManage` semantics (lead or global admin roles; non-manager gets 403), returning `{memberCount, activeCount, pendingApplications, pendingInvitations}` from `sharaf_workgroup_members`, `sharaf_workgroup_applications`, `sharaf_workgroup_invitations`. Then keep the Admin change and add a real HTTP-level test.
- **Regression introduced if shipped as-is:** Every Admin detail open produces one failing 404 request and a visible error state. This is a broken feature, not a security defect.
- **Recommendation:** Decide explicitly. Default recommendation is option A for the P1 release. Preserve the change before reverting.

### 3.5 `xampp/htdocs/admin/tests/sharaf_workgroups.test.mjs`

- **Git status:** `M`.
- **Diff summary:** +47 lines: adds a 9th test, `detail view loads and renders workgroup stats from /stats endpoint`, which mocks `global.fetch` for `/workgroups/7/stats` and asserts the rendered stats labels/numbers.
- **Purpose:** Unit-test the `/stats` panel added in 3.4.
- **Intentional:** Yes; **unreported** like 3.4.
- **Correctness:** The test is technically correct **for the mocked contract**, and this is exactly why it is misleading: it passes even though no backend route exists. It proves rendering, not integration.
- **Regression risk:** None to production; it raises the suite count from 8 to 9 without covering a real endpoint.
- **Recommendation:** Tie to 3.4: archive with option A, or keep with option B and add a real contract test.
- **Affected modules:** `xampp/htdocs/admin`, only the test runner.

---

## 4. Remediation Task Register

Severity classes:

- **P0** — Critical security or data-integrity blocker. Must be closed before any migration or deployment touching production.
- **P1** — Required for a production deployment of the P1 workgroup release.
- **P2** — Required for complete integration and acceptance (or explicit product deferral).
- **P3** — Quality, performance, or maintainability.

**Total tasks: 27** (P0: 3, P1: 12, P2: 6, P3: 6).

### 4.1 Summary Table

| ID | Pri | Task | Primary files / DB objects | Depends on | Complexity |
|---|---|---|---|---|---|
| REM-001 | P0 | Deploy verified global-role authorization fix (SEC-01) | `api/sharaf/SharafProfileController.php` | — | LOW |
| REM-002 | P0 | Deploy verified invitation acceptance validation fix (SEC-02) | `services/SharafInvitationService.php`, `api/sharaf/SharafInvitationsController.php`, `models/SharafInvitation.php` | — | LOW |
| REM-003 | P0 | Fresh verified pre-migration backup and isolated restore proof | Production backup dir; MySQL `parlink` | — | MEDIUM |
| REM-004 | P1 | Commit portable backend test fixes | 3 test files (3.1–3.3) | — | LOW |
| REM-005 | P1 | Resolve unreported Admin `/stats` change | `admin/js/modules/sharaf-workgroups.js`, `admin/tests/sharaf_workgroups.test.mjs` (+ optional backend stats endpoint) | — | LOW (A) / MEDIUM (B) |
| REM-006 | P1 | Rehearse P1.1–P1.4 migrations on a fresh production clone | 4 migration scripts; clone DB | REM-003 | MEDIUM |
| REM-007 | P1 | Apply P1.1–P1.4 migrations to production `parlink` | MySQL `parlink`; 4 migration scripts | REM-003, REM-006 | MEDIUM |
| REM-008 | P1 | Deploy P1 backend files and routes | backend deploy set (manifest) | REM-001, REM-002, REM-007 | MEDIUM |
| REM-009 | P1 | Deploy Admin module and wiring | `admin/index.html`, `admin/js/app.js`, `admin/js/modules/sharaf-workgroups.js` | REM-005, REM-008 | LOW |
| REM-010 | P1 | Post-deploy production verification (routes, schema, authz negatives) | Production HTTP + MySQL | REM-007, REM-008, REM-009 | MEDIUM |
| REM-011 | P1 | Build and publish Flutter client artifacts | `parlink/lib/features/sharaf/**`, build outputs | REM-008, REM-010 | MEDIUM |
| REM-012 | P1 | Separate runtime and migration database privileges (SEC-03) | MySQL grants; prod config | REM-007 | MEDIUM |
| REM-013 | P1 | Rotate/relocate local secrets and ignore `deploy-tooling/` (SEC-04) | local config, `.gitignore`, `deploy-tooling/` | — | LOW |
| REM-014 | P1 | Make JWT secret fail closed (SEC-06) | `middleware/SharafAuthMiddleware.php` | REM-008 | LOW |
| REM-015 | P1 | Automated verified backup schedule + retention + off-host + restore drill (SEC-07) | cron/systemd timer; backup dir | REM-003 | MEDIUM |
| REM-016 | P2 | Real HTTP integration test suite against real router/middleware/DB | new backend test scripts | REM-007, REM-008 | HIGH |
| REM-017 | P2 | Execute real E2E acceptance and record evidence | E2E plan | REM-010, REM-011 | HIGH |
| REM-018 | P2 | Resolve Admin-without-Sharaf-profile invitation limitation | `SharafWorkgroupInvitationService::createInvitation`, Admin flow | REM-005 decision | MEDIUM |
| REM-019 | P2 | Workgroup notifications | services/controller, notification infra | REM-008 | HIGH |
| REM-020 | P2 | Reconcile legacy collaboration test/API expectation drift | `tests/test_sharaf_collaborations_end_to_end.php`, legacy service | REM-002 | LOW |
| REM-021 | P2 | Clone database lifecycle and cleanup (SEC-05) | MySQL `parlink_restore_*`, `parlink_rehearsal_*`, future clones | REM-006, REM-007 | LOW |
| REM-022 | P3 | Clean Flutter analyze warnings/deprecations (M4) | `parlink/lib/features/sharaf/**`, test files | — | LOW |
| REM-023 | P3 | Reconcile and version documentation (M5, M8) | `SHARAF_*.md`, handover report, Git | — | LOW |
| REM-024 | P3 | Performance and abuse hardening | `SharafWorkgroupApplicationService::listWorkgroups`, router/rate limiting | REM-008 | MEDIUM |
| REM-025 | P3 | Obtain formal confirmation of legacy AI credential revocation (SEC-08) | Security records | — | LOW |
| REM-026 | P3 | Decide and scope `parlink_web` and representatives Sharaf integration | `parlink_web/lib`, `representatives/lib`, `representatives_web/lib` | Product decision | HIGH |
| REM-027 | P3 | Dead code and demo-data cleanup | Orphaned screens/data identified earlier | — | LOW |

---

## 5. Task Details

Each task lists location, root cause, required change, dependencies, acceptance criteria, tests, deployment requirement, rollback, complexity. Detailed specifications for REM-001/002 are in `FREEBUFF_SECURITY_REMEDIATION_SPEC.md`; REM-006/007 in `FREEBUFF_DATABASE_MIGRATION_PLAN.md`; REM-016/017 in the test and E2E plans.

### REM-001 — Deploy SEC-01 fix (P0, LOW)
- **File:** `xampp/htdocs/parlink_backend/api/sharaf/SharafProfileController.php` (local HEAD has fix: `isGlobalRoleAdmin()` line 92, `listUsers()` line 98, `promoteRole()` line 117).
- **Root cause:** Deployed production controller (2026-11-24) treats `workgroup_lead` as authorized for global user listing and global role changes at lines 95 and 115.
- **Change:** Deploy the local HEAD controller (and verify no local regression in allowed role list). No new code is needed; deployment plus verification is the task. Optionally remove `workgroup_lead` from the local allowed-role change list only if product confirms; the current fix keeps only `admin`, `network_secretary`, `coordinator` as global admins.
- **Dependencies:** Preceded by REM-003 if deployed together with migration; can be deployed before migrations as an urgent standalone security fix because it needs no schema change. If deployed standalone, production `index.php` route lines for these endpoints already exist (1418–1419).
- **Acceptance:** Production file matches local HEAD content hash; live `GET /api/sharaf/admin/users` with a `workgroup_lead` token returns 403; `POST /api/sharaf/admin/users/role` with `workgroup_lead` returns 403 and the target role in DB is unchanged; admin/coordinator/network_secretary behavior preserved.
- **Tests:** Negative authorization tests (see security spec), executed against staging and then as non-mutating checks against production.
- **Rollback:** Restore the prior production file from the pre-deploy backend backup; no DB change involved.
- **Complexity:** LOW.

### REM-002 — Deploy SEC-02 fix (P0, LOW)
- **Files:** `services/SharafInvitationService.php` (local `respond()` line 45), `api/sharaf/SharafInvitationsController.php`, `models/SharafInvitation.php`.
- **Root cause:** Deployed service accepts invitations without status/expiry/role/issue/workgroup checks, without transaction/row locks, and forwards internal error text.
- **Change:** Deploy local HEAD versions. They need no schema change for the legacy tables.
- **Dependencies:** none for legacy behavior; independent of P1 migrations.
- **Acceptance:** Production file content hashes match local HEAD; acceptance of a closed/expired/role-incompatible invitation returns 409/410/403 respectively and awards no points; repeated acceptance returns 409; concurrent acceptance yields one success and one 409 without duplicate points.
- **Tests:** Backend `SharafP11FoundationTest` (16/16) and dedicated negative HTTP/DB checks in the security spec.
- **Rollback:** Restore the three files from pre-deploy backend backup.
- **Complexity:** LOW.

### REM-003 — Pre-migration fresh backup gate (P0, MEDIUM)
- **Objects:** Production MySQL `parlink`; `/var/backups/parlinkapp`.
- **Root cause:** Existing backup is from 2026-12-16; live writes since then are not captured; no automated backup.
- **Change:** Create a fresh `mysqldump --single-transaction --routines --triggers --events --hex-blob` (or the established equivalent used for the P1.8.5 backup) archive, generate `.sha256`, verify `sha256sum -c` and `gzip -t`, restore into a fresh isolated DB, compare table count (134) and key row counts (workgroups 7, users 32, roles 16, issues 4), record backup path, size, checksum, timestamp, and operator in the deployment log.
- **Dependencies:** none.
- **Acceptance:** Fresh archive exists immediately before migration, checksum verified, isolated restore confirmed usable, evidence recorded.
- **Tests:** Restore verification only (no production writes).
- **Deployment requirement:** Must complete immediately before REM-007. A stale backup fails this gate.
- **Rollback:** N/A (backup is the rollback artifact).
- **Complexity:** MEDIUM.

### REM-004 — Commit portable backend test fixes (P1, LOW)
- **Files:** 3.1–3.3.
- **Root cause:** Test fixes exist only in working tree; HEAD-based test runs and Linux runners fail or diverge from reported evidence.
- **Change:** Review and commit the three test files only, with a message describing portability/fixture fixes. Do not mix with Admin `/stats`.
- **Dependencies:** none.
- **Acceptance:** `git status` shows these three files clean; `git diff HEAD` empty for them; tests still pass in disposable DB.
- **Tests:** See test plan (70/70 + 13/13 re-run).
- **Rollback:** `git revert` of the commit.
- **Complexity:** LOW.

### REM-005 — Resolve Admin `/stats` change (P1, LOW/MEDIUM)
- **Files:** `admin/js/modules/sharaf-workgroups.js`, `admin/tests/sharaf_workgroups.test.mjs`; backend if option B.
- **Root cause:** Unreported, uncommitted frontend feature calling an endpoint that does not exist.
- **Change:** Capture the current patch first (e.g. `git diff -- admin/js/modules/sharaf-workgroups.js admin/tests/sharaf_workgroups.test.mjs > stats-panel.patch` outside the repo or in a clearly untracked archive). Then choose:
  - Option A (recommended): revert both files to HEAD (`git checkout -- <files>` after archiving patch) so the deployed Admin matches the audited backend.
  - Option B: implement `GET /api/sharaf/workgroups/{workgroup_id}/stats` in backend with manager authorization, plus HTTP test; keep frontend and test, commit both.
- **Dependencies:** Option B needs REM-007/REM-008 in local code first.
- **Acceptance:** Deployed Admin detail view issues no request to a non-existent route; test count matches the chosen option (8/8 for A, 9/9 mocked + 1 real HTTP test for B); working tree clean for these files.
- **Tests:** `node --test tests/sharaf_workgroups.test.mjs`; for B, real HTTP request returns 200 for lead/global admin, 403 for member, 404 for unknown workgroup.
- **Rollback:** Restore patch and revert commit.
- **Complexity:** LOW (A) / MEDIUM (B).

### REM-006 — Isolated migration rehearsal on fresh production clone (P1, MEDIUM)
- **Change:** Clone the fresh backup into a new database named `parlink_rehearsal_p1_<UTCstamp>`; point a staging copy of the backend (not production) at it; run `run_sharaf_p1_1_migration.php` through `_1_4` in order; record outputs; run verification queries (see migration plan); run backend suites if desired on another disposable clone.
- **Dependencies:** REM-003.
- **Acceptance:** 138 tables; all four tables and all four unique keys present; row counts preserved; idempotent re-run produces no errors and no changes.
- **Tests:** Migration verification queries; optional full backend suite on separate clone.
- **Deployment requirement:** Must succeed before REM-007.
- **Rollback:** Drop rehearsal DB (after recording).
- **Complexity:** MEDIUM.

### REM-007 — Apply migrations to production (P1, MEDIUM)
- **Change:** Run P1.1–P1.4 in order against `parlink` during a maintenance window, with target-DB confirmation immediately before each script (`SELECT DATABASE()`), capturing output. Because migrations are DDL and auto-commit, no transaction rollback is possible.
- **Dependencies:** REM-003, REM-006.
- **Acceptance:** `parlink` = 138 tables; expected columns/keys present; rows 7/32/16/4 unchanged; backend smoke returns expected responses instead of 500.
- **Tests:** Post-migration verification queries.
- **Deployment requirement:** Immediately after REM-003; freeze writes during migration if feasible.
- **Rollback:** Restore pre-migration backup into a fresh DB and swap (documented in migration plan). Data loss risk = writes since backup.
- **Complexity:** MEDIUM.

### REM-008 — Deploy P1 backend files (P1, MEDIUM)
- **Change:** Deploy the manifest in `FREEBUFF_PRODUCTION_DEPLOYMENT_MANIFEST.md`: new controller/services/migration scripts, modified `index.php`, `bootstrap.php`, `middleware/SharafAuthMiddleware.php`, models, invitation controller/service, profile controller, `database/sharaf_schema.sql`. Never overwrite production `config/config.local.php`, uploads, or environment files.
- **Dependencies:** REM-001, REM-002, REM-007.
- **Acceptance:** Production files match expected hashes; `php -l` passes on server; live route probes return expected codes (200/401); no 404 for P1 routes.
- **Tests:** PHP lint, live smoke, authz negative checks.
- **Rollback:** Restore backend files from pre-deploy snapshot made by the deployment procedure.
- **Complexity:** MEDIUM.

### REM-009 — Deploy Admin module (P1, LOW)
- **Change:** Deploy `admin/index.html`, `admin/js/app.js`, `admin/js/modules/sharaf-workgroups.js` (per REM-005 decision) plus any static assets required.
- **Dependencies:** REM-005, REM-008.
- **Acceptance:** `/admin/js/modules/sharaf-workgroups.js` returns 200; `admin/index.html` references it; menu entry visible; authenticated Admin can open module; 401/403 handled.
- **Rollback:** Restore prior Admin files from pre-deploy backup.
- **Complexity:** LOW.

### REM-010 — Post-deploy production verification (P1, MEDIUM)
- **Change:** Execute the verification section of the deployment manifest: HTTP probes (public, 401, 403, 404), schema checks, admin module check, log check for PHP errors.
- **Dependencies:** REM-007, REM-008, REM-009.
- **Acceptance:** All checks pass; recorded evidence; no new PHP fatal errors in logs.
- **Complexity:** MEDIUM.

### REM-011 — Flutter client build and release (P1, MEDIUM)
- **Change:** Rebuild the Flutter client from HEAD with the workgroup files (`parlink/lib/features/sharaf/**` listed in manifest), run tests/analyze (with exit codes), produce release artifacts (APK/AAB and web build if `/app` is built from `parlink`), deploy web artifacts if applicable, distribute mobile build. Confirm which local project produces `/app` and `/reps` before replacing anything (unresolved question RQ-01).
- **Dependencies:** REM-008, REM-010.
- **Acceptance:** Fresh artifact built from HEAD; version identified; web asset updated if in scope; recorded checksums; mobile distribution channel recorded.
- **Tests:** Flutter tests 55/55; `flutter analyze` exit code recorded; release build exit 0.
- **Rollback:** Keep previous artifact; restore prior web build directory.
- **Complexity:** MEDIUM.

### REM-012 — DB privilege separation (P1, MEDIUM)
- **Change:** Create dedicated migration account with DDL privileges; grant runtime user only `SELECT, INSERT, UPDATE, DELETE` on `parlink.*`; ensure the runtime connection uses the restricted account; test migrations still work under migration account; document credentials outside chat.
- **Dependencies:** REM-007.
- **Acceptance:** `SHOW GRANTS` shows runtime user without DDL; application smoke still works; migration script run by migration account succeeds on a clone.
- **Rollback:** Re-grant previous privileges if the application breaks.
- **Complexity:** MEDIUM.

### REM-013 — Local secrets hygiene (P1, LOW)
- **Change:** Rotate the AI API key stored in local ignored `config.local.php` if it was ever shared; move secrets out of workspace or ensure ignored; add `deploy-tooling/` to `.gitignore` (or remove secret files from it); verify `git ls-files` contains no secret files; confirm `.deploy-secrets` and `GapGPT API Key.txt` stay ignored.
- **Dependencies:** none.
- **Acceptance:** `git check-ignore` confirms `deploy-tooling/env.prod` (or folder) ignored; `git ls-files` has no secret path; rotation recorded without secret values.
- **Rollback:** N/A.
- **Complexity:** LOW.

### REM-014 — JWT secret fail closed (P1, LOW)
- **Change:** In `middleware/SharafAuthMiddleware.php` lines 49 and 131, remove the `'parlink-secret'` fallback; if `config['jwt']['secret']` is missing/empty, emit 401/500 configuration error and refuse to authenticate. Add a unit/negative check. Note: this changes local code; production has secret set, so behavior is unchanged there.
- **Dependencies:** REM-008 for deployment.
- **Acceptance:** Code has no literal fallback; with secret missing, authenticate returns error; with secret present, existing tests pass.
- **Rollback:** Restore previous middleware.
- **Complexity:** LOW.

### REM-015 — Automated backup schedule (P1, MEDIUM)
- **Change:** Add a scheduled job (cron/systemd timer) for daily `mysqldump --single-transaction` with checksum, gzip integrity check, retention (e.g. 14–30 days), off-host copy, failure notification, and a documented restore drill. Keep pre-migration backups separate.
- **Dependencies:** REM-003.
- **Acceptance:** Job installed and visible in cron listing; at least one automatically produced archive verifies; restore drill documented.
- **Rollback:** Remove cron entry.
- **Complexity:** MEDIUM.

### REM-016 — Real HTTP integration suite (P2, HIGH)
- See `FREEBUFF_INDEPENDENT_TEST_EXECUTION_PLAN.md` section on HTTP tests. Adds scripts that start the PHP app (or call `index.php` through a real HTTP server) against a disposable DB and exercise the 28 endpoints, auth, status codes, JSON shape. No mocks.
- **Acceptance:** All scenarios in test plan pass; no direct service calls in the new suite.
- **Complexity:** HIGH.

### REM-017 — Real E2E acceptance (P2, HIGH)
- Execute `FREEBUFF_E2E_ACCEPTANCE_TEST_PLAN.md` on staging (recommended) with real accounts and evidence; run only safe smoke checks on production.
- **Acceptance:** Every scenario passes with recorded HTTP/DB/UI evidence; defects found are filed and fixed.
- **Complexity:** HIGH.

### REM-018 — Admin-without-Sharaf-profile invitation limitation (P2, MEDIUM)
- **Root cause:** `SharafWorkgroupInvitationService::createInvitation()` rejects virtual admin (`id <= 0`) with 422 because `inviter_user_id` FK references `sharaf_users`.
- **Change:** Product/technical decision: either link admin accounts to a `sharaf_users` row, or add a system/service inviter identity, or allow admin panel to perform equivalent action via a designated user. Must preserve audit attribution. If deferred, document as accepted limitation.
- **Acceptance:** Chosen behavior implemented and tested, or written deferral signed off.
- **Complexity:** MEDIUM.

### REM-019 — Workgroup notifications (P2, HIGH)
- **Root cause:** No notification calls exist in workgroup services/controller.
- **Change:** Define events (application submitted/approved/rejected, invitation created/accepted/declined/revoked, role change, suspension/restore, leadership transfer, archive). Integrate with existing notification mechanism if present; otherwise document deferral.
- **Acceptance:** Events produce persisted notification records where mechanism exists; tests cover event emission; no duplicate notifications on retries.
- **Complexity:** HIGH.

### REM-020 — Legacy collaboration drift (P2, LOW)
- **Root cause:** Legacy E2E test expects idempotent acceptance 200; P1.1 returns 409. Production runs old code today; after REM-002 production behavior changes.
- **Change:** Update legacy test expectations to the new contract (or make service behavior configurable only if product requires idempotency); document API change in release notes; re-run legacy collaboration tests in disposable DB.
- **Dependencies:** REM-002.
- **Acceptance:** Legacy test suite passes against new code or documented differences are approved; no unintended change to non-invitation legacy flows.
- **Complexity:** LOW.

### REM-021 — Production clone DB lifecycle/cleanup (P2, LOW)
- **Change:** After acceptance, archive or drop `parlink_restore_p185_20261216_133435Z`, `parlink_rehearsal_p186_20261216_154500Z`, and any rehearsal/test clones; document owner, retention, access. Keep at least the pre-migration backup file (not necessarily the DB clone).
- **Dependencies:** REM-006, REM-007, REM-017.
- **Acceptance:** Only required DBs remain or retention is documented; no data clones left ad hoc.
- **Complexity:** LOW.

### REM-022 — Flutter analyze cleanup (P3, LOW)
- 76 issues: deprecated `material.dart` infos, ≥4 `override_on_non_overriding_member` warnings in test files. Fix warnings; record exact `flutter analyze` exit code.
- **Complexity:** LOW.

### REM-023 — Documentation reconciliation (P3, LOW)
- `SHARAF_*` reports untracked; `WORCA_*` requested files absent; handover contains contradictions (clean tree, separate repos, next step P1.8.6 after it ran). Correct handover to live evidence or create the requested named docs; commit or archive reports; record security fixes and deployment evidence.
- **Complexity:** LOW.

### REM-024 — Performance and abuse hardening (P3, MEDIUM)
- N+1 in `SharafWorkgroupApplicationService::listWorkgroups()`; no rate limiting on public workgroup reads or apply endpoint; correlated count in detail. Measure first, optimize with indexes/queries, add rate limiting at router/nginx layer if available.
- **Complexity:** MEDIUM.

### REM-025 — Legacy AI credential revocation confirmation (P3, LOW)
- Obtain written confirmation from issuer; store with security records (no secret values in repo). Carried from `SHARAF_P0_3_FINAL_SECURITY_GATE.md`.
- **Complexity:** LOW.

### REM-026 — Scope `parlink_web` and representatives (P3, HIGH)
- 0 Sharaf references. Decide: implement (new work, larger scope), or formally declare out of scope for this release in handover. Update feature matrix accordingly.
- **Complexity:** HIGH.

### REM-027 — Dead code and demo-data cleanup (P3, LOW)
- Remove or wire orphaned screens (e.g. `SharafSchoolMissionScreen` noted in `SHARAF_CURRENT_STATE.md`), clean demo data, verify no route references broken UI.
- **Complexity:** LOW.

---

## 6. Dependency-Aware Execution Sequence

Waves must be executed in order; within a wave tasks may run in parallel where files do not overlap.

| Wave | Tasks | Gate to pass before next wave |
|---|---|---|
| W0 — Preconditions | REM-004, REM-005, REM-013, REM-001 code verification, REM-002 code verification | Clean reproducible HEAD; `/stats` resolved; no secret exposure; local fixes confirmed |
| W1 — Production security hotfix (optional early) | REM-001, REM-002, REM-015 can be deployed standalone with a fresh backup (REM-003) | Live 403 negative checks pass; backup verified |
| W2 — Migration readiness | REM-003, REM-006 | Fresh verified backup + isolated rehearsal succeed; 138-table schema verified |
| W3 — Production migration and backend | REM-007 → REM-008 (include REM-014) → REM-010 | Live P1 routes no longer 404; schema verified; authz negatives pass; no fatal logs |
| W4 — Admin and client | REM-009, REM-011 | Admin module 200; Flutter tests/build pass |
| W5 — Hardening and acceptance | REM-012, REM-016, REM-017, REM-020 | HTTP integration suite passes; E2E evidence complete; runtime user least privilege |
| W6 — Completion and cleanup | REM-018, REM-019, REM-021, REM-022, REM-023, REM-024, REM-025, REM-026, REM-027 | All accepted or explicitly deferred with owner/date |

Note: If production security risk must be removed before W2 is ready, run W1 with REM-003 backup first. The same pre-deploy backup can serve as the rollback point for REM-001/002; a **new** backup is still required immediately before REM-007.

---

## 7. Definition of "Remediation Complete"

Completion requires all of:

1. All P0 and P1 tasks closed, with the P2 tasks closed or formally deferred by the product owner.
2. Working tree clean or every remaining change explicitly listed and approved; tests reproducible from HEAD.
3. Production `parlink` has 138 tables, all P1 constraints, and verified least-privilege runtime account.
4. Production serves all 28 workgroup routes with expected auth and authorization; Admin module loads; Flutter artifact published.
5. Live verification confirms SEC-01 and SEC-02 are fixed (negative tests).
6. Fresh pre-migration backup exists and was verified; automated scheduled backup is active; restore drill recorded.
7. Real HTTP integration tests and E2E acceptance scenarios have recorded evidence of passing, run in an isolated environment, with only safe smoke checks on production.
8. A written deployment record exists with file hashes, migration outputs, backup checksum, and post-deploy verification results.

---

## 8. Open Questions for the User (Decisions Only)

| ID | Question | Why it matters | Default if unanswered |
|---|---|---|---|
| Q1 | Admin `/stats` panel: remove for P1 (option A) or implement backend endpoint (option B)? | Determines REM-005 scope and Admin redeploy content. | Option A (remove and archive patch). |
| Q2 | Is `parlink_web` / representatives Sharaf integration in scope for this release? | REM-026 can be a large new build. | Out of scope for P1; document deferral. |
| Q3 | Workgroup notifications: implement now or explicitly defer? | REM-019 depends on existing notification infrastructure scope. | Defer with documented limitation. |
| Q4 | Admin accounts without a Sharaf profile: allow invitations via designated system identity, or keep 422 limitation? | REM-018 changes authorization model slightly; needs product acceptance. | Keep limitation and document. |
| Q5 | Maintenance window and write freeze for REM-007? | DDL auto-commits; rollback = restore backup and loses writes after backup. | Short window with write freeze and immediate backup. |
| Q6 | Which local project/build produces production `/app` and `/reps` static bundles? | Required to deploy REM-011 without overwriting the wrong site. | Verify from existing build config/deploy records before deploying; do not guess. |

Anything not listed as a decision above has enough evidence in the repository and reports for WorCA to proceed without further clarification.


---

## 9. Execution Status Update — 2026-12-19

All P0 and P1 production tasks were executed against HEAD commits `d73cc8e` (runtime) and `197b5c1` (tests). Evidence is in `FREEBUFF_EXECUTION_LOG.md`, `FREEBUFF_PRODUCTION_DEPLOYMENT_LOG.md`, `FREEBUFF_INDEPENDENT_TEST_EXECUTION_PLAN.md`, `FREEBUFF_FINAL_E2E_ACCEPTANCE_REPORT.md`, and `FREEBUFF_TEST_VERIFICATION_REPORT.md` (remediation section).

| ID | Pri | Status | Result |
|---|---|---|---|
| REM-001 | P0 | COMPLETED / PRODUCTION VERIFIED | Fixed controller deployed; live `workgroup_lead` GET users/POST role → 403, role unchanged |
| REM-002 | P0 | COMPLETED / PRODUCTION VERIFIED | Hardened service/controller/model deployed; expiry/status/duplicate/concurrency verified via backend tests and real HTTP on disposable DB |
| REM-003 | P0 | COMPLETED | Fresh verified backup, restore proof, rehearsal gate; daily automated backup added |
| REM-004 | P1 | COMPLETED | Committed `a3afd3d`; backend suites pass on MySQL 8.0.46 |
| REM-005 | P1 | COMPLETED | Option B: real authorized `GET .../stats` endpoint implemented; Admin panel kept; Admin tests 9/9; HTTP tests pass |
| REM-006 | P1 | COMPLETED | Rehearsal on fresh production clone: 138 tables, keys verified, idempotent re-run |
| REM-007 | P1 | COMPLETED / PRODUCTION VERIFIED | P1.1–P1.4 applied to `parlink`; 138 tables; invariants 13/13 |
| REM-008 | P1 | COMPLETED / PRODUCTION VERIFIED | Backend files deployed; `php -l` clean; live routes 200/401 |
| REM-009 | P1 | COMPLETED / PRODUCTION VERIFIED | Admin index/app/module deployed; module 200; wiring present |
| REM-010 | P1 | COMPLETED | Live probes, hashes, SEC-01 negative, logs, config untouched |
| REM-011 | P1 | PARTIAL | `flutter build apk --release` exit 0, artifact 166,675,253 bytes, SHA-256 `1eb2cb8f…`; device distribution and real-device install not verified; `/app` and `/reps` confirmed from `parlink_web`/`representatives_web` (no Sharaf scope) |
| REM-012 | P1 | COMPLETED / PRODUCTION VERIFIED | Runtime user now SELECT/INSERT/UPDATE/DELETE only; smoke passes |
| REM-013 | P1 | PARTIAL | `deploy-tooling/` + baseline ignored; key rotation requires provider access (owner action) |
| REM-014 | P1 | COMPLETED / DEPLOYED | JWT fallback removed; production has secret; deployed |
| REM-015 | P1 | COMPLETED (off-host pending) | Backup script + cron installed, verified run, 14-day retention; off-host copy needs destination |
| REM-016 | P2 | COMPLETED | Real HTTP+MySQL suite 52/52 |
| REM-017 | P2 | PARTIAL | API-level real HTTP E2E S01–S13 pass; browser/device click-through not automated |
| REM-018 | P2 | COMPLETED | Policy verified: virtual admin invitation create 422 (no synthetic user); stats allowed |
| REM-019 | P2 | DEFERRED | No safe compatible Sharaf notification target in existing architecture; limitation documented |
| REM-020 | P2 | COMPLETED | Legacy expectation updated; suite 9/9 |
| REM-021 | P2 | COMPLETED | Old + disposable clones dropped, grants revoked, backups kept |
| REM-022 | P3 | COMPLETED | Flutter analyze: 0 errors, 0 warnings; 72 info deprecation notices remain documented |
| REM-023 | P3 | COMPLETED | Execution, deployment, feature, test, E2E and completion reports written |
| REM-024 | P3 | DEFERRED | Performance/rate-limit hardening not implemented (P3, documented) |
| REM-025 | P3 | OPEN (owner) | Issuer revocation confirmation still required |
| REM-026 | P3 | COMPLETED | Scope decision documented: `parlink_web`/representatives contain no Sharaf module |
| REM-027 | P3 | DEFERRED | Orphaned-screen/demo cleanup not performed (P3) |

**Classification update:** The audited blockers (SEC-01, SEC-02, P1 deployment, migrations, genuine HTTP verification, backup automation, privilege separation) are resolved and verified. The project is operationally deployed with the limitations listed above; it is not claimed 100% complete on ownership/distribution items.
