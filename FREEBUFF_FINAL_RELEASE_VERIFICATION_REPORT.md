# FREEBUFF — FINAL RELEASE VERIFICATION & OPERATIONAL READINESS AUDIT

| Field | Value |
|---|---|
| Audit date | 2026-12-19 (UTC 11:36–11:40) |
| Audit type | Independent, read-only release verification |
| Workspace | `C:\Parlink` |
| Production host | `parlinkapp.ir` (`srv5856293126`) |
| Final classification | **PRODUCTION READY WITH DOCUMENTED LIMITATIONS** |

> Audit-only constraint: no source code, configuration, Git history, production data, or deployment artifact was changed. One disposable MySQL database (`parlink_verify_audit_20261219_113247Z`) was created only for mutation-dependent security tests, restored from the verified pre-migration backup, and dropped at the end. Production row counts and grants were rechecked after the tests and were unchanged. The only file created is this report.

---

## 1. Executive Verdict

**Classification: PRODUCTION READY WITH DOCUMENTED LIMITATIONS.**

I found no blocker-level defect in the deployed release.

- **Release integrity is confirmed.** Branch `master` is at `197b5c1a62ffa7ef360da56069d457773eac84e7`. All five reported remediation commits exist. All 18 checked deployed backend and Admin files match Git `HEAD` after line-ending normalisation (CRLF → LF).
- **Production is live and healthy for Parlink.** PHP-FPM is active, Nginx serves the API and Admin panel, all public probes return 200, and all protected probes return 401 without a token. The Parlink access log has no 5xx responses in the last 2000 lines.
- **Database integrity is clean.** Production has 138 tables, 0 views, 7 workgroups, 32 users, 16 roles, and 4 issues. All four new unique keys exist. There are 0 duplicate active memberships, 0 duplicate active leads, 0 invalid lead references, and 0 orphan rows.
- **Security controls hold.** Live non-mutating checks confirmed that `workgroup_lead` gets 403 on global user list, global role change, and non-managed workgroup stats. `student` gets 403 on admin users. `network_secretary` gets 200. Invalid invitation action returns 422. Runtime DB user has only `SELECT, INSERT, UPDATE, DELETE`.
- **Mutation-dependent tests passed independently** on an isolated copy restored from the verified backup: 71/71 backend tests, 13/13 invariants, 9/9 legacy collaboration tests, and 52/52 real HTTP integration tests. The isolated database was dropped afterwards.
- **Backup integrity is confirmed for existing files.** The daily backup and pre-migration backup pass `sha256sum -c` and `gzip -t`. The daily dump contains 138 tables.

**Limitations that prevent a plain "PRODUCTION READY" classification:**

1. No browser or device interaction evidence exists for any UI workflow. Tests are unit, widget (mocked HTTP/repository), Node (jsdom/module), backend, and real HTTP API tests. The APK was built but not installed or observed on a device.
2. The scheduled cron backup has not fired yet. The script was verified by a manual run only. The first scheduled run is at 02:15 local time.
3. No off-host backup copy exists. Backups are on the same disk as the production database.
4. Several owner actions remain: Android APK distribution, AI/SMS key rotation, legacy credential issuer confirmation, and server credential rotation (a root credential was pasted into the audit chat; it was not used or repeated and must be rotated).
5. Deferred features/tasks remain: workgroup notifications, P3 performance/rate limits, and orphaned-screen cleanup.

---

## 2. Verified Production State

| Item | Observed value | Evidence |
|---|---|---|
| Host | `srv5856293126` | `hostname` over SSH |
| MySQL | `8.0.46-0ubuntu0.24.04.6` | `mysql --version` |
| PHP | `8.3.6` CLI, `php8.3-fpm` active | `php -v`; `systemctl is-active php8.3-fpm` → `active` |
| Databases with `parlink%` | `parlink` (138 tables), `parlinkapp_wp` (19 tables) | `information_schema.tables` |
| Web root for Parlink | `/var/www/parlinkapp`, site `/etc/nginx/sites-enabled/parlinkapp` | Nginx config lines 2, 7 |
| TLS certificate | `CN=parlinkapp.ir`, valid 2026-11-03 → 2027-02-01 | `openssl s_client` |
| Production config | `config.local.php` size 2363, mtime `2026-12-16 14:54:06 +0330` | `stat`; not changed by remediation deployment |
| Config values (redacted) | `env=production`, `debug=false`, JWT secret present, CORS includes `parlinkapp.ir`, `www.parlinkapp.ir`, `/app`, `/rep`, `/admin` | PHP read of merged config, no secrets printed |
| Deployed files mtime | 2026-12-19 14:35 | `ls -la` for Sharaf controller, 3 services, Admin module |
| `/app` and `/reps` | Not changed; timestamps 2026-09-22; 0 files mention Sharaf | `stat`; `grep -rli sharaf` |
| Disk | 48G total, 23G used, 25G free (48%) | `df -h` |

