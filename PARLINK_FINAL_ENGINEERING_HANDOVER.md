# Parlink — Final Engineering Handover

**Project:** Parlink (پارلینک) — multi-role Iranian civic participation and parliamentary engagement platform
**Release:** `1.0.1+2` — final release commit on branch `worca-cc/worca-final-project-closure-handover-retirement-45f06a34`
**Handover date:** 2026-12-19
**Status:** Project closure / retirement. No further product development. Maintenance and remaining owner actions are listed in `PARLINK_REMAINING_OWNER_ACTIONS.md`.
**Secrets:** This document contains no credentials, keys, tokens, or connection strings.

---

## 1. What Parlink contains

Parlink is an integrated civic ecosystem with four user roles served by one codebase family:

| Role | What they do | Primary entry point |
|---|---|---|
| Citizens | Explore Majlis laws (with AI Q&A), Law Game, follow representatives/city council, suggestions, People Dialogue, virtual sessions, support requests | `parlink/` Flutter mobile app (+ `parlink_web/`) |
| Representatives & office chiefs | Constituent cases, office chat, meetings, posts, votes/stances, promises, broadcasts | `representatives/` Flutter package embedded in `parlink/` (`parlink_representatives`) |
| Sharaf users (students, researchers, media, coordinators) | Strategic issues, workgroups, invitations, AI policy studio, parliament packets | Sharaf module inside `parlink/` |
| Operations admins | Moderation, audit, CMS, users, Sharaf workflows | Vanilla JS Admin SPA under `xampp/htdocs/admin/` |

Repositories/packages at the git root (`repos/parlink-081cd950/`):

- `parlink/` — main Flutter app (Dart 3.14.2, Flutter 3.50.2, `flutter_bloc ^9.1.1`, `flutter_riverpod ^3.4.1`, `easy_localization` FA/RTL). Embeds `representatives/` as a path dependency.
- `parlink_web/` — Flutter Web mirror of the main shell.
- `representatives/` — representative workspace package (live API clients + `MockStore` cache).
- `representatives_web/` — web mirror.
- `xampp/htdocs/parlink_backend/` — PHP 8.2/8.3 custom MVC-lite JSON API (`Router` → `Controller` → `Service` → `Model`, PDO MySQL).
- `xampp/htdocs/admin/` — Admin SPA (HTML/CSS/ES6, RTL Persian).
- `tools/` — `deploy_backend.py`, `configure_livekit_prod.py`, `parlink-laws-rewriter/`, Majlis Puppeteer scrapers.
- `database/` — SQL schemas incl. `sharaf_schema.sql` (26 Sharaf tables; 138 tables total).
- `android/`, `ios/` — Flutter platform wrappers. Release signing uses the debug signing config; a production keystore remains an owner action.

## 2. Component interaction (runtime data flow)

```
Client (Flutter shell / Admin SPA / web)
        │ HTTPS JSON (+ Bearer JWT / OTP session)
        ▼
Backend front controller (index.php → Core\Router)
        │ Controller → Service → Model (prepared PDO statements)
        ▼
MySQL / MariaDB (InnoDB, utf8mb4, 138 tables)
        │
Backend ──► LiveKit SFU (wss://parlinkapp.ir:7880) — room tokens, media, webhooks
Backend ──► Firebase FCM v1 — push (firebase-service-account.json)
Backend ──► SMS.ir — OTP template 752381 (provider switchable to mock)
Backend ──► AI upstream (GapGpt → nproxy…/v1, nvidia nemotron; Bynara agnes-3-flash daemon)
Backend ──► rc.majlis.ir — scrapers for laws, reports, Period 36 MPs
```

The Flutter `ApiClient` attaches `Authorization: Bearer <token>`, auto-handles `401` via a single-flight `_tryRefresh()` against `POST /api/auth/refresh` (rotating refresh tokens). The Admin SPA resolves its API base dynamically from `window.location` (`${protocol}//${hostname}/parlink_backend`) so the same build works on `127.0.0.1` and `parlinkapp.ir`.

## 3. Run locally

Prerequisites: Flutter 3.50.2 / Dart 3.14.2, Node.js, PHP 8.2 + MySQL 8 (XAMPP on Windows).

**Backend:**
1. Start XAMPP (Apache port 80, MySQL `127.0.0.1:3306`).
2. Create/load the `parlink` database from `database/*.sql` (138 tables; Sharaf 26 tables in `database/sharaf_schema.sql`).
3. Copy `config/config.local.php.example` to `config/config.local.php` and fill local values (never commit it — gitignored).
4. Verify: `http://127.0.0.1/parlink_backend/api/health` → `{"success":true,"status":"ok",...}`.

