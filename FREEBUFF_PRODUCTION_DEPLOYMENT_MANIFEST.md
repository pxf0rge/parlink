# Parlink — Production Deployment Manifest (P1 Workgroup Release + Security Fixes)

**Planning date:** 2026-12-19
**Purpose:** Explicit file-by-file reconciliation between local HEAD `53fe88e` and production `/var/www/parlinkapp`, with required actions, dependencies, order, and verification. Read-only audit output; no deployment was executed.

---

## 1. Reconciliation Baseline

| Layer | Local | Production (verified 2026-12-19) | Gap |
|---|---|---|---|
| Git | `master`, HEAD `53fe88ec1f873685fab65e77e2f4e25b4c2be2af`, no remote | Not a deployment target | — |
| Deployed code baseline | HEAD | Approximately commit `529a435` (2026-12-16 15:03) | 9 commits ahead locally |
| Working tree | 5 modified tracked files (see master plan §3) | — | Must be committed/reverted before deploy |
| Backend `index.php` | 103,589 bytes; workgroup routes 1386–1417; legacy invitation routes 1381–1382; profile admin routes 1454–1455 | 97,069 bytes; 2026-12-16 14:54; no workgroup routes; profile routes 1418–1419; invitation routes 1379–1380 | Deploy |
| Backend `bootstrap.php` | `sharafWorkgroups` registered line 926 | 21,910 bytes; 2026-12-16 14:53; no `sharafWorkgroups` | Deploy |
| Backend middleware | Virtual admin actor support; still has JWT fallback literal | 4,220 bytes; 2026-11-26 | Deploy (+REM-014 change) |
| Backend `api/sharaf/` | 14 files (adds `SharafWorkgroupsController.php`) | 13 files, no workgroups controller | Deploy |
| Backend `services/` | Adds 3 `SharafWorkgroup*Service.php`; hardened `SharafInvitationService.php` | No workgroup services; old `SharafInvitationService.php` | Deploy |
| Backend `models/SharafInvitation.php` | HEAD version | 2,027 bytes; 2026-11-25 | Deploy |
| Migrations | `run_sharaf_p1_1..4_migration.php` present; `sharaf_schema.sql` updated | Migration scripts absent; none applied | Deploy scripts + run |
| Database `parlink` | Local MariaDB (not comparable) | MySQL 8.0.46; 134 tables; `sharaf_workgroups` pre-P1 columns | Apply P1.1–P1.4 (see migration plan) |
| Admin SPA | `index.html` line 810 includes module; `app.js` lines 19/59/109/149 register it; module tracked + uncommitted `/stats` change | `index.html` 2026-12-09; `app.js` 2026-12-09; no `sharaf-workgroups.js`; 0 refs | Deploy after REM-005 |
| Flutter client | `parlink/lib/features/sharaf/**` updated with workgroup management; tests updated | `/app` and `/reps` static builds dated 2026-09-22 | Rebuild/publish per REM-011 |
| Production config | local `config.local.php` points to local DB | Production file with production DB/JWT/CORS; must not be overwritten | Keep production-specific |
| Production backup | — | `/var/backups/parlinkapp/parlink_full_p185_20261216_133435Z.sql.gz`, SHA-256 `917705fe...2411`, 146,101,346 bytes, root 600 | Fresh backup required (REM-003) |

---

## 2. Deployment Manifest

Status values: **NEW** = file does not exist in production; **CHANGED** = production has an older version; **KEEP** = must remain production-specific; **TEST/DOC** = not deployed into runtime webroot; **OPTIONAL** = only if option B chosen.