**HTTP probes against production (unauthenticated):**

| Request | Status |
|---|---|
| `GET /parlink_backend/api/sharaf/workgroups` | 200 |
| `GET /parlink_backend/api/sharaf/workgroups/1` | 200 |
| `GET /parlink_backend/api/sharaf/issues` | 200 |
| `GET /admin/` | 200 |
| `GET /admin/js/modules/sharaf-workgroups.js` | 200 |
| `GET .../workgroups/applications/my` | 401 |
| `GET .../workgroups/invitations/my` | 401 |
| `GET .../workgroups/1/members` | 401 |
| `GET .../workgroups/1/activity` | 401 |
| `GET .../workgroups/1/stats` | 401 |
| `GET .../admin/users` | 401 |
| `POST .../invitations/999999999/respond` with invalid action and a real user token | 422 |

Admin `index.html` loads `sharaf-workgroups.js?v=20261216a`.

**Logs:**

- Nginx access log filtered to `parlinkapp.ir`: **no 5xx entries**.
- Nginx error log for `server: parlinkapp.ir`: one entry at 14:08:24 — `directory index of "/var/www/parlinkapp/wp-admin/css/" is forbidden` from a bot probe. This is not a Parlink API error.
- PHP-FPM log: clean reload at 14:35:57, then "ready to handle connections".
- No `parlink_backend/logs` directory exists. The application does not write file logs there.
- Unrelated observation: the same Nginx error log contains PHP fatal errors for `bahamcity.ir` (`/var/www/html`, WordPress plugin `hoda-return-hub`). This is a different site on the same host and is outside Parlink scope.

---

## 3. Git and Release Integrity

**Branch, HEAD and history**

- Branch: `master`
- HEAD: `197b5c1a62ffa7ef360da56069d457773eac84e7`
- No Git remote is configured.
- Tracked working tree: clean (`git status --short` shows no modified, added, deleted, or renamed tracked files).
- Untracked: `ops/` (deployment/verification scripts), all `FREEBUFF_*.md` reports, `SHARAF_*.md` reports, `DEPLOY_INFO.md` is not listed (ignored), and two `.docx` files.

Recent history (newest first):

```
197b5c1 2026-12-19 14:50:13 +0330 test(sharaf): remove stale overrides and align legacy invitation expectation with 409 duplicate accept
d73cc8e 2026-12-19 14:26:09 +0330 fix(sharaf): fail closed when JWT secret is missing
d955d29 2026-12-19 14:26:09 +0330 feat(sharaf): add authorized workgroup stats endpoint and dashboard panel
a87bcd2 2026-12-19 14:26:09 +0330 chore: ignore deployment tooling and local remediation baseline
a3afd3d 2026-12-19 14:26:08 +0330 fix(sharaf): make backend regression tests portable and fixture-safe
53fe88e 2026-12-16 16:45:58 +0330 fix(sharaf): track workgroup controller for deployment
d73160f 2026-12-16 16:20:37 +0330 P1.7.1: resolve Flutter test mocks, virtual admin audit attribution, and invitation revoke
103e199 2026-12-16 16:14:43 +0330 P1.7: full-stack workgroup auth boundary, activity log API, and E2E validation
d7860b3 2026-12-16 16:00:48 +0330 P1.6: integrate Sharaf workgroup management into Admin Panel
d9bd3c4 2026-12-16 15:52:05 +0330 feat(flutter): integrate sharaf workgroup management (p1.5)
ebc1736 2026-12-16 15:37:56 +0330 feat(sharaf): implement workgroup member, leadership, and lifecycle management (p1.4)
23793a8 2026-12-16 15:33:24 +0330 feat(sharaf): implement targeted workgroup invitation system (p1.3)
9241e3a 2026-12-16 15:22:03 +0330 feat(sharaf): implement workgroup membership application workflow (p1.2)
d7c9950 2026-12-16 15:14:58 +0330 feat(sharaf): remediate workgroup role/invitation security and add p1.1 schema foundation
```

