# Parlink — WorCA Execution Handoff

**Prepared:** 2026-12-19 by Freebuff (independent auditor, read-only)
**Audience:** WorCA or any autonomous engineering agent executing remediation.
**Goal:** Execute the P1 workgroup release and the P0/P1 security fixes to a verified production-ready state, following an evidence-based, ordered procedure. No ambiguity should remain before remediation starts.

**Read these first, in this order:**

1. `FREEBUFF_REMEDIATION_MASTER_PLAN.md` — task register, 27 tasks, dependency waves, open questions.
2. `FREEBUFF_SECURITY_REMEDIATION_SPEC.md` — SEC-01/SEC-02 exact scope, policy, required negative tests.
3. `FREEBUFF_PRODUCTION_DEPLOYMENT_MANIFEST.md` — exact file manifest, order, verification, rollback.
4. `FREEBUFF_DATABASE_MIGRATION_PLAN.md` — migration gates, scripts, verification queries, recovery.
5. `FREEBUFF_INDEPENDENT_TEST_EXECUTION_PLAN.md` — how to run and prove tests.
6. `FREEBUFF_E2E_ACCEPTANCE_TEST_PLAN.md` — real end-to-end scenarios and evidence.
7. Original audit reports (`FREEBUFF_INDEPENDENT_FINAL_AUDIT_REPORT.md` and companions) for background evidence.

---

## 1. Current Verified State (Starting Point)

- Local repo: `C:\Parlink`, branch `master`, HEAD `53fe88ec1f873685fab65e77e2f4e25b4c2be2af`; **no Git remote**.
- Working tree has exactly 5 modified tracked files (uncommitted):
  - `xampp/htdocs/parlink_backend/tests/SharafP0SecurityTest.php` — case-fix path.
  - `xampp/htdocs/parlink_backend/tests/SharafP11FoundationTest.php` — portable paths.
  - `xampp/htdocs/parlink_backend/tests/SharafP17IntegrationTest.php` — fixture columns.
  - `xampp/htdocs/admin/js/modules/sharaf-workgroups.js` — adds `/stats` call to a non-existent endpoint.
  - `xampp/htdocs/admin/tests/sharaf_workgroups.test.mjs` — mocks the missing `/stats` endpoint.
- Local HEAD already contains the corrected `SharafProfileController.php` (global-role admin gate) and hardened `SharafInvitationService.php` / `SharafInvitationsController.php` / `SharafInvitation.php`. Do not "re-fix" what is already fixed; verify and deploy it.
- Production (`parlinkapp.ir`, `/var/www/parlinkapp`) is approximately commit `529a435`:
  - 134 tables in `parlink`; no P1 tables.
  - No P1 backend controller/services/routes/migration files; Admin module absent; `/admin` files from 2026-12-09.
  - Live `GET /api/sharaf/workgroups` and `/workgroups/applications/my` return 404; `/api/sharaf/issues` returns 200.
  - Production `SharafProfileController.php` still vulnerable: `workgroup_lead` allowed at lines 95 and 115.
  - Production `SharafInvitationService.php` still unvalidated: `respond()` line 45, no expiry/status/transaction/locks.
  - Backup `/var/backups/parlinkapp/parlink_full_p185_20261216_133435Z.sql.gz` SHA-256 `917705fe34b6bc248e4b9f1b3838ee845f2120cab3bd8ff024f3079f84302411`; no automated backup cron.
  - `parlink_user@localhost` has `ALL PRIVILEGES ON parlink.*`.
  - Rehearsal DB `parlink_rehearsal_p186_20261216_154500Z` has 138 tables and all P1 keys; restore DB `parlink_restore_p185_20261216_133435Z` has 134.
- Classification remains **NOT PRODUCTION READY** until every P0/P1 task is closed and verified.

---

## 2. What Must Never Be Changed