| File/path (relative to `C:\Parlink`) | Local status | Production status | Required action | Risk |
|---|---|---|---|---|
| `xampp/htdocs/parlink_backend/api/sharaf/SharafWorkgroupsController.php` | New in `53fe88e`; tracked | **Absent** | **Deploy** (REM-008) | Medium — controller exposes 28 routes; depends on migrations and services |
| `xampp/htdocs/parlink_backend/services/SharafWorkgroupApplicationService.php` | New in `9241e3a` | **Absent** | **Deploy** | Medium — depends on P1.1/P1.2 schema |
| `xampp/htdocs/parlink_backend/services/SharafWorkgroupInvitationService.php` | New in `23793a8` | **Absent** | **Deploy** | Medium — depends on P1.3 schema |
| `xampp/htdocs/parlink_backend/services/SharafWorkgroupManagementService.php` | New in `ebc1736` | **Absent** | **Deploy** | Medium — depends on P1.1–P1.4 schema |
| `xampp/htdocs/parlink_backend/api/sharaf/SharafProfileController.php` | Modified (fixed `d7c9950`) | **Older** (2026-11-24; SEC-01 vulnerable) | **Deploy** (REM-001, P0) | High value — fixes live privilege escalation; schema-independent |
| `xampp/htdocs/parlink_backend/services/SharafInvitationService.php` | Modified (fixed `d7c9950`) | **Older** (2026-11-25; SEC-02 vulnerable) | **Deploy** (REM-002, P0) | High value — fixes live invitation validation; verify `sharaf_invitations` columns first |
| `xampp/htdocs/parlink_backend/api/sharaf/SharafInvitationsController.php` | Modified (`d7c9950`) | **Older** (2026-11-25) | **Deploy** (REM-002) | Low — status mapping consistent with hardened service |
| `xampp/htdocs/parlink_backend/models/SharafInvitation.php` | Modified (`d7c9950`) | **Older** (2026-11-25) | **Deploy** (REM-002) | Low |
| `xampp/htdocs/parlink_backend/middleware/SharafAuthMiddleware.php` | Modified (`d7c9950`, `d73160f`); JWT fallback still present | **Older** (2026-11-26) | **Deploy** after REM-014 (fail-closed edit), or deploy HEAD then REM-014 | Medium — auth entry point for all Sharaf routes |
| `xampp/htdocs/parlink_backend/bootstrap.php` | Modified (workgroup registration line 926) | **Older** (2026-12-16 14:53; no `sharafWorkgroups`) | **Deploy** | Medium — app failure if controller/classes missing; deploy after files present |
| `xampp/htdocs/parlink_backend/index.php` | Modified (28 routes lines 1386–1417; existing invitation/profile lines shift) | **Older** (2026-12-16 14:54; no workgroup routes) | **Deploy** | Medium — depends on bootstrap/controller/services/schema |
| `xampp/htdocs/parlink_backend/database/run_sharaf_p1_1_migration.php` | New | Absent | **Deploy then run** (REM-007) | Medium — DDL; see migration plan |
| `xampp/htdocs/parlink_backend/database/run_sharaf_p1_2_migration.php` | New | Absent | **Deploy then run** (REM-007) | Medium — drops legacy unique key on new table; additive otherwise |
| `xampp/htdocs/parlink_backend/database/run_sharaf_p1_3_migration.php` | New | Absent | **Deploy then run** (REM-007) | Low — additive table |
| `xampp/htdocs/parlink_backend/database/run_sharaf_p1_4_migration.php` | New | Absent | **Deploy then run** (REM-007) | Low — additive index on new table |
| `xampp/htdocs/parlink_backend/database/sharaf_schema.sql` | Modified | Older (reference file; not executed by runtime) | **Deploy reference copy** (recommended) | Low — documentation only; must not be executed against production |
| `xampp/htdocs/admin/index.html` | Modified (`d7860b3`) | **Older** (2026-12-09; 0 refs) | **Deploy** (REM-009) | Low |
| `xampp/htdocs/admin/js/app.js` | Modified (`d7860b3`) | **Older** (2026-12-09; 0 refs) | **Deploy** (REM-009) | Low |
| `xampp/htdocs/admin/js/modules/sharaf-workgroups.js` | Tracked + **uncommitted `/stats` diff** | **Absent** | **Deploy after REM-005 decision** (option A: HEAD version; option B: HEAD + committed stats work + backend endpoint) | Medium — uncommitted `/stats` calls missing endpoint |
| `xampp/htdocs/admin/tests/sharaf_workgroups.test.mjs` | Tracked + uncommitted diff | Absent | **Do not deploy**; commit per REM-005 only as test artifact | None |
| `xampp/htdocs/parlink_backend/tests/SharafP0SecurityTest.php` | **Uncommitted diff** (path case) | Not deployed | **Do not deploy**; commit (REM-004) | None |
| `xampp/htdocs/parlink_backend/tests/SharafP11FoundationTest.php` | **Uncommitted diff** (portable paths) | Not deployed | **Do not deploy**; commit (REM-004) | None |
| `xampp/htdocs/parlink_backend/tests/SharafP17IntegrationTest.php` | **Uncommitted diff** (fixtures) | Not deployed | **Do not deploy**; commit (REM-004) | None |
| `xampp/htdocs/parlink_backend/tests/SharafP12ApplicationTest.php`, `SharafP13InvitationTest.php`, `SharafP14ManagementTest.php` | Tracked unchanged | Not deployed | **Do not deploy** into runtime webroot; use in isolated test env | None |
| `parlink/lib/features/sharaf/data/datasources/sharaf_api_client.dart` | Modified (`d9bd3c4`) | Not in `/app` build (2026-09-22) | **Rebuild client** (REM-011) | Medium |
| `parlink/lib/features/sharaf/data/models/sharaf_workgroup_management_models.dart` | New (`d9bd3c4`) | Not present | **Rebuild client** | Low |
| `parlink/lib/features/sharaf/data/models/sharaf_workgroup_model.dart` | Modified | Not present | **Rebuild client** | Low |
| `parlink/lib/features/sharaf/data/repositories/sharaf_repository_impl.dart` | Modified | Not present | **Rebuild client** | Low |
| `parlink/lib/features/sharaf/domain/repositories/sharaf_repository.dart` | Modified | Not present | **Rebuild client** | Low |
| `parlink/lib/features/sharaf/presentation/bloc/sharaf_workgroup_cubit.dart` | New | Not present | **Rebuild client** | Low |
| `parlink/lib/features/sharaf/presentation/screens/sharaf_collaborations_screen.dart` | Modified | Not present | **Rebuild client** | Low |
| `parlink/lib/features/sharaf/presentation/screens/sharaf_workgroup_detail_screen.dart` | New | Not present | **Rebuild client** | Low |
| `parlink/lib/features/sharaf/presentation/screens/sharaf_workgroups_screen.dart` | New | Not present | **Rebuild client** | Low |
| `parlink/lib/features/sharaf/sharaf_routes.dart` | Modified | Not present | **Rebuild client** | Low |
| `parlink/test/**` (workgroup + Sharaf tests) | Modified/New | Out of scope | **Do not deploy**; run tests | None |
| `FREEBUFF_*.md`, `SHARAF_*.md` | Untracked docs | Absent | **Do not deploy**; commit/archive per REM-023 | None |
| `deploy-tooling/` | Untracked; contains secrets/tarball | Absent | **Do not deploy**; ignore/move per REM-013 | High — contains tokens if mistakenly committed |
| Production `/var/www/parlinkapp/parlink_backend/config/config.local.php` | Local ignored file is a different env | **Production-specific** | **KEEP — never overwrite** | Critical — production DB credentials/JWT/CORS |
| Production `/var/www/parlinkapp/parlink_backend/uploads/` | Not tracked | Production data | **KEEP** | High |
| Production `/etc/nginx/sites-enabled/parlinkapp.conf` and `.htaccess` rules | Not in repo deploy set | Production-specific | **KEEP** | High |
| Production `/var/www/parlinkapp/app`, `/var/www/parlinkapp/reps` | Different builds | 2026-09-22 builds | Replace only after confirming build source (RQ-01) and after P1 backend verified | High if wrong bundle deployed |
| Production `/var/backups/parlinkapp/*` | Not in repo | Backups | **KEEP** | High |