All five reported commits exist: `a3afd3d`, `a87bcd2`, `d955d29`, `d73cc8e`, `197b5c1`.

**Deployed content vs Git HEAD** — 18/18 match after stripping CRLF:

`index.php`, `bootstrap.php`, `middleware/SharafAuthMiddleware.php`, `models/SharafInvitation.php`, `SharafProfileController.php`, `SharafInvitationsController.php`, `SharafWorkgroupsController.php`, `SharafInvitationService.php`, `SharafWorkgroupApplicationService.php`, `SharafWorkgroupInvitationService.php`, `SharafWorkgroupManagementService.php`, `run_sharaf_p1_1_migration.php`, `run_sharaf_p1_2_migration.php`, `run_sharaf_p1_3_migration.php`, `run_sharaf_p1_4_migration.php`, `admin/index.html`, `admin/js/app.js`, `admin/js/modules/sharaf-workgroups.js`.

Deployed `php -l` on `index.php`, `SharafAuthMiddleware.php`, `SharafWorkgroupsController.php`, and `SharafWorkgroupManagementService.php`: all "No syntax errors".

Deployment log says the release manifest came from `d73cc8e`; the only later commit `197b5c1` changes backend tests and Flutter test files, not runtime files. Therefore deployed runtime files match current HEAD.

**Route, middleware, and security markers in deployed files**

- `index.php`: 29 lines mention `api/sharaf/workgroups`; stats route is at line 1418 with `$sharafAuthMiddleware->handle(...)`.
- `SharafProfileController.php`: `isGlobalRoleAdmin` at line 92; role list `['admin', 'network_secretary', 'coordinator']` at line 95.
- `SharafAuthMiddleware.php`: string `parlink-secret` occurs 0 times (JWT fallback removed).
- `SharafInvitationService.php`: `expires_at` occurs 1 time; `FOR UPDATE` occurs 2 times.
- Admin wiring: `index.html:810` loads the module; `app.js:19,59,109,149` registers navigation, title, render, and on-shown hooks.

**Secret handling and `.gitignore`**

- No secret-like file is tracked: `config.local.php`, `.deploy-secrets`, `DEPLOY_INFO.md`, `deploy-tooling/`, `baseline_pre_remediation/`, keystores, and keys are ignored (checked with `git check-ignore -v`).
- `.gitignore` also ignores `GapGPT API Key.txt`, Firebase service account JSON, `tools/parlink-laws-rewriter/secrets.env`, and Flutter/Android build folders.
- Tracked `config.local.php.example` contains only placeholders and an empty DB password; it is a local example (`env=local`, `debug=true`), not production config.
- The only `sk-...` test literal found is `sk-invalid-audit-key-0000` in `tests/GapGptMigrationTest.php`, used to test failure handling.
- Git history scan (`git log --all -G 'sk-[A-Za-z0-9]{20,}'` on source extensions; `-S GOALTIME_API_TOKEN`; `-S HodaSRV`): no matching commits.
- No production secrets were printed during this audit.
- Risk note: the audit request itself contained a root credential in chat. It is not in the repository and was not used. It must be rotated (see §9).

**Android APK**

| Field | Value |
|---|---|
| Path | `C:\Parlink\parlink\build\app\outputs\flutter-apk\app-release.apk` |
| Size | 166,675,253 bytes (reported 159.0 MB) |
| mtime | 2026-12-16 16:43:41 +0330 |
| SHA-256 | `1eb2cb8f7b747ec7b4c1b5b02a8ae6df134b221e45ac4ca5710f3ec950ec2299` |
| Reported SHA-256 | Matches exactly |
| App version | `1.0.1+2` (`pubspec.yaml`) |
| Build log | `/tmp/flutter_build_apk.log` ends with `√ Built build\app\outputs\flutter-apk\app-release.apk (159.0MB)`; Gradle `assembleRelease` 182.6s |
| Source currency | No commits touched `parlink/lib`, `pubspec.yaml`, or `parlink/android` after the APK mtime |
| Git status | Ignored by `parlink/.gitignore:33:/build/`; not tracked |
| Device verification | **None.** The APK was not installed or launched during this audit. |

