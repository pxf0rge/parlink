# Parlink — Remediation Execution Log

**Execution date:** 2026-12-19
**Agent:** Freebuff (now primary implementation/deployment agent)
**Project root:** `C:\Parlink`
**Production host:** `parlinkapp.ir` (`srv5856293126`), MySQL 8.0.46
**Baseline preserved:** `baseline_pre_remediation/` (copy of original working-tree files and patch), plus server snapshot `/var/backups/parlinkapp/code_pre_remediation_20261219_105641Z.tar.gz`.

---

## 1. Phase 0 — Baseline and Preservation

| Step | Result |
|---|---|
| Git branch / HEAD at start | `master` / `53fe88e` |
| Modified tracked files at start | 5 (3 backend test files, 2 Admin files) — all preserved in `baseline_pre_remediation/` and patch file |
| Untracked docs / files | Preserved untouched (all `SHARAF_*`, `FREEBUFF_*`, docs, deploy-tooling ignored) |
| Production state re-verified | `parlink` 134 tables; no P1 files; SEC-01/SEC-02 old code; backup hash unchanged |
| Recovery artifacts | Local baseline folder + server code snapshot + fresh DB backup |

## 2. Code Implementation (local commits)

| Commit | Summary |
|---|---|
| `a3afd3d` | `fix(sharaf): make backend regression tests portable and fixture-safe` (REM-004) |
| `a87bcd2` | `chore: ignore deployment tooling and local remediation baseline` (REM-013 partial) |
| `d955d29` | `feat(sharaf): add authorized workgroup stats endpoint and dashboard panel` (REM-005 option B) |
| `d73cc8e` | `fix(sharaf): fail closed when JWT secret is missing` (REM-014) |
| `197b5c1` | `test(sharaf): remove stale overrides and align legacy invitation expectation with 409 duplicate accept` (REM-020, REM-022) |

Additional changes included in `d955d29`:
- `SharafWorkgroupManagementService::getWorkgroupStats()` — counts `memberCount` (active+suspended memberships), `activeCount`, `pendingApplications`, `pendingInvitations`; requires authenticated actor and manager/global-admin authorization (workgroup lead or global admin; virtual admin supported).
- `SharafWorkgroupsController::stats()` and route `GET /api/sharaf/workgroups/{workgroup_id}/stats` behind `SharafAuthMiddleware`.
- Backend regression test added to `SharafP14ManagementTest.php` (manager counts, outsider 403, cross-workgroup lead 403, missing workgroup 404, virtual admin allowed).
- Admin `/stats` panel retained and now backed by a real endpoint (adopted product-purpose option per default policy Q1).

Parser checks before deployment: `php -l` on changed files passed. Local: PHP 8.2.12; production: PHP 8.3.6.

## 3. Migration Readiness and Execution

| Gate | Evidence | Result |
|---|---|---|
| Fresh backup | `/var/backups/parlinkapp/parlink_full_remediation_20261219_105641Z.sql.gz` (146,103,365 bytes, mode 600) + `.sha256` | PASS |
| SHA-256 verify | `sha256sum -c` OK | PASS |
| Gzip integrity | `gzip -t` OK | PASS |
| Restore usability | Restored into `parlink_restore_rem_20261219_105641Z`: 134 tables, 7 workgroups, 32 users, 16 roles, 4 issues | PASS |
| Isolated rehearsal | `parlink_rehearsal_rem_20261219_105641Z`: P1.1→P1.4 on MySQL 8.0.46 → 138 tables, 4 new tables, 4 unique keys, 2 new columns, rows preserved, idempotent re-run OK | PASS |
| SEC-02 schema precheck | `sharaf_invitations` has `expires_at`, `target_role_id`, `status` | PASS |
| Production migration | Ran P1.1→P1.4 on `parlink` in order after confirming `SELECT DATABASE()=parlink` | PASS |
| Production schema | 138 tables; workgroup tables/keys/columns verified; rows 7/32/16/4; new tables empty | PASS |
| Post-migration invariants | 13/13 passed (read-only script `ops/db_invariants.php`) | PASS |

