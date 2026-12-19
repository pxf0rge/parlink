# Parlink — Independent Test Execution Plan

**Planning date:** 2026-12-19
**Mode:** Specification only. No test was executed in this planning pass. The local check results quoted from the previous audit are carried forward as historical evidence; they must be re-run after REM-004/REM-005 in the plan below.
**Principle:** Never run database-mutating suites against production `parlink`. All DB-mutating tests run on a disposable MySQL 8.0.46 database cloned from a verified production backup.

---

## 1. Test Environment Matrix

| Environment | Purpose | Database | Allowed test types |
|---|---|---|---|
| Local workstation (`C:\Parlink`) | Static checks, unit/widget tests, lint, test-portability check | None for backend DB suites (local MariaDB is not the target engine) | PHP lint, Admin node tests, Flutter test/analyze, Dart build; **not** authoritative for backend MySQL 8 behavior |
| Isolated MySQL 8 test DB on production host or staging host (recommended: same server, disposable DB) | Backend DB-backed suites, invariants, HTTP integration | Fresh disposable DB per run, e.g. `parlink_test_<purpose>_<UTCstamp>` cloned from fresh backup/rehearsal clone | All backend suites, invariant checks, HTTP tests |
| Staging deployment (copy of backend + Admin + disposable DB) | Real HTTP + UI E2E | Disposable clone | Full E2E acceptance, security negative tests that mutate |
| Production (`parlinkapp.ir`) | Read-only smoke and non-mutating auth negatives only | `parlink` | Safe GET probes, 401/403 checks, schema read queries |

### 1.1 Database isolation rules (mandatory)

1. Create the disposable DB from the fresh verified backup (or from the fresh rehearsal clone). Name pattern: `parlink_test_<purpose>_<YYYYMMDD_HHMMSSZ>`. Explicitly assert the name is **not** `parlink`, `parlink_restore_p185_20261216_133435Z`, `parlink_rehearsal_p186_20261216_154500Z`, or any backup-source DB.
2. Stage a copy of the backend source in a temp directory (e.g. `/tmp/parlink_test_<stamp>/`) with a `config/config.local.php` that points **only** to the disposable DB. Never edit production `config.local.php` for tests.
3. Before running a suite, print `SELECT DATABASE()` and `SELECT VERSION()` via the same PHP config; require the disposable DB name and MySQL `8.0.46`.
4. Run the invariant/guard script (if present) that asserts `SELECT DATABASE()` equals the test DB before any mutation.
5. After the run, record counts and drop the disposable DB. Keep the rehearsal DB only if a documented need exists; otherwise drop after acceptance (REM-021).
6. Backend tests create fixtures and delete them, but a failed run can leave rows; disposable DB avoids any production impact.

---

## 2. Backend Test Suites (DB-Mutating)

### 2.1 Commands

Run from the staged backend root on the MySQL 8 test host, with `config.local.php` pointing to the disposable DB:

```bash
cd /tmp/parlink_test_<stamp>/xampp/htdocs/parlink_backend
php -r 'require "config/config.php"; $c = require "config/config.local.php"; $cfg = array_replace_recursive(require "config/config.php", $c); $pdo = new PDO($cfg["database"]["dsn"] ?? "", $cfg["database"]["username"] ?? "", $cfg["database"]["password"] ?? ""); echo $pdo->query("SELECT DATABASE()")->fetchColumn(), " ", $pdo->query("SELECT VERSION()")->fetchColumn(), PHP_EOL;'
php tests/SharafP0SecurityTest.php
php tests/SharafP11FoundationTest.php
php tests/SharafP12ApplicationTest.php
php tests/SharafP13InvitationTest.php
php tests/SharafP14ManagementTest.php
php tests/SharafP17IntegrationTest.php
```

The config key names depend on `core/Database.php`; the verification step should use the same `Database::connection($cfg)` path as the tests instead of hand-building DSN if keys differ. Command to prefer:

```bash
php -r 'require "core/Database.php"; $base = require "config/config.php"; $local = is_file("config/config.local.php") ? require "config/config.local.php" : []; $cfg = array_replace_recursive($base, $local); $pdo = \Parlink\Core\Database::connection($cfg); echo $pdo->query("SELECT DATABASE()")->fetchColumn(), " ", $pdo->query("SELECT VERSION()")->fetchColumn(), PHP_EOL;'
```