---

## 4. Database Integrity

All production checks were read-only `SELECT` queries.

| Check | Result |
|---|---|
| Tables in `parlink` | 138 |
| Views | 0 |
| `sharaf_workgroups` | 7 (IDs 1–7, all `active`, `lead_user_id=NULL`, `updated_at=2026-12-19 14:35:55`) |
| `sharaf_users` | 32 |
| `sharaf_roles` | 16 |
| `sharaf_issues` | 4 |
| `sharaf_workgroup_members` | 0 |
| `sharaf_workgroup_applications` | 0 |
| `sharaf_workgroup_invitations` | 0 |
| `sharaf_workgroup_activity_log` | 0 |
| New unique keys | `uk_sharaf_wg_active_member`, `uk_sharaf_wg_pending_app`, `uk_sharaf_wg_pending_inv`, `uk_sharaf_wg_single_active_lead` |
| Foreign keys on `sharaf_workgroup*` tables | 13 distinct constraints |
| Duplicate active memberships | 0 |
| Duplicate active leads | 0 |
| Invalid `lead_user_id` references | 0 |
| Orphan rows across members, applications, invitations, activity log | 0 |
| `sharaf_workgroups` columns | `id, issue_id, name_fa, lead_name, lead_user_id, target_role, status, created_at, updated_at` |

**Schema completeness evidence:** I restored the verified pre-migration backup (`parlink_full_remediation_20261219_105641Z.sql.gz`) into a disposable database. It had **134** tables. After applying P1.1–P1.4 migrations, it had **138** tables (4 new tables). Production also has 138 tables. No unexpected schema difference was found in the checks above.

The 7 existing workgroups are seed/baseline records with `NULL` lead. `lead_user_id` is nullable by design and protected by FK. This is valid data, not corruption or an orphan.

**Isolation proof for mutation tests:** The disposable database was `parlink_verify_audit_20261219_113247Z` on MySQL 8.0.46. The test scripts print the connected DB name and refuse to run on `parlink`. After tests: DB dropped, temporary grant revoked, staging directory removed. Remaining databases: `parlink`, `parlinkapp_wp`. Post-test production counts matched pre-test values (138 tables; 7/32/16/4/0/0/0).

---

## 5. Backup and Recovery Assessment

**Installed backup script** — `/usr/local/sbin/parlink_backup.sh` (mode 700, root:root):

- `set -euo pipefail`, `umask 077`
- `mysqldump --single-transaction --quick --routines --triggers --events --hex-blob --default-character-set=utf8mb4 parlink | gzip -c`
- Writes `parlink_daily_<UTC stamp>.sql.gz.tmp`, moves to final name, `chmod 600`, writes `.sha256`, `gzip -t`, `sha256sum -c`, logs to syslog `parlink-backup`, prints UTC timestamp.
- Retention: `find /var/backups/parlinkapp -maxdepth 1 -type f -name 'parlink_daily_*.sql.gz*' -mtime +14 -delete`.

**Schedule** — `/etc/cron.d/parlink-backup`:

```
15 2 * * * root /usr/local/sbin/parlink_backup.sh >> /var/log/parlink_backup.log 2>&1
```

- Cron service: `active` and `enabled`.
- Next run: 02:15 local time.
- **No scheduled run has happened yet.** Installation time is 14:38 local, audit time is 15:06 local. `/var/log/parlink_backup.log` does not exist yet; it will be created on the first cron run.
- The verified run on 2026-12-19 was a manual run at 14:39:59 local, recorded in journald: `parlink-backup[...]: parlink daily backup verified: /var/backups/parlinkapp/parlink_daily_20261219_110856Z.sql.gz`.

**Backup files and verification**

