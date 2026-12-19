# Phase P1.8 — Independent Production Readiness Audit

**Date:** 2026-12-16  
**Audit Type:** Strictly Read-Only Independent Verification  
**Final Classification:** **CONDITIONAL GO**

---

## 1. Executive Summary

An independent, read-only audit of the Sharaf Workgroup Management system (Phases P1.1–P1.7.1) was conducted across `parlink`, `parlink_backend`, `admin`, and `representatives`. All core backend APIs, database invariants, virtual admin security boundaries, activity logging, Admin Panel integration, and Flutter integration are **VERIFIED** locally, and all automated test suites pass with exit code `0`. Because production database version, production `config.local.php`, and live production HTTP concurrency remain **UNVERIFIED** in a read-only local audit, the system is classified as **CONDITIONAL GO** pending pre-deployment verification checks.

---

## 2. Final Classification

**CONDITIONAL GO** — Zero Critical or High code/security defects remain; 4 explicit operational/environment conditions must be verified prior to/during coordinated production deployment (Section 15).

---

## 3. Repository and Commit Integrity

All four directories reside under the single monorepo `c:\Parlink` (branch `master`, no separate `.git` in `parlink`, `xampp/htdocs/parlink_backend`, `xampp/htdocs/admin`, or `representatives`).

| Repository / App | Branch | HEAD | P1 Implementation Status | Uncommitted / Untracked Notes |
|---|---|---|---|---|
| `parlink_backend` | `master` | `d73160f` | **VERIFIED** (P1.1–P1.4, P1.7, P1.7.1 present) | Untracked case-duplicate artifact `api/sharaf/SharafWorkgroupsController.php` alongside tracked `api/Sharaf/SharafWorkgroupsController.php` |
| `parlink` | `master` | `d73160f` | **VERIFIED** (P1.5, P1.7, P1.7.1 present) | Clean |
| `admin` | `master` | `d73160f` | **VERIFIED** (P1.6, P1.7 present) | Clean |
| `representatives` | `master` | `d73160f` | **NOT APPLICABLE** (0 references to `sharaf` or `workgroup` in `representatives/lib`) | Clean |

Observed P1 commit chain on `master`: `d7c9950` (P1.1) -> `9241e3a` (P1.2) -> `23793a8` (P1.3) -> `ebc1736` (P1.4) -> `d9bd3c4` (P1.5) -> `d7860b3` (P1.6) -> `103e199` (P1.7) -> `d73160f` (P1.7.1).

---

## 4. Database and Migration Compatibility

- **Local Engine:** `10.4.32-MariaDB` (**VERIFIED**).
- **Production Engine:** **UNVERIFIED** (must be confirmed `MariaDB >= 10.2` or `MySQL >= 5.7` / `8.0` before running migrations).
- **Migration Scripts Audited:**
  - `run_sharaf_p1_1_migration.php`: Adds `sharaf_workgroups.lead_user_id` (`NULL`, `FK ON DELETE SET NULL`), `updated_at`, `sharaf_workgroup_members`, `sharaf_workgroup_activity_log` (`actor_user_id NULL ON DELETE SET NULL`). Idempotent via `INFORMATION_SCHEMA` checks (**VERIFIED**).
  - `run_sharaf_p1_2_migration.php`: Adds virtual column `active_user_id` + `uk_sharaf_wg_active_member`, drops legacy `uk_sharaf_wg_member`, creates `sharaf_workgroup_applications` with `pending_user_id` + `uk_sharaf_wg_pending_app` (**VERIFIED**).
  - `run_sharaf_p1_3_migration.php`: Creates `sharaf_workgroup_invitations` with `pending_target_user_id` + `uk_sharaf_wg_pending_inv` and `inviter_user_id NOT NULL FK` (**VERIFIED**).
  - `run_sharaf_p1_4_migration.php`: Adds `active_lead_marker` + `uk_sharaf_wg_single_active_lead` (**VERIFIED**).
- **DB-Enforced vs PHP-Enforced Invariants:**
  - DB-enforced: At most 1 active membership per `(workgroup_id, user_id)`, at most 1 active `lead` per workgroup, at most 1 `pending` application per `(workgroup_id, user_id)`, at most 1 `pending` invitation per `(workgroup_id, target_user_id)`, valid `ENUM` roles/statuses, historical row preservation.
  - PHP-enforced: Archived workgroups reject new applications/invitations (`422`), owner cannot leave/be suspended/be removed before leadership transfer (`409`).

---

## 5. Virtual Admin Security

