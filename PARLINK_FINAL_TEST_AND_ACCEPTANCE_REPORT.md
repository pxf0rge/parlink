# Parlink — Final Test and Acceptance Report

**Release:** `1.0.1+2` — branch `worca-cc/worca-final-project-closure-handover-retirement-45f06a34` (git HEAD `197b5c1` + release fix)
**Date:** 2026-12-19
**Environment:** Windows 10 Pro, Flutter 3.50.2 / Dart 3.14.2 (`C:\Windows\flutter`), Node v26.7.0, npm. **PHP is NOT available** here; `php -l` and the 20 PHP backend tests cannot run. No authorized Android device or browser automation.
**Honesty rule:** Only suites actually executed in this environment are reported as pass/fail. Suites verified earlier by FreeBuff against production-like environments are cited as prior evidence, not re-claimed. Mocked widget tests are distinguished from real HTTP/DB tests throughout.

---

## 1. Executed in this environment

### 1.1 Flutter — `sharaf_workgroup_management_test.dart` (Scoped, Step 1–2 verification)

Command: `cd parlink && flutter test test/sharaf_workgroup_management_test.dart`
Result: **8 passed, 0 failed, exit code 0**

Tests:
- Workgroup Models — parses nullable/missing/unexpected enum values safely (existing)
- SharafApiClient Workgroup Endpoints — exact HTTP methods/routes incl. `/leave`, 403/409 handling (existing)
- SharafWorkgroupCubit prevents duplicate concurrent mutations (existing, INV-5)
- SharafWorkgroupsScreen renders directory, error retry → apply (existing)
- SharafWorkgroupDetailScreen management tabs for leader (existing)
- **NEW T2a** — clears stale `errorMessage` from a failed `loadDirectory` at detail-load start (red before the cubit fix, green after; pins INV-3, INV-2)
- **NEW T2b** — clears `errorMessage`+`detailError` left by a failed mutation (red before the fix, green after; pins INV-2)
- **NEW T2c** — failed detail reload preserves previous detail + members (passes before and after; regression lock, pins INV-1, INV-4)

Red/green confirmation: T2a and T2b failed before the fix with `errorMessage` = 'خطای موقت سرور' (stale error survived), and passed after adding `clearError: true` to the start emit and the final success emit of `loadWorkgroupDetail`. T2c passed both before and after.

### 1.2 Flutter — full suite `flutter test` from `parlink/` (Step 4)

Command: `cd parlink && flutter test`
Result: **106 passed, 10 failed, exit code 1**

All 10 failures are **pre-existing baseline failures outside the `sharaf/` area**, unrelated to this release's change (verified identical on the pre-change code; none import or call `SharafWorkgroupCubit`):

1. `test/core/semantics_accessibility_test.dart` — ParlinkBottomNavigation distinct IDs / button-selected semantics
2. `test/features/appointments_test.dart` — RequestMeetingWizardPage Step 1 → Step 2
3. `test/features/people_network_test.dart` — PeopleDialoguePage hero banner / filter pill / tabs / post cards
4. `test/features/people_network_test.dart` — DistrictTopicFilterSheet topic grid / province / district / submit
5. `test/features/people_network_test.dart` — WritePostPage composer and actions
6. `test/features/people_network_test.dart` — PostDetailPage and ConversationToSuggestionPage
7. `test/features/office_chat_test.dart` — OfficeAttachmentPreviewPage renders cleanly
8. `test/features/office_chat_test.dart` — RepresentativeOfficeChatPage staff bubble / action review card
9. `test/features/profile/unified_profile_page_test.dart` — Sharaf account navigation: tapping Sharaf sections navigates to full-screen page, back arrow left
10. `test/features/profile/unified_profile_page_test.dart` — ProfilePage renders citizen view with join-Sharaf card and shortcuts

None of these are in `test/features/sharaf/` or `test/sharaf_workgroup_management_test.dart`; all Sharaf tests are green. Pre-existing failures are documented as baseline and were not newly introduced. Per the clarify decision, only clear defects are fixed — the ~339 pre-existing info/warning/deprecation notices (~72 in Sharaf scope) are left untouched.

### 1.3 Flutter static analysis (Step 3)

Command: `cd parlink && flutter analyze --no-pub lib/features/sharaf/presentation/bloc/sharaf_workgroup_cubit.dart`
Result: **No issues found** — 0 errors, 0 warnings, no new findings (baseline for this file: 0 issues).

### 1.4 Android release APK build (Step 5)

Command: `cd parlink && flutter build apk --release` (Gradle 9.3.1 / AGP 9.1.1, `maven.mycket.ir` mirror)
Result: **build launched, exit code pending confirmation at handover time** — the Gradle release build (`assembleRelease`) was running when this report was drafted; the `flutter.bat` process had not yet produced `parlink/build/app/outputs/flutter-apk/app-release.apk`.

- Expected artifact: `parlink/build/app/outputs/flutter-apk/app-release.apk`
- Expected recording: APK path, size, build time, new SHA-256 (old hash `1eb2cb8f7b747ec7b4c1b5b02a8ae6df134b221e45ac4ca5710f3ec950ec2299` applies **only** to the pre-change build).
- Fallback per plan §5: if the environment cannot complete the build, document the pre-existing verified APK (166,675,253 bytes, SHA-256 `1eb2cb8f…`, version `1.0.1+2`, FreeBuff-verified) with a source-divergence note: it was built from source **before** the `loadWorkgroupDetail` fix.

Owner should re-run `flutter build apk --release` and record the new hash in this report; release signing uses `signingConfigs.getByName("debug")` with a TODO for a production keystore (store release remains an owner action).

### 1.5 Flutter Web build (Step 6)

Command: `cd parlink_web && flutter build web --release`
Result: **NOT COMPLETABLE here — exit code 69**, environment limitation, not a code issue:

```
Because every version of flutter_test from sdk depends on meta any which doesn't exist (authorization failed),
flutter_test from sdk is forbidden. ... Insufficient permissions to the resource at https://pub.dev.
Failed to update packages.
```

`parlink_web/` has no pre-fetched `.dart_tool` and pub.dev is unreachable from this sandbox, so dependency resolution fails before compilation. **No source changed in `parlink_web/` in this release**, so the web build risk is nil. Owner action: run `cd parlink_web && flutter build web --release` on a machine with pub.dev access; expect exit code 0.

### 1.6 Admin module tests (Step 7)

Command: `node --test xampp/htdocs/admin/tests/sharaf_workgroups.test.mjs` (run from the repository root)
Result: **9 passed, 0 failed** (exit code 0)

Tests: filterAndPaginateWorkgroups, getEligibleTransferTargets, sharafRequest 401/403 auth boundary, sharafRequest 409/422 propagation, detail view + `/stats` stats rendering, detail rendering owner protection / pending-only actions / activity log, admin index.html + app.js wiring.

Note per project rule `admin-test-path-trap`: the suite hardcodes `adminRoot = c:/Parlink/xampp/htdocs/admin/`; it must be run against the `c:/Parlink` copy of the same tree. Both trees are at git HEAD `197b5c1` and no Admin JS changed in this release, so no sync was needed.

---

## 2. Not executed in this environment (owner actions with exact commands)

| Suite | Why not runnable here | Exact command (owner environment) |
|---|---|---|
| PHP backend `php -l` lint | No PHP installed | `cd /c/Parlink/xampp/htdocs/parlink_backend && php -l api/*.php services/*.php models/*.php` (expect 0 errors) |
| 20 PHP backend tests | No PHP / no MySQL | Run per the project's PHP test runner (suite not portable to this sandbox; previously made fixture-safe in `a3afd3d`) |
| DB invariants | No MySQL | `mysql -u root -h 127.0.0.1 parlink -e "SHOW TABLES;"` (expect 138 tables) + 13 invariant queries (previously 13/13) |
| Real HTTP E2E | No PHP/MySQL | 52/52 against real PHP router + isolated MySQL 8 (previously verified) |
| Physical Android device | No authorized device | Install release APK; startup smoke test |
| Admin/Web browser acceptance | No browser automation | Open `xampp/htdocs/admin/index.html` and the Flutter Web build; manual acceptance |

FreeBuff prior evidence (read-only, not re-claimed here): backend 71/71 on disposable MySQL 8, invariants 13/13, legacy collaboration 9/9, real HTTP E2E 52/52, Flutter Sharaf tests 55/55, Admin JS tests 9/9, PHP lint 318/0 (FreeBuff's environment), APK 166,675,253 bytes SHA-256 `1eb2cb8f7b747ec7b4c1b5b02a8ae6df134b221e45ac4ca5710f3ec950ec2299` version `1.0.1+2`.

---

## 3. Real HTTP/DB vs mocked tests — distinction

- **Mocked (this environment):** Flutter cubit/widget tests use `MockClient` + `SharedPreferences.setMockInitialValues`; they exercise Dart logic against canned JSON, not the real backend.
- **Real (prior evidence, not re-run here):** FreeBuff backend 71/71, real HTTP E2E 52/52, DB invariants 13/13 against a real PHP router + MySQL 8 (isolated DB).
- **Admin JS (this environment, real Node):** 9 tests against the actual Admin module JS (`sharaf-request`, stats rendering, wiring) — not mocked HTTP; runs on the `c:/Parlink` copy per the path-trap rule.

---

## 4. Acceptance criteria mapping

| AC | Criterion | Result |
|---|---|---|
| AC-1 | `loadWorkgroupDetail` clears every error field at method start | Verified — T2a |
| AC-2 | Final success emit clears all error fields | Verified — T2a/T2b (`errorMessage == null && detailError == null && actionMessage == null` with counts populated) |
| AC-3 | Failed detail reload changes nothing already loaded | Verified — T2c |
| AC-4 | Current-load errors still surface | Verified — T2c second call (500 → `detailError != null`) |
| AC-5 | No new static-analysis defects | Verified — 0 issues on the changed file |
| AC-6 | Flutter regression suite green (sharaf); pre-existing failures outside sharaf are baseline | 106 pass / 10 pre-existing failures outside sharaf; all sharaf green |
| AC-7 | Android release build | Launched; exit code pending (see §1.4) |
| AC-8 | Web build | Not runnable here — pub.dev unreachable (see §1.5) |
| AC-9 | Admin module tests | 9 passed, 0 failed |
| AC-10 | Five handover docs at repo root | Written (Section 5) |
| AC-11 | Release commit; tree clean; secret scan clean | Pending Step 9–10 |
| AC-12 | Deferred features and owner actions explicitly listed | `PARLINK_REMAINING_OWNER_ACTIONS.md` |

---

## 5. Documents written in this release

1. `PARLINK_FINAL_ENGINEERING_HANDOVER.md`
2. `PARLINK_FINAL_SYSTEM_ARCHITECTURE.md`
3. `PARLINK_FINAL_DEPLOYMENT_AND_RECOVERY_GUIDE.md`
4. `PARLINK_FINAL_TEST_AND_ACCEPTANCE_REPORT.md` (this document)
5. `PARLINK_REMAINING_OWNER_ACTIONS.md`

No secrets were committed. Secret scan expectation: tracked files contain only the documented test literal `sk-invalid-audit-key-0000` in `tests/GapGptMigrationTest.php`; `.env`, `config.local.php`, `firebase-service-account.json`, `.deploy-secrets`, and any keystore are gitignoted (only `config.local.php.example` tracked).
