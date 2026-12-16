# SHARAF P1.3 — Targeted Workgroup Invitation System Report

**Date:** 2026-12-16  
**Scope:** User-Targeted, Workgroup-Specific Invitations, Atomic Acceptance/Decline, Revocation, Expiration, and Activity Logging  
**Production Deployment:** Not executed (awaiting approval)

---

## 1. Initial Architecture Verification (`VERIFIED`)
- Verified `master` branch at `9241e3a` (P1.2).
- Confirmed `sharaf_invitations` is role-broadcast (`target_role_id`) on `issue_id` and actively used by issue-level workflows (`SharafInvitationService`, `AdminSharafNetworkService`, Flutter `SharafCollaborationsScreen`). A dedicated `sharaf_workgroup_invitations` table was introduced so user-targeted workgroup invitations do not break existing issue-level invitations.
- Confirmed `NotificationService` targets main `users.id` (`sharaf_users.user_id`, nullable for standalone Sharaf OTP users); no dedicated Sharaf notification inbox exists (`NOT IMPLEMENTED` for push/inbox notifications; documented as a limitation).

## 2. Database Changes (`COMPLETED`)
- **Migration Script:** `xampp/htdocs/parlink_backend/database/run_sharaf_p1_3_migration.php` + updated `database/sharaf_schema.sql`:
  - Created `sharaf_workgroup_invitations` with `id`, `workgroup_id`, `inviter_user_id`, `target_user_id`, `target_role ENUM('member','reviewer','observer') DEFAULT 'member'`, virtual `pending_target_user_id`, `message`, `status ENUM('pending','accepted','declined','expired','revoked')`, `expires_at`, `responded_at`, `created_at`, `updated_at`.
  - Enforced `UNIQUE KEY uk_sharaf_wg_pending_inv (workgroup_id, pending_target_user_id)` and FKs to `sharaf_workgroups(id)`, `sharaf_users(id)` (`inviter_user_id` & `target_user_id`).

## 3. API Endpoint Inventory (`COMPLETED`)

| Method | Route | Auth | Authorization | Codes |
|---|---|---|---|---|
| `POST` | `/api/sharaf/workgroups/{workgroup_id}/invitations` | Required | Assigned `lead_user_id` OR global admin (`admin`, `network_secretary`, `coordinator`) | `201`, `401`, `403`, `404`, `409`, `422` |
| `GET` | `/api/sharaf/workgroups/{workgroup_id}/invitations` | Required | Assigned `lead_user_id` OR global admin | `200`, `403`, `404`, `422` |
| `GET` | `/api/sharaf/workgroups/invitations/my` | Required | Authenticated recipient (`target_user_id`) | `200`, `422` |
| `GET` | `/api/sharaf/workgroups/invitations/{id}` | Required | Recipient, inviter, workgroup `lead_user_id`, or global admin | `200`, `403`, `404` |
| `POST` | `/api/sharaf/workgroups/invitations/{id}/accept` | Required | Intended recipient (`target_user_id`) only | `200`, `403`, `404`, `409`, `410`, `422` |
| `POST` | `/api/sharaf/workgroups/invitations/{id}/decline` | Required | Intended recipient (`target_user_id`) only | `200`, `403`, `404`, `409`, `410` |
| `POST` | `/api/sharaf/workgroups/invitations/{id}/revoke` | Required | Inviter, workgroup `lead_user_id`, or global admin | `200`, `403`, `404`, `409` |

## 4. Acceptance, Decline & Revocation Behavior (`COMPLETED`)
- `acceptInvitation` and `declineInvitation` use `PDO::beginTransaction()` + `SELECT ... FOR UPDATE` on invitation, workgroup, and membership rows.
- Expired invitations (`expires_at <= time()`) transition to `status = 'expired'`, log `invitation_expired`, and return HTTP `410 EXPIRED`.
- Acceptance creates a `sharaf_workgroup_members` row with `target_role` (`member`/`reviewer`/`observer`, never `lead`), never modifies global `sharaf_users.role_id`, and records `invitation_accepted`.
- `invitation_created`, `invitation_accepted`, `invitation_declined`, `invitation_revoked`, and `invitation_expired` are logged in `sharaf_workgroup_activity_log`.

## 5. Tests & Verification (`COMPLETED`)
- **`php -l`:** `0` errors across all 5 modified/created PHP files.
- **`SharafP13InvitationTest.php`:** **`6 passed, 0 failed`** (creation validation, self-invite/invalid role/cross-workgroup `403`, suspended member `403`, duplicate pending `409`, recipient-only accept/decline, expired `410`, revoke ownership & repeat `409`, global role untouched, activity log events, issue-level compatibility).
- **`SharafP12ApplicationTest.php`:** **`9 passed, 0 failed`**.
- **`SharafP11FoundationTest.php`:** **`11 passed, 0 failed`**.

## 6. Files Changed
- `xampp/htdocs/parlink_backend/database/run_sharaf_p1_3_migration.php` (new)
- `xampp/htdocs/parlink_backend/database/sharaf_schema.sql`
- `xampp/htdocs/parlink_backend/services/SharafWorkgroupInvitationService.php` (new)
- `xampp/htdocs/parlink_backend/api/Sharaf/SharafWorkgroupsController.php`
- `xampp/htdocs/parlink_backend/index.php`
- `xampp/htdocs/parlink_backend/tests/SharafP13InvitationTest.php` (new)
- `SHARAF_P1_3_IMPLEMENTATION_REPORT.md` (new)

## 7. Remaining Limitations & Production Prerequisites
- Notifications on invitation create/accept/decline are `NOT IMPLEMENTED` because `NotificationService` targets main `users.id` rather than `sharaf_users.id`.
- Production deployment has not been executed yet; run `run_sharaf_p1_1_migration.php`, `run_sharaf_p1_2_migration.php`, and `run_sharaf_p1_3_migration.php` after a `mysqldump` backup when approved.