Audited `SharafAuthMiddleware.php`, `SharafWorkgroupManagementService.php`, `SharafWorkgroupApplicationService.php`, `SharafWorkgroupInvitationService.php`, and `SharafWorkgroupsController.php`:
- **Identity (`VERIFIED`):** Virtual actor (`id = 0`, `main_user_id = users.id`, `role_id = 'admin'`, `is_admin_panel_actor = true`) is only constructed when `resolveSharafUser()` finds no `sharaf_users` row, JWT `type === 'access'`, and DB `users` row has `role === 'admin'` and `is_active === 1`. No synthetic `sharaf_users` row is created.
- **Boundary Enforcement (`VERIFIED`):** Virtual admin cannot `submitApplication` (`401`), `leaveWorkgroup` (`401`), `acceptInvitation` (`401`), or `createInvitation` (`422`, preserving `inviter_user_id` FK). Can `revokeInvitation`, review applications, manage members/lifecycle, transfer leadership, and read `listActivity`.
- **Attribution (`VERIFIED`):** `logActivity` writes `actor_user_id = NULL` and `metadata_json.admin_user_id = users.id`; `listActivity()` renders `actor_name = 'مدیر سیستم'`.

---

## 6. API Contract Matrix

All 28 endpoints under `/api/sharaf/workgroups*` were cross-checked between `index.php`, `SharafWorkgroupsController.php`, Flutter `SharafApiClient` (`lib/features/sharaf/data/datasources/sharaf_api_client.dart`), and Admin `sharaf-workgroups.js`:
- Paths, HTTP methods, query parameters (`status`, `page`, `limit`, `event_type`), bodies (`name_fa`, `target_role`, `message`, `rejection_reason`, `target_user_id`, `expires_in_days`, `role`, `reason`), and response envelopes (`{ data, meta }` / `{ success, data }`) are **VERIFIED** compatible across Backend, Flutter, and Admin.
- Admin `sharafRequest()` handles `401`/`403` without calling `AdminApi.logout()`.

---

## 7. Authorization Matrix

Derived directly from backend services (`A` = ALLOWED, `D` = DENIED, `C` = CONDITIONAL):

| Operation | Unauth | Non-Member | Active Member | Owner (`lead`) | Global Admin (`sharaf_users`) | Virtual Admin (`users.role=admin`) | Inactive Admin |
|---|---|---|---|---|---|---|---|
| View active workgroups / detail | A | A | A | A | A | A | D (`401` if auth) |
| Apply / Cancel own application | D (`401`) | A | D (`409`) | D (`409`) | A | D (`401`) | D (`401`) |
| Approve / Reject application | D (`401`) | D (`403`) | D (`403`) | A | A | A | D (`401`) |
| Create invitation | D (`401`) | D (`403`) | D (`403`) | A | A | D (`422`) | D (`401`) |
| Revoke invitation | D (`401`) | D (`403`) | D (`403`) | A | A | A | D (`401`) |
| Accept / Decline own invitation | D (`401`) | A (target) | D (`409`) | D (`409`) | A (target) | D (`401`) | D (`401`) |
| View active members | D (`401`) | D (`403`) | A | A | A | A | D (`401`) |
| Manage members / Transfer / Archive | D (`401`) | D (`403`) | D (`403`) | A | A | A | D (`401`) |
| Leave workgroup | D (`401`) | D (`403`) | A | D (`409`) | C (if member) | D (`401`) | D (`401`) |
| View activity log | D (`401`) | D (`403`) | A | A | A | A | D (`401`) |

---

## 8. Transaction and Concurrency Review

- **Atomic Transactions & Locking (`VERIFIED`):** Application approval/rejection, invitation creation/acceptance/revocation, member role/suspend/restore/remove/leave, leadership transfer, and archive/reactivate all execute inside `beginTransaction()` / `commit()` / `rollBack()` with `SELECT ... FOR UPDATE` on target rows and DB unique constraints catching race conditions (`PDOException` `23000` -> `409`).
- **Live HTTP Multi-Process Concurrency (`UNVERIFIED`):** Verified via single-process PHP + MariaDB transactions and DB constraint tests, not multi-client concurrent HTTP load against production.

---

## 9. Production Configuration

- `parlink/lib/core/config/api_config.dart`: `productionBaseUrl = 'https://parlinkapp.ir/parlink_backend'` (**VERIFIED**).
- `admin/js/admin-api.js`: dynamically uses `${protocol}//${hostname}/parlink_backend` (**VERIFIED**).
- `parlink_backend/config/config.php`: contains local defaults (`env = 'local'`, `debug = true`, `allowed_origins = ['*']`) overridden by `config.local.php`. Production `config.local.php` values on the remote server are **UNVERIFIED** in this local read-only audit.

---

## 10. Client Release Readiness