- Do not edit production `config/config.local.php` (values, DB target, JWT secret, CORS).
- Do not deploy local `config.local.php`, `.deploy-secrets`, `deploy-tooling/`, `GapGPT API Key.txt`, or any secret file.
- Do not overwrite/delete production `uploads/`, `storage/` data, nginx/systemd config, or existing backups.
- Do not run any database-mutating test or script against production `parlink` (migrations are the only intended writes to `parlink`, under the gates below).
- Do not deploy test files or docs into the production webroot.
- Do not force-push, reset, or rewrite Git history; do not commit secrets.
- Do not drop existing backups or production data clones before REM-021 criteria.
- Do not "fix" legacy issue-level collaboration behavior by reverting the SEC-02 validation; the new 409/410 behavior is intentional.
- Do not ship the Admin `/stats` change against a missing endpoint.
- Do not weaken tests or assertions to make them pass.

## 3. Local Modifications to Preserve

Before any revert/commit:

1. Save the `/stats` patch: `git diff -- xampp/htdocs/admin/js/modules/sharaf-workgroups.js xampp/htdocs/admin/tests/sharaf_workgroups.test.mjs > C:\Parlink\stats_panel_work.patch` (or store outside the repo) and record its location. Then apply REM-005 decision (Q1).
2. Commit the three backend test files separately (REM-004), with a message explaining path portability and fixture alignment. Do not mix them with the `/stats` change.
3. If Q1 chooses option B (implement `/stats`), keep the Admin change, add the backend endpoint and real HTTP test, and commit both together.
4. If Q1 chooses option A (default recommendation), revert both Admin files to HEAD after saving the patch and note the location in the handoff log.
5. Ensure `git status --short` shows no unexpected tracked modifications before running tests or deploying. Tests must be reproducible from a clean HEAD.

---

## 4. Ordered Execution Procedure

### Phase 0 — Preconditions (no production change)

1. Read Q1–Q6 in `FREEBUFF_REMEDIATION_MASTER_PLAN.md` §8. Ask the product owner only if a decision is needed (Q1–Q6 are listed there). Defaults are stated; do not block on decisions that have defaults unless the owner overrides.
2. Execute REM-004 (commit test fixes) and REM-005 (archive/revert or implement `/stats`).
3. Execute REM-013 (secrets hygiene): rotate if needed; add `deploy-tooling/` or its secret files to `.gitignore`; confirm `git ls-files` has no secret files.
4. Review REM-014 JWT fail-closed change and apply it in local code (commit). Verify production has `jwt.secret` set (do not print it).
5. Review local HEAD fixes for REM-001/REM-002. Pre-check on a disposable clone: `SHOW COLUMNS FROM sharaf_invitations` includes columns referenced by the local model/service (especially `expires_at`, `target_role_id`). If missing, STOP and resolve before deploying REM-002.
6. Run local checks from committed HEAD:
   - PHP lint across backend → 0 failures.
   - `node --test tests/sharaf_workgroups.test.mjs` in `xampp/htdocs/admin` → 8/8 (option A) or 9/9 (option B).
   - `flutter test test/sharaf_workgroup_management_test.dart test/features/sharaf` in `parlink` → 55/55.
   - `flutter analyze ...` with explicit exit code recorded.
7. Confirm the full task list: **27 tasks** (3 P0, 12 P1, 6 P2, 6 P3).

**Gate G0:** Clean working tree (or listed only), `/stats` resolved, tests runnable from HEAD, no secrets at risk.

### Phase 1 — Backup and rehearsal (REM-003, REM-006)

1. Create fresh backup of `parlink` immediately before migration; name `parlink_full_p1_<UTCstamp>.sql.gz`; mode 600 under `/var/backups/parlinkapp`.
2. Compute and store `.sha256`; verify `sha256sum -c` and `gzip -t`.
3. Restore into fresh isolated DB; verify 134 tables and row counts 7/32/16/4; confirm readable.
4. Clone into a new rehearsal DB; stage backend from committed HEAD with its own `config.local.php` pointing to the rehearsal DB (or run migration scripts in a staging copy).
5. Run P1.1→P1.2→P1.3→P1.4 in order; capture full output.
6. Verify 138 tables, 4 new tables, altered `sharaf_workgroups` columns, all unique keys, `uk_sharaf_wg_member` absent, row counts unchanged.
7. Optionally run backend suites on a separate disposable DB.

**Gate G1:** Fresh verified backup + restore proof + successful rehearsal from that backup. Any failure stops deployment.

### Phase 2 — Production migration and backend (REM-007, REM-008, REM-010)