Do not run `SharafP11FoundationTest.php` unless the `promoteRole` subprocess uses the same staged backend root (the REM-004 fix makes this path-independent; hardcoded `c:/Parlink` paths in HEAD would fail on Linux).

### 2.2 Expected results

| Suite | Expected passed | Claimed in P1.8.6.1 | What it proves | What it does not prove |
|---|---|---|---|---|
| `SharafP0SecurityTest.php` | 16/16 | 16/16 | Legacy Sharaf authorization checks, controller source assertions, P0 security behaviors against real DB | Full HTTP routing, middleware chain, JSON parsing, CORS |
| `SharafP11FoundationTest.php` | 11/11 | 11/11 | Role escalation fix for `promoteRole` via subprocess; invitation validation behaviors; P1.1 schema/foundation | Concurrent HTTP requests; UI |
| `SharafP12ApplicationTest.php` | 9/9 | 9/9 | Application submit/list/cancel/approve/reject service logic, duplicate constraints, authz for review | Real HTTP endpoints; transaction isolation under concurrency |
| `SharafP13InvitationTest.php` | 6/6 | 6/6 | Workgroup invitation create/accept/decline/revoke service logic and validations | Same as above |
| `SharafP14ManagementTest.php` | 6/6 | 6/6 | Member role change, suspend/restore, leave, leadership transfer, archive/reactivate service logic; role separation | Same |
| `SharafP17IntegrationTest.php` | 22/22 | 22/22 | Developer-called "integration": cross-service workflows using real DB and real PDO; includes service-to-service flows | **Not HTTP integration**: no router, no auth middleware over request, no JSON, no response codes, no UI |
| **Total** | **70/70** | 70/70 | Service/data-layer correctness on MySQL 8.0.46 | End-to-end system behavior |

Tests must be run from committed HEAD (after REM-004) and report exact pass/fail counts and exit codes. If the counts differ, stop and investigate; do not adjust expectations to inflate counts.

### 2.3 Database invariant checks (13 checks)

The P1.8.6.1 report claims a separate invariant script executed 13/13 with an explicit `SELECT DATABASE()` guard. **This planning pass did not find its exact path in the reports or local tree.** WorCA must locate it (search `SHARAF_P1_8_6_1_*` and `tests/`/`database/` for the invariant script) and record the exact command. If it cannot be located, write a new read-only invariant check script with the 13 checks covering:

1. `sharaf_workgroup_members` has no duplicate active members `(workgroup_id, user_id)`.
2. At most one active lead per workgroup (member role `lead`).
3. `sharaf_workgroups.lead_user_id` points to an existing user (FK) and, where membership exists, matches the active lead membership row.
4. No pending duplicate application per `(workgroup_id, user_id)`.
5. No pending duplicate invitation per `(workgroup_id, target_user_id)`.
6. No active membership row for a user who is also pending invitation in same workgroup (policy check, read-only report).
7. All unique keys from P1.2/P1.4 exist (`uk_sharaf_wg_active_member`, `uk_sharaf_wg_single_active_lead`, `uk_sharaf_wg_pending_app`, `uk_sharaf_wg_pending_inv`); `uk_sharaf_wg_member` absent.
8. Generated-column expressions match expected definitions.
9. All expected FKs exist with expected delete rules.
10. Row counts for pre-existing tables unchanged after migrations (7/32/16/4).
11. Activity log rows reference existing workgroup; actor NULL allowed only for admin attribution with `metadata.admin_user_id`.
12. `sharaf_workgroups.lead_user_id` tasks: count of workgroups with no lead listed (informational, expected 7 at migration time).
13. No orphan rows in new tables relative to `sharaf_workgroups`/`sharaf_users`.

Record the real invariant script's exact command and output if found.

### 2.4 Can 70/70 and 13/13 be independently verified on a fresh disposable DB?