**Mobile app:**
1. `cd parlink` — dependencies already vendored (`.dart_tool` present).
2. `flutter run` (Android emulator or `http://127.0.0.1` API base for local backend).
3. Sharaf module loads when cached user has `isSharafUser == true` (`UnifiedHomeGate` renders `SharafHomeScreen`).

**Admin panel:** open `xampp/htdocs/admin/index.html` on the local dev server; it calls `http://<host>/parlink_backend/api/…`.

**Web:** `cd parlink_web && flutter build web --release` (requires pub.dev package access — not available in this sandbox; documented as owner action).

## 4. Build all applications

- **Android release APK:** `cd parlink && flutter build apk --release` → `parlink/build/app/outputs/flutter-apk/app-release.apk`. Release signing currently uses `signingConfigs.getByName("debug")`; a production keystore must be added before any store release (owner action, tracked as a TODO in `android/app/build.gradle`). Gradle 9.3.1 / AGP 9.1.1 with `maven.mycket.ir` mirror; hosts where `dl.google.com` times out need the user Gradle init script `~/.gradle/init.d/myket-mirror.gradle`.
- **Flutter Web:** `cd parlink_web && flutter build web --release`.
- No source changed in `parlink_web/` in this release.

## 5. Configure services

- LiveKit SFU tokens/webhook secret: `config/config.local.php` (`livekit.api_key`, `livekit.api_secret`, `webhook_secret`).
- FCM: `config/firebase-service-account.json` (gitignored; never commit).
- SMS.ir: provider switch `sms.provider` (`smsir` / `mock`), template `752381`.
- Google OAuth: configured client IDs in `config.local.php`, verified by `GoogleIdTokenVerifier`.
- AI upstream: `ai.api_key` / `AI_UPSTREAM_KEY` (or `ai.proxy_access_token`); the Sharaf `NvidiaAiController` embeds only the public default client token unless overridden.
- Deploy tooling: `tools/deploy_backend.py` (selective file deploy, pre-overwrite backup to `/var/backups/parlinkapp`, skips `config.local.php`); `tools/configure_livekit_prod.py`.

## 6. Run tests