### New files
- 1 backend controller, 3 backend services, 4 migration scripts, 1 Admin module (new to production).
- Flutter files (new/modified) are source in `parlink/`; production receives build artifacts, not Dart source.

### Modified files
- Backend: `SharafProfileController.php`, `SharafInvitationsController.php`, `SharafInvitationService.php`, `SharafInvitation.php`, `SharafAuthMiddleware.php`, `bootstrap.php`, `index.php`, `database/sharaf_schema.sql`.
- Admin: `index.html`, `js/app.js`, `js/modules/sharaf-workgroups.js`.
- Flutter: 10 source files listed above.

### Deleted files
- None in `529a435..HEAD`. No production file should be deleted for this release.

### Configuration differences
- Production `config/config.local.php` must stay unchanged. It has `env=production`, `debug=false`, JWT secret set, CORS restricted.
- New code uses no new config keys. REM-014 changes JWT handling to fail closed when `jwt.secret` is empty; production has it set, so no config edit is needed.
- Local `config.local.php` has a plaintext AI key and local DB target; handle only under REM-013; never copy to production.

### Database migrations
- Four additive-schema migration scripts; final table count 138; details in `FREEBUFF_DATABASE_MIGRATION_PLAN.md`.
- Production DB schema change is part of the deployment; files alone do not make the feature work.