**Yes, in principle, without touching production:** clone the fresh production backup into a disposable DB on the MySQL 8.0.46 host, stage the backend from committed HEAD with its own `config.local.php`, run the six suites and invariants, capture output. The previous audit could not do this within read-only constraints; this plan authorizes WorCA (the implementation agent) to do so. Freebuff can independently re-run the same procedure during a later verification audit. Until that run happens, both claims remain **not independently verified**.

---

## 3. Admin Tests

```bash
cd C:/Parlink/xampp/htdocs/admin
node --test tests/sharaf_workgroups.test.mjs
```

- Working directory: `xampp/htdocs/admin`.
- Environment: Node (v26.7.0 observed). No network or DB; test mocks `global.fetch`.
- Expected:
  - Option A (REM-005 revert `/stats`): 8 passed, 0 failed.
  - Option B (implement and keep): 9 passed, 0 failed (including mocked stats test), **plus** the HTTP integration test from REM-016 proving the endpoint exists and is authorized.
- What it proves: pure rendering and request-handling logic under mocked fetch.
- What it does not prove: backend contract, real auth, route existence. (The `/stats` mock passing against a missing endpoint demonstrates this limitation.)

---

## 4. Flutter Checks

Working directory: `C:\Parlink\parlink`.

```bash
flutter test test/sharaf_workgroup_management_test.dart test/features/sharaf
flutter analyze lib/features/sharaf test/sharaf_workgroup_management_test.dart test/features/sharaf
flutter build apk --release
# web build only after RQ-01 confirms /app source and command, e.g.:
# flutter build web --release
```

| Check | Expected | Notes |
|---|---|---|
| `flutter test ...` | "All tests passed!", 55 passed, 0 failed | Uses `MockClient`/fakes; proves widget/state logic only |
| `flutter analyze ...` | Exit code recorded explicitly; after REM-022, 0 errors/0 warnings (deprecation infos may remain if classified) | Prior audit observed 76 issues (4 `override_on_non_overriding_member` warnings + deprecation infos). Capture full exit code without pipe masking (e.g. `flutter analyze ...; echo "EXIT=$?"`). |
| `flutter build apk --release` | Exit 0; fresh APK path/timestamp/size recorded | Prior report claimed 159 MB APK; not re-verified. Record SHA-256. |
| Web build (if `/app` uses this project) | Exit 0; artifact deployed only after RQ-01 | Confirm build mapping first. |

What they prove: client code compiles, widget behavior under mocks works, release artifact builds.
What they do not prove: real backend communication, real auth token handling against production, real UI acceptance.

---

## 5. PHP Static Checks

```bash
cd /tmp/parlink_test_<stamp>/xampp/htdocs/parlink_backend   # staged copy from committed HEAD
find . -name '*.php' -not -path './uploads/*' -print0 | xargs -0 -n1 php -l
```

- Expected: 0 syntax errors (previous audit: 318 files, 0 failures at HEAD; count may change with new files).
- Also run `php -l` on deployed changed files on the production host before switching traffic.
- What it proves: syntax validity only.

---

## 6. Real HTTP Integration Tests (REM-016)

No genuine HTTP-level backend test currently exists. Build and run these against a staging deployment (real PHP server/nginx or `php -S` with the real `index.php`, real MySQL 8 disposable DB) using `curl`/script or a test runner. No mocking of fetch, services, or DB.

Minimum matrix (expectation examples; IDs created during run):