| File | Size (bytes) | Mode / owner | Verification |
|---|---|---|---|
| `parlink_daily_20261219_110856Z.sql.gz` | 146,104,273 | 600 root:root | `sha256sum -c` OK; `gzip -t` OK |
| same `.sha256` | 128 | 600 root:root | contains matching digest |
| `parlink_full_remediation_20261219_105641Z.sql.gz` | 146,103,365 | 600 root:root | `sha256sum -c` OK; `gzip -t` OK |
| same `.sha256` | 139 | 600 root:root | contains matching digest |
| `parlink_full_p185_20261216_133435Z.sql.gz` | 146,101,346 | 600 root:root | present (older verified backup) |

- Daily dump coverage: **138 `CREATE TABLE` statements**, including `sharaf_workgroups`. It covers the full `parlink` database with routines, triggers, events, and binary data.
- Directory `/var/backups/parlinkapp`: mode 700 root:root.
- Location: `/var/backups/parlinkapp` is outside the web root (`/var/www/parlinkapp`) and outside the MySQL data directory. It is on the root filesystem `/dev/vda1` (25G free), the same disk as the production database.
- Retention: no daily file is older than 14 days yet, so deletion was verified by script inspection only, not by an observed deletion.
- **Off-host backup:** none. The script contains no `rsync`, `scp`, `s3`, `rclone`, `curl`, or `ssh`. No tested off-host destination exists.

**Recovery procedure (exact):**

1. Verify the chosen backup without modifying it:
   ```
   cd /var/backups/parlinkapp
   sha256sum -c parlink_daily_<stamp>.sql.gz.sha256
   gzip -t parlink_daily_<stamp>.sql.gz
   ```
2. Restore into a fresh isolated database first and verify:
   ```
   mysql -e "CREATE DATABASE parlink_restore_verify CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
   zcat /var/backups/parlinkapp/parlink_daily_<stamp>.sql.gz | mysql parlink_restore_verify
   mysql -N -e "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema='parlink_restore_verify';"
   ```
   Expected table count: **138**.
3. For a real production restore (owner approval required; causes data loss after the backup point):
   - Put writes on hold (maintenance mode / stop application traffic).
   - Restore the dump into a new database, or replace `parlink` after taking a fresh safety backup.
   - Confirm the runtime user grant: `GRANT SELECT, INSERT, UPDATE, DELETE ON parlink.* TO 'parlink_user'@'localhost';` (no DDL grants).
   - Keep the production `config.local.php` (do not copy local config over it). Reload `php8.3-fpm` only if needed.
   - Run read-only smoke checks: table count 138, migration columns/keys, workgroups 200, admin 200, protected endpoints 401.
4. DDL in the dump auto-commits. MySQL cannot roll back a restore mid-way. Always restore to a fresh database first.

**Limitations:** same-disk backups only; no automated restore verification on the schedule; first cron run not yet observed; no encryption at rest beyond OS permissions (files are mode 600 root only).

---

## 6. Security Verification

