# Phase P1.7.1 — Final Regression & Security Remediation Report

**Date:** 2026-12-16  
**Final Classification:** **GO**  
**Scope:** `parlink_backend`, `parlink`, and `admin` (branch `master`, local commit only; no `git push`, no production deployment).

---

## 1. Four Flutter Test Failures and Their Resolution

The 4 legacy Sharaf test files in `parlink/test/features/sharaf/` failed to compile in P1.7 because their test repository doubles used `implements SharafRepository` without implementing the P1.5/P1.7 workgroup methods:
- `test/features/sharaf/sharaf_e2e_flow_test.dart` (`Section9FakeRepository`)
- `test/features/sharaf/sharaf_section6_test.dart` (`FakeSharafRepository`)
- `test/features/sharaf/sharaf_section7_test.dart` (`MockSection7Repository`)
- `test/features/sharaf/sharaf_section8_test.dart` (`Section8FakeRepository`)

**Resolution:** Changed each class declaration from `implements SharafRepository` to `extends Fake implements SharafRepository` (using `package:flutter_test/flutter_test.dart`'s `Fake`). Every existing method override, test case, and assertion was preserved intact. All **50/50** tests in `test/features/sharaf/` now compile and pass.

---

## 2. Virtual Administrative Actor Security Findings

Independent audit of `SharafAuthMiddleware.php`, `SharafWorkgroupManagementService.php`, `SharafWorkgroupApplicationService.php`, and `SharafWorkgroupInvitationService.php` identified and resolved two concrete gaps:

1. **Missing `admin_user_id` Attribution in `sharaf_workgroup_activity_log` (Fixed):**
   - `listActivity()` checked `metadata['admin_user_id']` to label virtual admin actions as `'مدیر سیستم'`, but none of the write paths (`SharafWorkgroupManagementService::logActivity`, `SharafWorkgroupApplicationService::approveApplication`/`rejectApplication`, `SharafWorkgroupInvitationService::revokeInvitation`) persisted `admin_user_id` into `metadata_json`.
   - **Fix:** Added `withAdminMeta()` in `SharafWorkgroupManagementService` and explicit `admin_user_id` metadata attribution in `SharafWorkgroupApplicationService` and `SharafWorkgroupInvitationService` whenever `id <= 0` and `main_user_id > 0`.
2. **`revokeInvitation` Blocked Virtual Admin Actors (Fixed):**
   - `SharafWorkgroupInvitationService::revokeInvitation()` checked `if ($actorId <= 0) throw 401;` before `assertCanManageWorkgroupInvitations()`, blocking virtual admin actors (`id = 0`, `is_admin_panel_actor = true`) from revoking pending invitations.
   - **Fix:** Updated `revokeInvitation()` to permit verified virtual admin actors (`is_admin_panel_actor === true`, `main_user_id > 0`, `role_id === 'admin'`) while still rejecting unauthenticated callers with `401`.

**Verified Invariants:**
- Virtual actors originate only from active DB `users` rows with `role === 'admin'` (`is_active === 1`). Inactive admin accounts (`is_active = 0`) and `citizen` accounts without `sharaf_users` rows are rejected (`null` -> `401`).
- No synthetic `sharaf_users` rows are created; `id = 0` never matches any real `sharaf_users.id` (`AUTO_INCREMENT >= 1`).
- Virtual admin actors are rejected from member-only operations: `submitApplication` (`401`), `leaveWorkgroup` (`401`), `acceptInvitation` (`401`).

---

## 3. Database and Activity Log Compatibility

- `sharaf_workgroup_activity_log.actor_user_id` is `BIGINT UNSIGNED NULL` with `FOREIGN KEY (actor_user_id) REFERENCES sharaf_users (id) ON DELETE SET NULL`.
- All `logActivity()` writes map `$actorUserId > 0 ? $actorUserId : null`, preventing FK violations or accidental association with ID `0`.
- `sharaf_workgroup_applications.reviewed_by` uses `$actorId > 0 ? $actorId : null` with `ON DELETE SET NULL`.
- Verified in `SharafP17IntegrationTest.php` that virtual admin actions persist `actor_user_id = NULL` and `metadata_json.admin_user_id = <users.id>`, and `listActivity()` returns `actor_name = 'مدیر سیستم'`.

---

## 4. Administrative Invitation Permission Decision

- **Create Invitation (`POST /api/sharaf/workgroups/{id}/invitations`):** `sharaf_workgroup_invitations.inviter_user_id` is `NOT NULL` with a foreign key to `sharaf_users(id)`. Creating fake `sharaf_users` profiles or relaxing the FK is explicitly rejected. Therefore, an Admin-only user without a linked `sharaf_users` profile continues to receive `422` (`برای ارسال دعوت‌نامه کارگروه، حساب مدیر باید دارای نمایه فعال در شرف باشد.`), while Admins who *do* have a linked `sharaf_users` profile (or workgroup leaders) can send invitations normally.
- **Revoke Invitation (`POST /api/sharaf/workgroups/invitations/{id}/revoke`):** Explicitly permitted for both verified virtual Admin actors (`role_id === 'admin'`) and workgroup leaders/inviters, with full `admin_user_id` audit attribution.

---

## 5. Exact Commands and Test Results

| Suite | Command | Exit Code | Result |
|---|---|---|---|
| PHP Lint (modified services & tests) | `php -l SharafWorkgroupManagementService.php; php -l SharafWorkgroupApplicationService.php; php -l SharafWorkgroupInvitationService.php` | `0` | 0 syntax errors |
| Backend P0 Security | `php tests/SharafP0SecurityTest.php` | `0` | **16 passed, 0 failed** |
| Backend P1.1 Foundation | `php tests/SharafP11FoundationTest.php` | `0` | **11 passed, 0 failed** |
| Backend P1.2 Applications | `php tests/SharafP12ApplicationTest.php` | `0` | **9 passed, 0 failed** |
| Backend P1.3 Invitations | `php tests/SharafP13InvitationTest.php` | `0` | **6 passed, 0 failed** |
| Backend P1.4 Management | `php tests/SharafP14ManagementTest.php` | `0` | **6 passed, 0 failed** |
| Backend P1.7 Integration & Security | `php tests/SharafP17IntegrationTest.php` | `0` | **22 passed, 0 failed** |
| Admin JS Lint & Tests | `node --check admin/js/modules/sharaf-workgroups.js; node --test admin/tests/sharaf_workgroups.test.mjs` | `0` | **8 passed, 0 failed** |
| Flutter Static Analysis | `flutter analyze lib/features/sharaf test/sharaf_workgroup_management_test.dart test/features/sharaf` | `0` | 0 errors, 0 warnings |
| Flutter Workgroup Tests | `flutter test test/sharaf_workgroup_management_test.dart` | `0` | **5 passed, 0 failed** |
| Flutter Complete Sharaf Suite | `flutter test test/features/sharaf/` | `0` | **50 passed, 0 failed** |

*(Note: `SharafP0SecurityTest.php` line 252 was updated to match `getWorkspaceMessages` `requiresAuth: true` across multi-line `dart format` wrapping.)*

---

## 6. Remaining Limitations

- An Admin-only account (`users.role = 'admin'`) without a linked `sharaf_users` record cannot *create* new workgroup invitations (receives `422` by design due to `inviter_user_id` FK), though it can list, inspect, and revoke invitations.
- Changes are committed locally on `master`; production deployment has not been executed.

---

## 7. Git Commit Hashes

- Prior P1.7 commit: `103e199`
- Current P1.7.1 commit: recorded on `master` in this phase (no `git push`).

---

## Final Classification: **GO**

All P0, P1.1–P1.4, P1.7, Admin JS, and complete Flutter Sharaf test suites pass with exit code `0` and zero failures.