- **Flutter (`parlink`):** Routing, state management (`SharafWorkgroupCubit`), loading/error/empty states, role-gated management tabs, and activity tab are **VERIFIED**. Release binary build (`flutter build apk` / `ipa`) was not executed (**UNVERIFIED**).
- **Admin (`admin`):** Navigation, list/detail/tabs, `expires_in_days`, activity filtering/pagination, and `401`/`403` boundary handling are **VERIFIED**.
- **Representatives (`representatives`):** **NOT APPLICABLE** — zero references to Sharaf or workgroups.

---

## 11. Test Evidence and Coverage Gaps

All checks observed passing in P1.7.1 (head `d73160f`):
- PHP lint (`php -l`): exit `0`.
- `SharafP0SecurityTest.php`: **16/16 passed** (real DB + static source checks).
- `SharafP11FoundationTest.php`: **11/11 passed** (real DB).
- `SharafP12ApplicationTest.php`: **9/9 passed** (real DB).
- `SharafP13InvitationTest.php`: **6/6 passed** (real DB).
- `SharafP14ManagementTest.php`: **6/6 passed** (real DB).
- `SharafP17IntegrationTest.php`: **22/22 passed** (real DB + auth boundary + DB constraints).
- `sharaf_workgroups.test.mjs`: **8/8 passed** (Node.js mocked `fetch`).
- `flutter analyze lib/features/sharaf test/sharaf_workgroup_management_test.dart test/features/sharaf`: exit `0`.
- `flutter test test/sharaf_workgroup_management_test.dart`: **5/5 passed** (MockClient HTTP).
- `flutter test test/features/sharaf/`: **50/50 passed** (Fake repositories).
- **Coverage Gap:** No live HTTP end-to-end tests against Apache/Nginx + PHP-FPM router.

---

## 12. Findings by Severity

| Severity | Repo | Target | Evidence & Impact | Required Remediation | Blocks Deploy? |
|---|---|---|---|---|---|
| **Medium** | `parlink_backend` | `api/sharaf/SharafWorkgroupsController.php` (untracked lowercase duplicate) | `git status` shows untracked lowercase path alongside tracked `api/Sharaf/SharafWorkgroupsController.php`; Linux is case-sensitive | Ensure only `api/Sharaf/SharafWorkgroupsController.php` is deployed on Linux | Condition (pre-deploy) |
| **Medium** | `parlink_backend` | Production DB & `config.local.php` | Production MySQL/MariaDB version (`>=10.2` / `>=5.7`) and `config.local.php` (`debug=false`, JWT secret, CORS) are unverified locally | Run pre-flight `SELECT VERSION()` and verify `config.local.php` on server | Condition (pre-deploy) |
| **Low** | `parlink_backend` | `sharaf_workgroup_invitations.inviter_user_id` | Admin-only accounts without `sharaf_users` receive `422` on `createInvitation` (by design) | Documented operational behavior; link `sharaf_users` if Admin must send invites | No |

---

## 13. Deployment Sequence (Proposed Only — Not Executed)

1. Full production DB backup (`mysqldump`) + verify no duplicate active `lead` rows in `sharaf_workgroup_members`.
2. Verify production DB engine supports virtual generated columns (`SELECT VERSION()`).
3. Run migrations sequentially: `run_sharaf_p1_1_migration.php` -> `p1_2` -> `p1_3` -> `p1_4`.
4. Deploy `parlink_backend` (verifying `api/Sharaf/SharafWorkgroupsController.php` casing and `config.local.php`).
5. Deploy `admin` (`index.html`, `js/app.js`, `js/modules/sharaf-workgroups.js`).
6. Build and distribute `parlink` Flutter release (`representatives` unaffected).
7. Run read-only post-deploy smoke tests (`GET /api/sharaf/workgroups`, Admin login + workgroup detail + activity log).

---

## 14. Rollback Plan

- Code rollback: revert `parlink_backend` and `admin` to pre-P1 release tag.
- Database rollback: `run_sharaf_p1_4_migration.php` (`active_lead_marker`) and `p1_2` (`active_user_id`) alter existing `sharaf_workgroup_members` indexes/columns; **cannot be safely auto-rolled back without restoring the pre-migration `mysqldump` backup**.

---

## 15. Required Conditions Before Production

1. Verify production MySQL/MariaDB version (`MariaDB >= 10.2` or `MySQL >= 5.7`).
2. Take and verify pre-migration production DB backup + check existing `sharaf_workgroup_members` lead uniqueness.
3. Verify production `config.local.php` (`app.env = 'production'`, `app.debug = false`, production secrets/CORS).
4. Ensure case-sensitive Linux deployment uses `api/Sharaf/SharafWorkgroupsController.php` cleanly.

---

## 16. Final Recommendation

**CONDITIONAL GO** — Proceed to coordinated production deployment only after completing the 4 pre-deployment verification conditions in Section 15.
