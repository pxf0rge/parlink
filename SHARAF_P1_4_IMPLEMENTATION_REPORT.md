# SHARAF P1.4 — Workgroup Member & Leadership Management Report

**Date:** 2026-12-16  
**Scope:** Member Listing, Scoped Role Changes, Suspension/Restoration, Removal/Leaving, Atomic Leadership Transfer, Workgroup Lifecycle, and Single-Active-Lead DB Constraint  
**Production Deployment:** Not executed (awaiting approval)

---

## 1. Initial Verification (`VERIFIED`)
- Verified `master` branch at `23793a8` (P1.3), `9241e3a` (P1.2), `d7c9950` (P1.1).
- Confirmed P1.1–P1.3 schemas and routes are intact.

## 2. Database Constraints & Migration (`COMPLETED`)
- **Migration Script:** `xampp/htdocs/parlink_backend/database/run_sharaf_p1_4_migration.php` + updated `database/sharaf_schema.sql`:
  - Added virtual generated column `active_lead_marker` (`CASE WHEN status = 'active' AND role = 'lead' THEN 1 ELSE NULL END`) and `UNIQUE KEY uk_sharaf_wg_single_active_lead (workgroup_id, active_lead_marker)` on `sharaf_workgroup_members`, enforcing **at most one active `lead` per workgroup** at the database engine level.

## 3. API Endpoint Inventory (`COMPLETED`)

| Method | Route | Auth | Authorization | Codes |
|---|---|---|---|---|
| `GET` | `/api/sharaf/workgroups/{workgroup_id}` | Optional JWT | Public detail (including archived for historical access) | `200`, `404` |
| `PUT` | `/api/sharaf/workgroups/{workgroup_id}` | Required | Assigned `lead_user_id` OR global admin (`admin`, `network_secretary`, `coordinator`) | `200`, `403`, `404`, `422` |
| `POST` | `/api/sharaf/workgroups/{workgroup_id}/archive` | Required | Assigned `lead_user_id` OR global admin | `200`, `403`, `404`, `409` |
| `POST` | `/api/sharaf/workgroups/{workgroup_id}/reactivate` | Required | Assigned `lead_user_id` OR global admin | `200`, `403`, `404`, `409`, `422` |
| `GET` | `/api/sharaf/workgroups/{workgroup_id}/members` | Required | Active workgroup member (`status=active` only), or `lead_user_id` / global admin (any status) | `200`, `403`, `404`, `422` |
| `GET` | `/api/sharaf/workgroups/{workgroup_id}/members/{user_id}` | Required | Active workgroup member, `lead_user_id`, or global admin | `200`, `403`, `404` |
| `PUT` | `/api/sharaf/workgroups/{workgroup_id}/members/{user_id}/role` | Required | `lead_user_id` or global admin (non-lead roles only; no self-change) | `200`, `403`, `404`, `409`, `422` |
| `POST` | `/api/sharaf/workgroups/{workgroup_id}/members/{user_id}/suspend` | Required | `lead_user_id` or global admin (cannot suspend self or owner) | `200`, `403`, `404`, `409`, `422` |
| `POST` | `/api/sharaf/workgroups/{workgroup_id}/members/{user_id}/restore` | Required | `lead_user_id` or global admin (suspended -> active, preserves history) | `200`, `403`, `404`, `409` |
| `POST` | `/api/sharaf/workgroups/{workgroup_id}/members/{user_id}/remove` | Required | `lead_user_id` or global admin (cannot remove owner; sets `status='removed'`) | `200`, `403`, `404`, `409` |
| `POST` | `/api/sharaf/workgroups/{workgroup_id}/leave` | Required | Active member leaving self (owner blocked until transfer; sets `status='left'`) | `200`, `404`, `409` |
| `POST` | `/api/sharaf/workgroups/{workgroup_id}/transfer-leadership` | Required | Assigned `lead_user_id` or global admin (target must be `active` member) | `200`, `403`, `404`, `409`, `422` |

## 4. Role, State & Leadership Behavior (`COMPLETED`)
- `changeMemberRole` permits only `reviewer`, `member`, `observer`; `lead` is rejected (`422`) and self-role-change returns `403`. Global `sharaf_users.role_id` is never modified.
- `suspendMember`, `restoreMember`, `removeMember`, and `leaveWorkgroup` never delete membership rows; historical rows remain intact.
- `transferLeadership` runs in `PDO::beginTransaction()` with `SELECT ... FOR UPDATE`, demotes any prior active `lead` row to `member`, promotes the target active member to `lead`, and updates `sharaf_workgroups.lead_user_id` and `lead_name` atomically.
- All 9 lifecycle events (`member_role_changed`, `member_suspended`, `member_restored`, `member_removed`, `member_left`, `leadership_transferred`, `workgroup_updated`, `workgroup_archived`, `workgroup_reactivated`) are logged atomically in `sharaf_workgroup_activity_log`.

## 5. Tests & Verification (`COMPLETED`)
- **`php -l`:** `0` syntax errors across all 5 modified/created PHP files.
- **`SharafP14ManagementTest.php`:** **`6 passed, 0 failed`**.
- **`SharafP13InvitationTest.php`:** **`6 passed, 0 failed`**.
- **`SharafP12ApplicationTest.php`:** **`9 passed, 0 failed`**.
- **`SharafP11FoundationTest.php`:** **`11 passed, 0 failed`**.

## 6. Files Changed
- `xampp/htdocs/parlink_backend/database/run_sharaf_p1_4_migration.php` (new)
- `xampp/htdocs/parlink_backend/database/sharaf_schema.sql`
- `xampp/htdocs/parlink_backend/services/SharafWorkgroupManagementService.php` (new)
- `xampp/htdocs/parlink_backend/api/Sharaf/SharafWorkgroupsController.php`
- `xampp/htdocs/parlink_backend/index.php`
- `xampp/htdocs/parlink_backend/tests/SharafP14ManagementTest.php` (new)
- `SHARAF_P1_4_IMPLEMENTATION_REPORT.md` (new)

## 7. Remaining Limitations & Production Prerequisites
- Production deployment has not been executed yet; run `run_sharaf_p1_1_migration.php` through `run_sharaf_p1_4_migration.php` sequentially after a `mysqldump` backup when approved.
- Flutter (`P1.5`) and Admin UI (`P1.6`) integrations remain to be implemented.