1. Snapshot current production backend and admin directories outside the webroot.
2. In the agreed maintenance window, confirm target DB (`SELECT DATABASE()` = `parlink`) before each migration script.
3. Run P1.1→P1.2→P1.3→P1.4 on `parlink`; capture output; verify schema with the migration plan queries.
4. Deploy the backend manifest exactly (new files first, then changed files; never `config.local.php`, tests, docs):
   - New: `api/sharaf/SharafWorkgroupsController.php`, `services/SharafWorkgroupApplicationService.php`, `services/SharafWorkgroupInvitationService.php`, `services/SharafWorkgroupManagementService.php`, the four `database/run_sharaf_p1_*_migration.php`, and updated `database/sharaf_schema.sql`.
   - Changed: `api/sharaf/SharafProfileController.php`, `api/sharaf/SharafInvitationsController.php`, `services/SharafInvitationService.php`, `models/SharafInvitation.php`, `middleware/SharafAuthMiddleware.php` (with REM-014), `bootstrap.php`, `index.php`.
   - Preserve ownership/permissions; fix line endings if needed; run `php -l` on the server for changed PHP files.
5. Reload PHP-FPM only if opcache requires it (verify; RQ-02).
6. Verify live: public `GET /api/sharaf/workgroups` 200 and returns active list; applications/my and invitations/my and members/activity without token → 401; admin endpoints without token → 401; `workgroup_lead` token on `GET /api/sharaf/admin/users` → 403; admin endpoint with invalid payload as `workgroup_lead` → 403 with no DB change; `GET /api/sharaf/issues` 200; schema 138 tables and keys; no new PHP errors in logs; production `config.local.php` untouched.

**Gate G2:** All post-deploy verification checks pass. If a check fails, restore code snapshot; if DB/schema problem, follow migration rollback (restore backup) or code-only rollback depending on cause.

### Phase 3 — Admin and client (REM-009, REM-011)

1. Deploy `admin/index.html`, `admin/js/app.js`, and `admin/js/modules/sharaf-workgroups.js` per REM-005 decision; keep/update cache-busting version query.
2. Verify `/admin/` 200, module JS 200, index references module, authenticated Admin loads the workgroups menu and data; `/stats` is absent (option A) or works (option B).
3. Confirm which local build produces `/app` and `/reps` (RQ-01) before replacing any static bundle.
4. Build Flutter from committed HEAD: tests, analyze, release build. Publish the correct artifacts and record hashes and versions.

**Gate G3:** Admin module loads and works; Flutter artifact built from HEAD and published; no production `/stats` 404 panel (option A).

### Phase 4 — Hardening and real testing (REM-012, REM-015, REM-016, REM-017, REM-020)

1. Execute REM-016 HTTP integration tests against a staging deployment with real router/middleware/MySQL; all scenarios pass.
2. Execute `FREEBUFF_E2E_ACCEPTANCE_TEST_PLAN.md` scenarios S01–S13 on the isolated environment; record all evidence.
3. Execute backend suites + invariants on a fresh disposable DB (see test plan). Record exact counts. Expected 70/70 and 13/13; do not alter expectations.
4. Reconcile legacy collaboration tests (REM-020); document API behavior change.
5. Apply REM-012 least-privilege runtime DB grant after application smoke; verify app works and runtime user lacks DDL.
6. Install REM-015 automated backup schedule; verify one automatic archive and restore drill; keep pre-migration backup policy.
7. Run safe production smoke checks from E2E plan §1.2 only.

**Gate G4:** Real HTTP tests, E2E evidence, and disposable-DB suites pass; backup schedule active; runtime user least privilege.

### Phase 5 — Remaining scope and completion (REM-018, REM-019, REM-021, REM-022–027)

1. Close or explicitly defer with owner/date: REM-018, REM-019, REM-021, REM-022, REM-023, REM-024, REM-025, REM-026, REM-027.
2. Clean up disposable/rehearsal test databases after evidence is saved and retention recorded (REM-021).
3. Update documentation with evidence (REM-023): correct handover contradictions; create/organize reports; commit reports only if desired (they are currently untracked).
4. Record final deployment/handover log with: commit hash, manifest file hashes, backup path/checksum, migration output, probe results, test results, open decisions/deferrals.