| Control | Result | Concrete evidence |
|---|---|---|
| SEC-01 global role escalation | PASS | Live with a real `workgroup_lead` JWT: `GET /api/sharaf/admin/users` → 403 `FORBIDDEN`; `POST /api/sharaf/admin/users/role` → 403 `FORBIDDEN`; test user's role unchanged after request. Student token on admin users → 403. `network_secretary` token on admin users → 200. Deployed `SharafProfileController::isGlobalRoleAdmin` restricts to `admin`, `network_secretary`, `coordinator`. Backend P11 tests: workgroup_lead 403, member 403, authorized admin 200. HTTP E2E H21/H22/H23/H23b pass. |
| SEC-02 invitation validation | PASS | Live with a real student token: `POST /api/sharaf/invitations/999999999/respond` with `action=bogus_action` → 422 `INVITATION_RESPONSE_FAILED`; no DB change. HTTP E2E (isolated DB): H05 duplicate pending app 409; H10b duplicate pending invite 409; H13 repeat accept 409; H24 expired legacy invitation 410; H25/H25b valid once then 409; H25c points awarded once; H28 invalid action 422 and no SQL text in response; H30 concurrent accept one 200 + one 409 with one active membership. P13 suite 6/6 covers unauthenticated 401, wrong target 403, duplicate 409, expired 410. DB unique keys `uk_sharaf_wg_pending_app`, `uk_sharaf_wg_pending_inv`, `uk_sharaf_wg_active_member`, `uk_sharaf_wg_single_active_lead` exist in production. |
| JWT fail-closed | PASS | Deployed `SharafAuthMiddleware.php` has 0 occurrences of `parlink-secret`; deployed file matches HEAD commit `d73cc8e`. Production JWT secret is present. `Authorization: Bearer invalid.token.value` → 401 `INVALID_TOKEN`. Anonymous protected probes → 401. |
| Runtime DB privileges | PASS | `SHOW GRANTS FOR 'parlink_user'@'localhost'`: `GRANT USAGE ON *.*` and `GRANT SELECT, INSERT, UPDATE, DELETE ON parlink.*`. No DDL, GRANT OPTION, FILE, or access to other databases. Rechecked after tests: unchanged. |
| Secret handling | PASS | See §3. `config.local.php` ignored, mode/mtime untouched; `.deploy-secrets`, `DEPLOY_INFO.md`, `deploy-tooling/`, `baseline_pre_remediation/` ignored; no secret literals in tracked source or history scan; no secrets printed in error responses. |
| Debug configuration | PASS | Merged production config: `env=production`, `debug=false`. 404 and 401 responses return JSON codes/messages without stack traces or SQL. |
| Admin authorization | PASS | Anonymous `/admin/users` 401; invalid token 401; student 403; workgroup_lead 403; network_secretary 200. Admin module test verifies 401/403 does not trigger `AdminApi.logout()` and sets auth boundary. |
| Workgroup lead permissions | PASS | HTTP E2E H07 (outsider app detail denied), H08 (non-manager list 403), H20b (outsider activity 403), H26b (member stats 403), H31 (non-member active list 403), H16b/H17 (owner/self-suspend blocked). P14 suite 7/7 covers role change self-promotion rejection, removal/leave owner protection, transfer atomicity, archive lifecycle. |
| Invitation expiration & duplicate acceptance | PASS | H24 expired 410; H25/H25b/H25c; H30 concurrency; P11 expired 410/closed 409/role mismatch 403/single acceptance with single points; P13 expiration logs event and legacy issue-level invitations remain intact. |
| Sensitive API responses | PASS | Public workgroup list/detail returns 200 as intended; protected resources return 401/403. Invalid action response has no SQL text (H28). Live `/does-not-exist` → `NOT_FOUND`; bad token → `INVALID_TOKEN`; neither leaks stack trace. No secrets in logs/config output. |
| SEC-01 live mutation check | PASS | Live POST targeted user ID `999999999` (nonexistent) so no production row could change; 403 returned before lookup. Post-check production counts unchanged. |
| Production untouched by audit | PASS | Post-test recheck: 138 tables; 7 workgroups / 32 users / 16 roles / 4 issues / 0 members / 0 applications / 0 invitations; grants unchanged. |

Backend suites were executed on the disposable database restored from the verified backup, using a Git archive of HEAD `197b5c1`: P0 16/16, P1.1 11/11, P1.2 9/9, P1.3 6/6, P1.4 7/7, P1.7 22/22. Legacy collaboration suite 9/9. Invariants 13/13. Real HTTP E2E 52/52.

---

## 7. Application Integration Evidence

Evidence categories are kept separate. "Widget test" means Flutter widget tests, mostly with `MockClient` or fake repositories; these do not prove real UI/device behavior.