| # | Method + path | Auth | Expected |
|---|---|---|---|
| H01 | `GET /api/sharaf/workgroups` | none | 200; active workgroups only |
| H02 | `GET /api/sharaf/workgroups/{id}` | none | 200 for existing; 404 for missing |
| H03 | `POST /api/sharaf/workgroups/{id}/apply` | none | 401 |
| H04 | `POST /api/sharaf/workgroups/{id}/apply` | real user JWT | 201; DB pending row |
| H05 | Same repeat | same user | 409; one pending row |
| H06 | `GET /api/sharaf/workgroups/applications/my` | user JWT | 200; own rows only |
| H07 | `GET /api/sharaf/workgroups/applications/{otherId}` | outsider JWT | 403/404 per service; no data leak |
| H08 | `GET /api/sharaf/workgroups/{id}/applications` | member JWT | 403 |
| H09 | `POST /api/sharaf/workgroups/applications/{id}/approve` | lead JWT | 200; active membership created; activity row |
| H10 | `POST /api/sharaf/workgroups/{id}/invitations` | lead JWT | 201; DB pending invitation with `expires_at` |
| H11 | `GET /api/sharaf/workgroups/invitations/my` | target JWT | 200 |
| H12 | `POST /api/sharaf/workgroups/invitations/{id}/accept` | target JWT | 200; membership active; invitation accepted; activity row |
| H13 | Repeat accept | target JWT | 409; no duplicate membership |
| H14 | `PUT /api/sharaf/workgroups/{id}/members/{uid}/role` | lead JWT | 200; only membership role changed; global role unchanged |
| H15 | `POST /api/sharaf/workgroups/{id}/transfer-leadership` | lead JWT | 200; `lead_user_id` updated; old lead non-lead; one active lead |
| H16 | `POST /api/sharaf/workgroups/{id}/members/{uid}/suspend` | lead JWT | 200; status suspended; owner protection 409 case |
| H17 | `POST /api/sharaf/workgroups/{id}/members/{uid}/restore` | lead JWT | 200; status active |
| H18 | `POST /api/sharaf/workgroups/{id}/archive` | lead/global admin | 200; archived; public list excludes; detail retains |
| H19 | `POST /api/sharaf/workgroups/{id}/reactivate` | lead/global admin | 200; active (or 422 issue inactive) |
| H20 | `GET /api/sharaf/workgroups/{id}/activity` | active member | 200; paginated; event types; actor attribution saves `admin_user_id` for virtual admin |
| H21 | `GET /api/sharaf/admin/users` | `workgroup_lead` JWT | 403 |
| H22 | `POST /api/sharaf/admin/users/role` | `workgroup_lead` JWT | 403; DB role unchanged |
| H23 | `GET /api/sharaf/admin/users` | no token | 401 |
| H24 | Legacy `POST /api/sharaf/invitations/{id}/respond` expired | user JWT | 410; no points |
| H25 | Legacy respond duplicate accept | user JWT | 409; points once |
| H26 | Unknown route `/api/sharaf/workgroups/999/stats` (unless option B) | any | 404 |
| H27 | Admin JS module and `index.html` include | none | 200 and reference present |
| H28 | `php -l` and response JSON shape (no PHP notices/warnings in body), `Content-Type: application/json` | — | pass |

What it proves: real router, middleware, JSON, status mapping, DB effects, auth boundary.
What it does not prove: browser/device UI rendering and user flows (covered by E2E plan).

---

## 7. Evidence Requirements (All Runs)

Record in a test evidence log:

- Commit hash and working-tree cleanliness (`git status --short`; expected clean or listed exceptions).
- Environment: OS, PHP version, Node version, Flutter version, MySQL version and `SELECT DATABASE()`.
- Exact command line and working directory.
- Exit code, pass/fail/skip counts, and full failure text for failures.
- Database name used and confirmation it was dropped/kept.
- For HTTP tests: method, path, auth role (not token), HTTP status, key JSON fields, resulting DB rows.
- For production: only read-only probes with timestamp; no secrets/tokens.

---

## 8. Order of Test Execution

1. After REM-004/REM-005 locally: PHP lint, Admin node test, Flutter test/analyze, Dart/Flutter release build.
2. On disposable MySQL 8 DB (after migrations applied in clone): six backend suites (70/70 expected) + invariants (13/13 expected or new script).
3. After staging deploy: HTTP integration suite (REM-016).
4. E2E acceptance (REM-017) per separate plan.
5. After production deploy: safe smoke only (section 5 of deployment manifest), plus non-mutating 401/403 checks.

---

## 9. Not Independently Verified Yet

- 70/70 backend suite result and 13/13 invariant result (report-only; disposable DB was dropped after the reported run and not recreated in the read-only audit).
- Android release build reproducibility from current HEAD.
- Production mobile client binary on user devices (not observable via SSH).
- Any load/concurrency performance claim (only single-process tests exist; concurrency checks are specified in security spec for invitation accept but require two real connections).
- Real browser/device E2E (none exists; plan is `FREEBUFF_E2E_ACCEPTANCE_TEST_PLAN.md`).
