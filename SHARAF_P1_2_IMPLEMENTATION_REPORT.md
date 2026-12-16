# SHARAF P1.2 — Workgroup Membership Application Management Report

**Date:** 2026-12-16  
**Scope:** Workgroup-Specific Application Submission, Review, Approval/Rejection, Historical Membership Preservation, and Activity Logging  
**Production Deployment:** Not executed (awaiting approval)

---

## 1. Initial Schema Verification (`VERIFIED`)
- Verified commit `d7c9950` (`master`) and local MariaDB `10.4.32` tables (`sharaf_workgroups`, `sharaf_workgroup_members`, `sharaf_workgroup_activity_log`, `sharaf_collaborations`).
- Identified that `uk_sharaf_wg_member (workgroup_id, user_id)` in P1.1 would block re-inserting a new `active` membership row while preserving a historical `left`/`removed` row.

## 2. Database Changes (`COMPLETED`)
- **Migration Script:** `xampp/htdocs/parlink_backend/database/run_sharaf_p1_2_migration.php` + updated `database/sharaf_schema.sql`:
  1. **`sharaf_workgroup_members`:** Added virtual generated column `active_user_id` (`CASE WHEN status = 'active' THEN user_id ELSE NULL END`), added `UNIQUE KEY uk_sharaf_wg_active_member (workgroup_id, active_user_id)`, added `idx_wg_mem_wg`, and dropped `uk_sharaf_wg_member`. Historical `left`/`removed` rows are preserved intact while at most one `active` membership per `(workgroup_id, user_id)` is enforced at the DB level.
  2. **`sharaf_workgroup_applications`:** Created with `id`, `workgroup_id`, `user_id`, `message`, `status ENUM('pending','approved','rejected','cancelled')`, virtual column `pending_user_id`, `UNIQUE KEY uk_sharaf_wg_pending_app (workgroup_id, pending_user_id)`, `reviewed_by`, `reviewed_at`, `rejection_reason`, `created_at`, `updated_at`, and FKs to `sharaf_workgroups(id)`, `sharaf_users(id)` (`user_id` & `reviewed_by`).

## 3. API Endpoint Inventory (`COMPLETED`)

| Method | Route | Auth | Authorization | Codes |
|---|---|---|---|---|
| `GET` | `/api/sharaf/workgroups` | Optional JWT | Public list of active workgroups + caller status | `200`, `500` |
| `POST` | `/api/sharaf/workgroups/{workgroup_id}/apply` | Required (`sharafAuthMiddleware`) | Authenticated user only (`403` if `user_id` spoofed) | `201`, `401`, `403`, `404`, `409`, `422` |
| `GET` | `/api/sharaf/workgroups/applications/my` | Required | Caller's own applications | `200`, `500` |
| `GET` | `/api/sharaf/workgroups/{workgroup_id}/applications` | Required | Assigned `lead_user_id` OR global admin (`admin`, `network_secretary`, `coordinator`) | `200`, `403`, `404`, `422` |
| `GET` | `/api/sharaf/workgroups/applications/{id}` | Required | Applicant OR workgroup reviewer (`403` otherwise) | `200`, `403`, `404` |
| `POST` | `/api/sharaf/workgroups/applications/{id}/cancel` | Required | Applicant only (`pending` -> `cancelled`) | `200`, `403`, `404`, `409` |
| `POST` | `/api/sharaf/workgroups/applications/{id}/approve` | Required | Assigned `lead_user_id` OR global admin | `200`, `403`, `404`, `409`, `422` |
| `POST` | `/api/sharaf/workgroups/applications/{id}/reject` | Required | Assigned `lead_user_id` OR global admin | `200`, `403`, `404`, `409`, `422` |

## 4. Authorization, Transaction & Concurrency Strategy (`COMPLETED`)
- Ownership is verified strictly via `sharaf_workgroups.lead_user_id` or global administrative roles (`admin`, `network_secretary`, `coordinator`) — never via global `workgroup_lead` alone or `lead_name` string.
- `submitApplication`, `approveApplication`, `rejectApplication`, and `cancelApplication` run inside `PDO::beginTransaction()` with `SELECT ... FOR UPDATE` row locks on workgroup, application, and membership rows, plus DB unique constraints (`uk_sharaf_wg_pending_app`, `uk_sharaf_wg_active_member`).
- Approved members receive the default `member` role only.
- Lifecycle events (`application_submitted`, `application_approved`, `application_rejected`, `application_cancelled`) are recorded atomically in `sharaf_workgroup_activity_log`.

## 5. Tests & Verification (`COMPLETED`)
- **`php -l`:** `0` syntax errors across all 6 modified/created PHP files.
- **`SharafP12ApplicationTest.php`:** **`9 passed, 0 failed`** (submission validation, spoofing rejection, duplicate pending, cross-workgroup leader `403`, atomic approval, rejection without membership, reapplication after rejection, reapplication after `left` preserving historical row, activity log events, issue collaboration compatibility).
- **`SharafP11FoundationTest.php`:** **`11 passed, 0 failed`**.
- **`SharafP0SecurityTest.php`:** **`16 passed, 0 failed`**.

## 6. Files Changed
- `xampp/htdocs/parlink_backend/database/run_sharaf_p1_2_migration.php` (new)
- `xampp/htdocs/parlink_backend/database/sharaf_schema.sql`
- `xampp/htdocs/parlink_backend/services/SharafWorkgroupApplicationService.php` (new)
- `xampp/htdocs/parlink_backend/api/Sharaf/SharafWorkgroupsController.php` (new)
- `xampp/htdocs/parlink_backend/bootstrap.php`
- `xampp/htdocs/parlink_backend/index.php`
- `xampp/htdocs/parlink_backend/tests/SharafP12ApplicationTest.php` (new)
- `SHARAF_P1_2_IMPLEMENTATION_REPORT.md` (new)

## 7. Remaining Limitations & Production Prerequisites
- Production deployment has not been executed yet. Before deploying, run both `run_sharaf_p1_1_migration.php` and `run_sharaf_p1_2_migration.php` after a `mysqldump` backup.
- Per-endpoint HTTP rate limiting was not added in P1.2 (protected by DB uniqueness & auth; `NOT IMPLEMENTED` for rate-limit middleware).
- User-targeted invitations (`P1.3`) and member role/suspension/leave endpoints (`P1.4`) are deferred to their respective phases.