| Workflow | Unit / service / backend tests | Widget / component tests | Real HTTP integration | Browser / device interaction |
|---|---|---|---|---|
| Workgroup public browse and detail | P14/P17 backend tests; 13 invariants | 5 Flutter tests in `sharaf_workgroup_management_test.dart` (models, API client, cubit/screens with `MockClient`) | H01 (list 200), H02 (detail 200), H02b (missing 404); live production GET 200 | **None** |
| Membership application submit / review | P12 9/9 (401/404/422/403/409, atomic approval, rejection/reapply, history, activity) | Flutter workgroup model/cubit tests with mocked HTTP; Admin module code renders applications tab | H03–H09c (401, 201, 409 duplicate, 403 outsider, approve, repeat 409, membership row) | **None** |
| Targeted invitations create / accept / decline / revoke / expire | P13 6/6; P11 5 invitation tests | Flutter API client/cubit tests with mocked HTTP; Admin invitations views | H10–H13b (201/409/403/200/409, single membership row), H24–H25c (410, accept, duplicate 409, points once) | **None** |
| Member role, suspend/restore, removal, leave | P14 7/7 | Flutter widget tests with mocked HTTP; Admin Node tests: role restrictions, owner protection, transfer targets, pending-only actions | H14–H17b (role change, 422 lead assignment, transfer, suspend/restore, owner/self-suspend blocked) | **None** |
| Leadership transfer | P14 leadership test (atomic owner + roles; DB prevents second lead) | Flutter workgroup detail widget test (mocked); Admin Node test `getEligibleTransferTargets` | H15/H15b (200, `lead_user_id` and single active lead updated) | **None** |
| Lifecycle archive / reactivate / activity log | P14 lifecycle test (all 9 activity event types) | Admin Node test for detail rendering and activity log notice | H18/H18b/H18c (archive 200, hidden from public list, apply 422), H19 reactivate 200, H20/H20b/H20c activity 200/403/401 | **None** |
| Workgroup stats endpoint and Admin panel | P14 stats test (manager counts, outsider 403, missing 404, virtual admin allowed) | Admin Node test loads and renders stats from `/stats` | H26–H26d (200 expected keys, member 403, missing 404, anonymous 401); live production anonymous 401 | **None** |
| Admin authorization boundary | P11 security tests; P17 | Admin Node tests: 9/9, including auth boundary on 401/403 and error propagation (409/422), wiring checks | H21–H23b (403/401/403, role unchanged) | **None** |
| Legacy issue-level collaboration invitation | Legacy suite 9/9 (duplicate accept 409) | Flutter `sharaf_collaborations_screen_test.dart` 3 tests (mocked) | H24–H25c, H30 | **None** |
| Flutter Sharaf app flows (auth/profile/AI studio/issues/forms) | — | 55 Flutter tests across 27 files; includes `sharaf_e2e_flow_test.dart` (5 widget tests with `Section9FakeRepository`, not real HTTP and not a device E2E) | Production API probes are unauthenticated only; Flutter app was not connected to production during audit | **None** |
| Admin UI wiring | — | `node --test tests/sharaf_workgroups.test.mjs` run now: 9 pass, 0 fail | Admin HTML and JS served 200 live | **None** |

**Notes on evidence honesty:**

- `parlink/test/features/sharaf/sharaf_e2e_flow_test.dart` is named "E2E" but uses a fake repository and widget pumping. It is a widget test, not an end-to-end UI test.
- `parlink/test/sharaf_workgroup_management_test.dart` uses `MockClient` for HTTP. Its widget tests do not validate the real backend contract; the real backend contract is covered separately by `ops/http_e2e.php`.
- No `integration_test/` or `patrol/` directory exists under `parlink`.
- No browser automation (Playwright/Cypress/Selenium) exists for Admin. Browser interaction is not verified.
- The real HTTP E2E ran against PHP's built-in server (`php -S 127.0.0.1:8898`) with the real `index.php` router, real middleware, and real MySQL 8 database. It did not run through Nginx/TLS or PHP-FPM. Production live probes check routing, status codes, and negative authorization over Nginx/TLS, but no authenticated production mutation was done.

**Critical workflows that lack actual browser/device verification:**

1. Flutter APK installation, login/OTP, and navigation on an Android device.
2. Flutter workgroup screens: application submit, invitation accept, member management dialogs, leadership transfer, archive/reactivate.
3. Admin panel in a real browser: workgroup list/detail, stats rendering, member/application/invitation actions, session-expiry boundary behavior.
4. Admin legacy invitations page.

These gaps are partly mitigated by real HTTP API tests, backend suites, Flutter widget tests, and Admin component tests, but they are not real user interaction evidence. Treat as a documented limitation and a candidate for a short manual/browser acceptance pass before wide rollout.

---

## 8. Remaining Limitations