---

## 3. Deployment Order

Strict order for the combined deployment window (single backup covers the window; each migration still gated):

1. **Preconditions (local, before window):** REM-004 committed; REM-005 decided and committed; REM-013 done; local fixes for REM-001/002 and REM-014 reviewed; tests pass on disposable DB.
2. **Backend pre-deploy snapshot:** archive current `/var/www/parlinkapp/parlink_backend` and `/var/www/parlinkapp/admin` (timestamped, outside webroot, e.g. under backup dir) before writing files, for rollback.
3. **Fresh DB backup (REM-003):** dump `parlink`, compute SHA-256, verify `gzip -t`, restore into a fresh isolated DB, verify table/row counts. Stop if any check fails.
4. **REHEARSAL (REM-006)** was already completed successfully on a fresh clone from this same backup (or run it now before touching production). Do not proceed if rehearsal failed.
5. **Migrations (REM-007) on `parlink`:** run P1.1 → P1.2 → P1.3 → P1.4 in order, capturing full output and verifying `SELECT DATABASE()` = `parlink` before each script. Verify schema immediately (138 tables, keys).
6. **Backend files (REM-008):** upload the manifest set (new files + changed backend files) to `/var/www/parlinkapp/parlink_backend/` preserving directory layout. Do **not** upload `config/config.local.php`, tests, or docs. Set ownership/permissions to match existing (`www-data:www-data`, 644). `bootstrap.php`/`index.php` after class files exist.
7. **Syntax check on server:** `php -l` over changed PHP files in production path before routing traffic.
8. **Admin files (REM-009):** upload `index.html`, `js/app.js`, and `js/modules/sharaf-workgroups.js` per REM-005 decision. Keep cache-busting query (`?v=...`) or update it for client cache.
9. **PHP-FPM/opcache reload** if opcache is enabled (verify; not assumed) so changed files take effect immediately.
10. **Post-deploy verification (REM-010):** run the verification list in section 5. If any fails, roll back (section 6) or disable exposure.
11. **Client artifacts (REM-011):** only after backend verification passes; publish new Flutter build(s) per RQ-01 confirmation.
12. **Hardening (REM-012, REM-015):** apply least-privilege runtime DB grant after application smoke, and install scheduled backup job.

Standalone security hotfix option (REM-001/REM-002 before the full release): steps 2–3 (backup), then backend files for `SharafProfileController.php`, `SharafInvitationService.php`, `SharafInvitationsController.php`, `models/SharafInvitation.php` only, reload, verify negative checks. These files are schema-independent. A new fresh backup is still required immediately before REM-007 when the full release runs.

---

## 4. Deployment Must-Not-Change List

- `config/config.local.php` (production) — credentials, JWT secret, CORS, AI config.
- `/var/www/parlinkapp/parlink_backend/uploads/`, `storage/` data.
- Nginx config, systemd/php-fpm config (except documented reload).
- Existing databases other than `parlink` until REM-021.
- Existing production backup files and backups directory contents.
- Local working-copy `/stats` diff before it is archived (do not discard without saving).
- Any existing local changes not listed above.

---

## 5. Post-Deploy Verification (REM-010)

### 5.1 HTTP probes (read-only)

