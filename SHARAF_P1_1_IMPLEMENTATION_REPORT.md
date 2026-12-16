# SHARAF P1.1 — Workgroup Backend Foundation & Security Remediation Report

**Date:** 2026-12-16  
**Scope:** Backend Security Remediation (`P1.1-A`) & Workgroup Database Foundation (`P1.1-B`)  
**Production Deployment:** Not executed (per P1.1 rule — awaiting explicit approval)

---

## 1. Verification of the Two Security Findings
1. **Global Role Escalation (`SharafProfileController.php:92-157`):** **VERIFIED** before remediation — `listUsers()` and `promoteRole()` allowed `workgroup_lead` to search all users globally and call `SharafUser::updateRole()` on any user without workgroup ownership verification.
2. **Invitation Acceptance Validation (`SharafInvitationService.php:45-80`):** **VERIFIED** before remediation — `respond()` did not verify `status = 'open'`, `expires_at`, `target_role_id` compatibility, active issue/workgroup eligibility, or row-level transaction locking.

## 2. Exact Vulnerabilities Fixed
- **P1.1-A1 (`SharafProfileController.php`):** Added `isGlobalRoleAdmin()` restricting `listUsers()` and `promoteRole()` exclusively to `admin`, `network_secretary`, and `coordinator` (`403 FORBIDDEN` for `workgroup_lead` and normal members). Added canonical role aliases to `$allowedRoles` and sanitized HTTP `500` error messages.
- **P1.1-A2 (`SharafInvitationService.php`, `SharafInvitationsController.php`, `SharafInvitation.php`):**
  - Wrapped `respond()` in `beginTransaction()` with `SELECT ... FOR UPDATE` on `sharaf_users` and `sharaf_collaborations`.
  - Validated invitation existence (`404`), active issue (`422`), active workgroup if workgroups exist (`422`), `status === 'open'` (`409`), non-expired `expires_at` (`410`), and role compatibility via `isRoleCompatible()` (`403`).
  - Blocked repeated `accept` (`409`) and direct `accept` on `declined` invitations (`409`), ensuring `+10` impact points are awarded strictly once.
  - Filtered expired invitations out of `SharafInvitation::getForUserRole()`.
  - **Schema Limitation Documented:** `sharaf_invitations` is currently role-broadcast (`target_role_id`) without `target_user_id`; user-targeted invitations will be added in P1.3.

## 3. Before / After Authorization Behavior

| Endpoint / Method | Before | After | Status |
|---|---|---|---|
| `GET /api/sharaf/admin/users` | `workgroup_lead`, `coordinator`, `admin` | `admin`, `network_secretary`, `coordinator` only (`403` for `workgroup_lead`) | **COMPLETED** |
| `POST /api/sharaf/admin/users/role` | `workgroup_lead`, `coordinator`, `admin` | `admin`, `network_secretary`, `coordinator` only (`403` for `workgroup_lead`) | **COMPLETED** |
| `POST /api/sharaf/invitations/{id}/respond` | Accepted closed, expired, mismatched-role, and repeat requests (`400` on error) | Enforces `open`, `expires_at`, `target_role_id`, active issue/workgroup, `FOR UPDATE` (`403`/`404`/`409`/`410`/`422`) | **COMPLETED WITH LIMITATIONS** (role-broadcast until P1.3) |

## 4. Database Schema Changes
- **`sharaf_workgroups`:** Added `lead_user_id BIGINT UNSIGNED NULL`, `updated_at`, `INDEX idx_sharaf_wg_lead`, and `CONSTRAINT fk_sharaf_wg_lead FOREIGN KEY (lead_user_id) REFERENCES sharaf_users(id) ON DELETE SET NULL`. `lead_name` is preserved intact; no owners auto-assigned.
- **`sharaf_workgroup_members`:** Created with `id`, `workgroup_id`, `user_id`, `role ENUM('lead','reviewer','member','observer')`, `status ENUM('active','suspended','removed','left')`, `joined_at`, `created_at`, `updated_at`, `UNIQUE KEY uk_sharaf_wg_member (workgroup_id, user_id)`, and FKs to `sharaf_workgroups(id)` and `sharaf_users(id)`.
- **`sharaf_workgroup_activity_log`:** Created with `id`, `workgroup_id`, `actor_user_id`, `event_type`, `target_user_id`, `metadata_json`, `created_at`, indexed by `(workgroup_id, created_at)` with FKs.
- **Compatibility:** Existing `sharaf_collaborations` rows and issue-level collaboration workflows remain untouched and operational.

## 5. Migration & Rollback Instructions
- **Forward Migration (Idempotent):**
  `php xampp/htdocs/parlink_backend/database/run_sharaf_p1_1_migration.php`
- **Fresh Schema:** `xampp/htdocs/parlink_backend/database/sharaf_schema.sql` updated to match.
- **Rollback (if needed before P1.2 data is written):**
  1. `DROP TABLE IF EXISTS sharaf_workgroup_activity_log;`
  2. `DROP TABLE IF EXISTS sharaf_workgroup_members;`
  3. `ALTER TABLE sharaf_workgroups DROP FOREIGN KEY fk_sharaf_wg_lead, DROP INDEX idx_sharaf_wg_lead, DROP COLUMN lead_user_id, DROP COLUMN updated_at;`

## 6. Tests Executed & Exact Results
- **PHP Syntax Lint (`php -l`):** `0` errors across all 6 modified/created PHP files.
- **`SharafP11FoundationTest.php`:** **`11 passed, 0 failed`** (local DB + subprocess HTTP `403`/`200` checks).
- **`SharafP0SecurityTest.php`:** **`16 passed, 0 failed`**.
- **`GapGptMigrationTest.php`:** **`9 passed, 0 failed`**.

## 7. Files Changed
- `xampp/htdocs/parlink_backend/api/sharaf/SharafProfileController.php`
- `xampp/htdocs/parlink_backend/api/sharaf/SharafInvitationsController.php`
- `xampp/htdocs/parlink_backend/services/SharafInvitationService.php`
- `xampp/htdocs/parlink_backend/models/SharafInvitation.php`
- `xampp/htdocs/parlink_backend/database/sharaf_schema.sql`
- `xampp/htdocs/parlink_backend/database/run_sharaf_p1_1_migration.php` (new)
- `xampp/htdocs/parlink_backend/tests/SharafP11FoundationTest.php` (new)
- `SHARAF_P1_1_IMPLEMENTATION_REPORT.md` (new)

## 8. Remaining Limitations & Production Prerequisites
- Production database and server have **not** been modified yet (awaiting explicit deployment approval).
- Before deploying P1.1 to production: take a `mysqldump` backup, upload the 5 backend/migration files, and run `php database/run_sharaf_p1_1_migration.php`.
- User-targeted invitations (`target_user_id`) and workgroup-scoped leader endpoints are deferred to P1.2–P1.4.