1. **No browser/device UI click-through evidence** (see §7). Critical admin and Flutter screens are verified only by API, widget, and component tests.
2. **Scheduled backup not yet observed.** Cron is installed and active, but the first scheduled run is at 02:15 local after the audit. Only the manual run at 14:39 local is verified.
3. **Off-host backup missing.** A host or disk failure would lose production and all local backups.
4. **Seven existing workgroups have no lead and no members.** Valid seed data; a global admin must assign leads via the normal workflow.
5. **Deferred workgroup notifications.** No Sharaf-user-facing inbox exists; existing notification architecture targets main users/representatives.
6. **Virtual admin accounts without a Sharaf profile** cannot create invitations (422 by design, no synthetic users); stats and management reads are allowed.
7. **Key rotation pending.** Local AI/SMS secrets in ignored local config still need provider-side rotation.
8. **Legacy AI credential status.** Issuer confirmation of revocation is still open.
9. **Android APK not distributed or device-tested.** Build exists and matches hash; user installation and device smoke are pending.
10. **P3/deferred engineering:** performance/rate-limit hardening and orphaned-screen/demo cleanup.
11. **Retention deletion not yet observed.** The 14-day cleanup is verified by code only because no daily backup is older than 14 days.
12. **Server credential hygiene.** The root credential pasted into the audit chat must be rotated. This audit used the existing SSH key and did not use the pasted credential.
13. **TLS renewal watch.** Certificate `parlinkapp.ir` expires 2027-02-01; confirm automatic renewal (Certbot) is working before that date.
14. **Unrelated server issue observed:** `bahamcity.ir` WordPress fatal error in the shared Nginx error log. Not a Parlink release item, but it exists on the same host.

---

## 9. Owner Actions

| Priority | Action | Owner | Why |
|---|---|---|---|
| P0 now | Rotate the server root credential shared in the audit chat; review SSH access and authorized keys. | Server owner | Credential was disclosed in chat. It was not used by this audit and is not in Git. |
| P1 | Configure an off-host backup destination (e.g. separate server/object storage), copy the verified dump there, and test restore from that copy. | Infrastructure owner | Current backups are on the same disk as MySQL. |
| P1 | After 2026-12-20 02:15 local, check `/var/log/parlink_backup.log` and confirm a new `parlink_daily_*.sql.gz` with matching `.sha256`; verify retention later. | Server owner/operator | First scheduled run not yet observed. |
| P1 | Rotate the AI API key and SMS API key in ignored local config/prod config; revoke old keys at providers. | Owner | Key rotation is an owner/provider action. |
| P1 | Confirm with the AI provider whether legacy credentials are revoked. | Owner | REM-025 remains open. |
| P2 | Sign/distribute the built APK (`1eb2cb8f…`) to intended users and do a device smoke test (install, login, open Sharaf workgroups). | Owner/product | Distribution and device smoke are pending. |
| P2 | Assign leads to the 7 existing workgroups through the global-admin workflow when real users are ready. | Owner/content admin | Seed workgroups have `lead_user_id=NULL` and 0 members by design. |
| P2 | Run a short manual browser acceptance pass for Admin panel and Flutter screens listed in §7. | Product/QA | No browser/device interaction evidence exists. |
| P3 | Plan P3 hardening: rate limits/performance and orphaned-screen cleanup. | Engineering owner | Deferred by prior scope. |
| Watch | Confirm TLS certificate auto-renewal before 2027-02-01. | Server owner | Certificate expiry date observed. |

---

## 10. Final Production-Readiness Classification

### PRODUCTION READY WITH DOCUMENTED LIMITATIONS

**Basis:**

- Release integrity is verified: HEAD `197b5c1`, all reported commits present, all 18 deployed files match Git, no tracked uncommitted changes, no secrets tracked or found in history scan, APK hash matches.
- Production is operational: 138 tables, data preserved, no integrity violations, PHP-FPM active, HTTPS valid, public endpoints 200, protected endpoints 401, Admin and module assets 200.
- Security controls are verified live and on isolated test data: SEC-01 blocked, SEC-02 validation correct (expired 410, duplicate 409, invalid action 422, concurrency single membership), JWT fail-closed, DB least privilege, production debug off.
- Backups pass integrity checks and cover all 138 tables; the script and cron are installed.
- Independent tests on an isolated copy restored from backup all pass: 71/71 backend, 13/13 invariants, 9/9 legacy, 52/52 real HTTP.

**Why not plain PRODUCTION READY:** the limitations in §8 are real and not fully closed. In particular, no browser/device UI interaction is verified, the scheduled cron backup has not yet run, no off-host backup exists, and several owner actions (credential rotation, APK distribution, key rotation, lead bootstrap) remain open. None of these is a confirmed code or data defect, so the release is operational, but the limitations must stay visible until the owner actions are completed.