| Probe | Expected |
|---|---|
| `GET /parlink_backend/api/sharaf/workgroups` | 200 with JSON `data` array of active workgroups |
| `GET /parlink_backend/api/sharaf/workgroups/1` (existing id) | 200 detail; archived/nonexistent behavior per service |
| `GET /parlink_backend/api/sharaf/workgroups/applications/my` without token | 401 |
| `GET /parlink_backend/api/sharaf/workgroups/1/members` without token | 401 |
| `GET /parlink_backend/api/sharaf/workgroups/1/activity` without token | 401 |
| `GET /parlink_backend/api/sharaf/invitations/my` without token | 401 |
| `GET /admin/` | 200 |
| `GET /admin/js/modules/sharaf-workgroups.js` | 200 (option A or B) |
| `GET /admin/index.html` contains `sharaf-workgroups` | Present |
| `GET /parlink_backend/api/sharaf/issues` | 200 (no regression) |
| `GET /parlink_backend/api/sharaf/admin/users` with no token | 401 |
| `GET /parlink_backend/api/sharaf/admin/users` with `workgroup_lead` token | **403** (SEC-01 fixed) |
| `POST /parlink_backend/api/sharaf/admin/users/role` with `workgroup_lead` token and non-mutating invalid payload | **403** (not 404/nothing changed) |
| `POST /parlink_backend/api/sharaf/invitations/{id}/respond` with expired/closed test invitation (staging only) | 410 / 409 (SEC-02; do not mutate production invitations) |

### 5.2 Database verification (read-only)

- `information_schema.tables` for `parlink`: 134 → **138**.
- New tables exist: `sharaf_workgroup_members`, `sharaf_workgroup_applications`, `sharaf_workgroup_invitations`, `sharaf_workgroup_activity_log`.
- `sharaf_workgroups` has `lead_user_id` and `updated_at`.
- Unique keys present: `uk_sharaf_wg_active_member`, `uk_sharaf_wg_single_active_lead`, `uk_sharaf_wg_pending_app`, `uk_sharaf_wg_pending_inv`; old `uk_sharaf_wg_member` removed.
- Row counts preserved: `sharaf_workgroups` 7, `sharaf_users` 32, `sharaf_roles` 16, `sharaf_issues` 4.
- No data backfilled: `sharaf_workgroups.lead_user_id` is NULL for existing 7 rows unless later assigned by an authorized workflow.

### 5.3 File and log verification

- Compare SHA-256 of deployed files against local commit versions (record hashes in deployment log).
- `php -l` passes on changed PHP files.
- Check PHP error log and nginx error log for new fatal/warning entries after probes.
- Record deployment timestamp, operator, backup path/checksum, migration outputs, probe outputs.
- Confirm production `config.local.php` mtime unchanged (not overwritten).

---

## 6. Rollback

- **Code rollback:** restore the pre-deploy backend/admin snapshot taken in step 2. Since `parlink` schema is additive, old code ignores new tables/columns; old pre-P1 code still works with the migrated schema (verify in staging rollback drill if time allows). The only conflict risk is old code not knowing `lead_user_id`/`updated_at`, which are nullable/default — safe for old queries.
- **Database rollback:** P1 migrations are DDL and auto-commit. Full rollback requires restoring the pre-migration backup into a fresh DB and switching config (or restoring into `parlink` after stopping traffic). Any writes after the backup are lost; this is why the window should be short and backup fresh.
- **Partial rollback:** if SEC-01/002 deployed standalone, restore only those files from snapshot.
- **Verification after rollback:** live probes return to pre-deploy state; original 134-table DB or restored state; run smoke `/api/sharaf/issues` and `/admin/`.

---

## 7. Unresolved Deployment Questions

- **RQ-01:** Which local project/config produces the production `/app` and `/reps` bundles? Confirm from deploy records or build config before replacing. Do not guess.
- **RQ-02:** Is PHP opcache enabled on production and does file replacement need a php-fpm reload? Check the server during deployment.
- **RQ-03:** Existing 7 workgroups have `lead_user_id = NULL` and no members after migration. Product must decide how leads are bootstrapped (recommended: global admin approves first application or creates membership via invitation/approval, then transfers leadership through the API).