**Flutter (runnable here):**
- `cd parlink && flutter test` — full Dart VM suite. In this environment: 106 passed, 10 failed; every failure is pre-existing and outside the `sharaf/` area (semantics, appointments, people network, office chat, unified profile — all unrelated to this release's change and failing identically on the pre-change code). All `sharaf` tests are green.
- `cd parlink && flutter test test/sharaf_workgroup_management_test.dart` — 8 passed, 0 passed (5 existing + 3 new regression tests T2a/T2b/T2c for the stale-error fix).
- `cd parlink && flutter analyze --no-pub lib/features/sharaf/presentation/bloc/sharaf_workgroup_cubit.dart` — 0 issues.

**Admin (runnable here):**
- `node --test xampp/htdocs/admin/tests/sharaf_workgroups.test.mjs` — 9 passed, 0 failed. Note: the suite hardcodes its module root as `c:/Parlink/xampp/htdocs/admin/` (see project rule `admin-test-path-trap`); run it against the `c:/Parlink` copy of the same tree at git HEAD `197b5c1`.

**Not runnable in this sandbox (owner actions — see `PARLINK_REMAINING_OWNER_ACTIONS.md`):**
- PHP backend: `php -l` lint over `parlink_backend/` and the 20 PHP backend tests (no PHP here).
- Database: invariant suites (13/13 previously verified) against MySQL 8 (no MySQL here).
- Real HTTP E2E (52/52 previously verified against the real PHP router + isolated MySQL 8).
- Physical Android device install/startup smoke test; Admin/Web browser acceptance (none authorized here).

Exact commands, exit codes, and results are recorded in `PARLINK_FINAL_TEST_AND_ACCEPTANCE_REPORT.md`.

## 7. Deploy safely

Production deployment is **out of scope for this release** (no `git push`, no production config changes, no data writes). When the owner deploys:

1. Run tests locally first (Flutter suite, Admin suite).
2. Back up the production app directory and database before overwriting anything.
3. Use `tools/deploy_backend.py` for selective file deploy; it pre-creates backups under `/var/backups/parlinkapp` and **never overwrites `config.local.php`**.
4. Do **not** `git push` or rewrite history unless explicitly requested.
5. After deploy, re-hit `/api/health` and run the Admin auth-boundary smoke tests.

Rollback: restore the pre-deploy file backup; for schema changes, restore from the pre-migration database backup (migration gate: back up before every migration).

## 8. Back up / restore Production

- Backups: script + cron installed; files `sha256sum -c` verified, archives `gzip -t` verified, 138-table expectation, same-disk rotation with 14-day cleanup (first scheduled run not yet observed here — owner action).
- Off-site/host backup: none configured (same-disk only) — owner action.
- Restore procedure: restore files from backup, restore database into a **fresh isolated DB first**, verify table count (expect 138) and health endpoint, then point production at it.

## 9. Authentication & authorization (authn/z)

- **Citizen:** OTP (`/api/auth/otp/send`, `/verify`) or Google ID token (`/api/auth/google`) → JWT pair (access + rotating refresh); registration completion when `needsRegistration`.
- **Representative / office chief:** username + password_hash (2FA via OTP to registered phone), 2FA enforced, standard OTP login blocked for password accounts.
- **Admin:** `/api/auth/admin/login` (username, password_hash, `is_active`, `role === 'admin'`) → JWT; enforced by `AdminMiddleware` with mutation rate limiting and `admin_audit_logs`.
- **Sharaf dual-token:** dedicated Sharaf OTP/onboard flow issuing JWTs with `sub = sharaf_users.id`; `SharafAuthMiddleware::resolveSharafUser()` also accepts main-app access tokens (`sub = users.id`) mapped via `SharafUser::findByMainUserId()` — unified login from the main app.
- User roles ENUM: `citizen`, `office_chief`, `admin`, `representative`; Sharaf-internal `role_id` in `sharaf_roles`/`sharaf_users`.

## 10. Sharaf module (Parlink Sharaf)

Dart layer (`parlink/lib/features/sharaf/`): repository → `SharafApiClient` → `SharafWorkgroupCubit` (`flutter_bloc`) → detail/workgroups screens. Workgroup management (P1.1–P1.4): directory, detail with members/applications/invitations/activity, applications, invitations, joins/leaves, leadership transfer, lifecycle (archive/reactivate). Concurrency guarded by `isMutating` (duplicate concurrent mutations rejected).

This release fixes one defect class in `SharafWorkgroupCubit.loadWorkgroupDetail`: every error field (`errorMessage`, `detailError`, `actionMessage`) is now cleared at reload start and in the final success emit, so no stale panel error survives a successful detail reload. Regression tests T2a/T2b/T2c pin INV-1…INV-4.

Backend (`parlink_backend/api/sharaf/…`): workgroup CRUD, stats endpoint + dashboard panel (commit `d955d29`), auth boundary (`SharafAuthMiddleware`), 401/403/409 handling. Admin panel has the `/stats` workgroup panel.

## 11. Active integrations

- LiveKit SFU (`wss://parlinkapp.ir:7880`) — virtual sessions, media.
- Firebase FCM v1 — push notifications.
- SMS.ir — OTP SMS (mock by default locally).
- Google OAuth — ID-token sign-in.
- GapGpt / Nvidia upstream — AI policy/chat/rewrite services (`nvidia/nemotron-3.5-lightning-30b-a3b` via `nproxy.pxforge.workers.dev/v1`); Bynara daemon (`router.bynara.id`, `agnes-3-flash`) for the standalone laws rewriter.
- `rc.majlis.ir` — law/report/MP scrapers (Puppeteer `puppeteer-core ^24.15.0` in `tools/majlis-browser/`).

## 12. Deferred features (not in this release)

- Workgroup notifications / Sharaf-user inbox
- `parlink_web`/representatives Sharaf integration (0 Sharaf references there — out of product scope)
- P3 hardening (performance / rate limits)
- Cleanup of orphaned screens/demo data (e.g. unreachable `SharafSchoolMissionScreen`)
- Seven legacy seed workgroups with `lead_user_id = NULL` and 0 members — leadership to be selected by a Global Admin via invitation → transfer-leadership (never arbitrary assignment)

Full list with priorities: `PARLINK_REMAINING_OWNER_ACTIONS.md`.

## 13. Handover documents in this release

| Document | Purpose |
|---|---|
| `PARLINK_FINAL_SYSTEM_ARCHITECTURE.md` | Component diagram, layers, DB schema, integrations, auth flows |
| `PARLINK_FINAL_DEPLOYMENT_AND_RECOVERY_GUIDE.md` | Safe deploy, backup/restore, rollback, migration gates |
| `PARLINK_FINAL_TEST_AND_ACCEPTANCE_REPORT.md` | Suite results, exit codes, owner actions with commands |
| `PARLINK_REMAINING_OWNER_ACTIONS.md` | Prioritized deferred items and owner actions |

End of document. The release commit is `test/chore/feat` changes committed on branch `worca-cc/worca-final-project-closure-handover-retirement-45f06a34`; no push was performed.