**Gate G5 (Completion):** Defined in Master Plan §7. Only then may the project be reported complete/production ready.

---

## 5. Tests WorCA Must Run (Minimum)

- PHP lint on committed backend (staged and deployed changed files).
- `node --test tests/sharaf_workgroups.test.mjs` (Admin; expected 8/8 or 9/9 per REM-005).
- `flutter test test/sharaf_workgroup_management_test.dart test/features/sharaf` (55/55).
- `flutter analyze lib/features/sharaf test/sharaf_workgroup_management_test.dart test/features/sharaf` (exit code 0 or documented remaining infos).
- `flutter build apk --release` (exit 0; record artifact).
- Backend suites on disposable MySQL 8 DB:
  - `php tests/SharafP0SecurityTest.php` (16/16)
  - `php tests/SharafP11FoundationTest.php` (11/11)
  - `php tests/SharafP12ApplicationTest.php` (9/9)
  - `php tests/SharafP13InvitationTest.php` (6/6)
  - `php tests/SharafP14ManagementTest.php` (6/6)
  - `php tests/SharafP17IntegrationTest.php` (22/22)
- Invariant checks (13/13) located/created with `SELECT DATABASE()` guard.
- Real HTTP integration suite (test plan §6, H01–H28).
- Real E2E acceptance S01–S13 with evidence.
- Safe production smoke and non-mutating 401/403 checks.
- Restore drill for the fresh backup and for the automated backup.

---

## 6. Migration Attention Points (Summary)

- Order P1.1 → P1.2 → P1.3 → P1.4 on `parlink`; target DB must be confirmed before each script (scripts have no built-in guard).
- Expected final: 138 tables; `sharaf_workgroups` gains `lead_user_id` (NULL) and `updated_at`; four new tables; keys as listed; existing 7 workgroups/32 users/16 roles/4 issues preserved; **no backfill**.
- Only potentially destructive statement: P1.2 drops `uk_sharaf_wg_member` on `sharaf_workgroup_members` (empty at first run); benign, but verify rows = 0 before running.
- DDL auto-commits: rollback = restore fresh pre-migration backup into fresh DB and swap/restore; any writes after backup are lost. Keep maintenance window short/frozen.
- Every migration requires the gates in the migration plan §5: fresh backup, SHA-256, `gzip -t`, usable restore, successful fresh-clone rehearsal. Mark blocked if any gate fails.

---

## 7. Review Checklist Before Declaring Complete

- [ ] All 27 tasks: P0/P1 closed; P2/P3 closed or explicitly deferred with owner and date (Q1–Q6 answered or defaults documented).
- [ ] Working tree clean; all test fixes and code committed; no secrets tracked.
- [ ] Production: 138 tables, keys verified, 28 workgroup routes live with correct authz, Admin module live, Flutter artifact published.
- [ ] SEC-01 live negative checks return 403/401 and DB unchanged; SEC-02 expired/closed/duplicate/concurrent tests pass in staging; response bodies do not leak internals.
- [ ] Fresh pre-migration backup archived with checksum and restore proof; automated backup + off-host + retention active; restore drill documented.
- [ ] Runtime DB user least privilege verified; migration account separated.
- [ ] `deploy-tooling/` secret risk removed; local config secret rotated/relocated as needed.
- [ ] Backend 70/70 + invariants 13/13 independently re-run on a disposable MySQL 8 DB from a clean HEAD; results recorded.
- [ ] Admin node tests, Flutter tests, analyze exit code, release build recorded.
- [ ] Real HTTP integration suite and E2E S01–S13 evidence complete; only safe smoke on production.
- [ ] Documentation corrected and evidence attached.

---

## 8. Escalation Triggers

Stop and report to the user/owner if:

- Q1–Q6 decisions needed for scope differ from defaults in a way that changes deployment content.
- Pre-check finds missing `sharaf_invitations` columns or incompatible schema.
- Fresh backup verification or rehearsal fails.
- Any production post-deploy probe fails after code deploy and cannot be resolved by code-only rollback.
- Any test reveals a security defect not covered by this specification.
- Production data loss or unexpected row changes are observed during migration.