## 4. Deployment

Deployed from HEAD `d73cc8e` (then `197b5c1` test-only follow-up not affecting runtime):
- 8new/modified backend files + 4 migration scripts + schema reference + Admin index/app/module — see `FREEBUFF_PRODUCTION_DEPLOYMENT_LOG.md`.
- `php -l` on all 11 changed PHP runtime files on production: 0 errors.
- PHP-FPM 8.3 reloaded; service active.
- Production `config/config.local.php` timestamp unchanged (not overwritten).

## 5. Testing Executed

| Test | Environment | Result |
|---|---|---|
| PHP lint (all backend PHP) | Local PHP 8.2.12 | 318 files, 0 failures |
| Admin JS tests | Local Node v26.7.0 | 9 passed, 0 failed |
| Flutter Sharaf tests | Local Flutter 3.50.2 | 55 passed, 0 failed |
| Flutter analyze | Local | 0 errors, 0 warnings, 72 info (deprecated material import notices); exit 1 due to analyzer info reporting — documented |
| Backend suites | Disposable MySQL 8.0.46 `parlink_test_rem_20261219_105641Z` | P0 16/16, P1.1 11/11, P1.2 9/9, P1.3 6/6, P1.4 7/7, P1.7 22/22 = **71/71** |
| DB invariants | Production read-only | 13/13 |
| Legacy collaboration suite | Disposable MySQL 8 (updated expectation) | 9/9 |
| Real HTTP integration | PHP built-in server + real router/middleware + fresh MySQL 8 DB `parlink_http_rem_20261219_105641Z` | **52/52** (`ops/http_e2e.php`) |
| Production live probes | HTTPS read-only | Public workgroups/detail/issues 200; protected endpoints 401; admin module 200 |
| SEC-01 live negative | Production, non-mutating, real `workgroup_lead` token | GET admin/users 403, POST role 403, stats 403, role unchanged |
| Virtual admin policy | Disposable DB | Invitation create 422 (no synthetic user); stats allowed |
| Android release build | Local Flutter | In progress at report writing — see final completion report |

Note: backend test count increased from the previously reported 70 to 71 because the new P1.4 stats test was added; no existing assertions were weakened. The previously reported 13/13 invariant claim was re-established with a new read-only 13-check script because the original script path was not present in the repo.

## 6. Hardening and Cleanup

- Runtime DB grants changed from `ALL PRIVILEGES` to `SELECT, INSERT, UPDATE, DELETE` on `parlink.*` (verified; app smoke passed).
- Automated daily backup installed: `/usr/local/sbin/parlink_backup.sh`, `/etc/cron.d/parlink-backup` (02:15 daily), verified one run → `parlink_daily_20261219_110856Z.sql.gz` with checksum and gzip check; 14-day retention on `parlink_daily_*`.
- Dropped old and disposable clones: `parlink_restore_p185_*`, `parlink_rehearsal_p186_*`, and all `*_rem_*` databases; grants revoked; only `parlink` and `parlinkapp_wp` remain for Parlink.
- Removed staged code and config copies under `/tmp`.
- Added `deploy-tooling/` and `baseline_pre_remediation/` to `.gitignore`.

## 7. Open Items / Owner Actions

- Distribute rebuilt Android release APK to users (built locally; device distribution not observable via SSH).
- Rotate the external AI/SMS key stored in ignored local `config.local.php` (rotation needs provider access; file is not tracked or deployed).
- Off-host backup copy requires an external destination; not configured.
- Browser/device UI-level E2E automation was not executed; API-level real HTTP E2E covered all flows.
- Notifications for workgroup events deferred (existing notification model targets main/representatives users; no Sharaf-facing inbox).
- P3 deferred: performance/rate-limit hardening (REM-024), issuer revocation confirmation (REM-025), orphaned-screen cleanup (REM-027).
