# Parlink — Independent Feature Verification Matrix

**Audit date:** 2026-12-18
**Scope:** Sharaf workgroup release (P1.1–P1.7.1) plus connected platform items.
**Method:** source inspection at HEAD `53fe88e`, Git history, live production inspection via SSH, read-only HTTP probes, safe local test execution.
**Read-only:** no source, config, database or Git state was changed.

Legend:
- **Verified** = directly observed working with evidence.
- **Partially verified** = code/evidence exists for part of the chain; full chain not proven.
- **Failed** = expected behavior is absent or contradicted by evidence.
- **Not tested** = could not be safely executed in this audit.

---

## 1. Workgroup API Endpoints

All routes exist in local `xampp/htdocs/parlink_backend/index.php:1386-1417`, implemented by `api/sharaf/SharafWorkgroupsController.php` and the three `SharafWorkgroup*Service.php` classes. **None are deployed to production:** live probes return `404`, and production has no controller/service files.

| # | Feature / Endpoint | Entry point | Implementation | Auth | Authorization | Validation / errors | Tests | Production | Status |
|---|---|---|---|---|---|---|---|---|---|
| F01 | List active workgroups `GET /api/sharaf/workgroups` | Flutter `SharafApiClient`, Admin | App service `listWorkgroups` | Optional | Public, active issues only | Active-only filter | Flutter 55 pass (fake); backend test not re-run | **404** | Partially verified |
| F02 | Workgroup detail `GET /api/sharaf/workgroups/{id}` | Flutter detail screen, Admin | Management service `getWorkgroupDetail` | Optional | Public (active+archived) | 404 not found | As above | **404** | Partially verified |
| F03 | Submit application `POST /api/sharaf/workgroups/{id}/apply` | Flutter workgroup detail | Application service `submitApplication` | Required | Real Sharaf user only (`id>0`) | Message ≤1000 chars; 409 duplicate; 422 archived/inactive; 403 suspended | Backend claims P1.2 9/9; not re-run | **404** | Partially verified |
| F04 | My applications `GET /api/sharaf/workgroups/applications/my` | Flutter | Application service `getMyApplications` | Required | Own applications | — | Not re-run | **404** | Partially verified |
| F05 | Application detail `GET /api/sharaf/workgroups/applications/{id}` | Flutter/Admin | Application service `getApplicationDetail` | Required | Applicant, lead, or global admin | IDOR checks | Not re-run | **404** | Partially verified |
| F06 | Cancel application `POST /api/sharaf/workgroups/applications/{id}/cancel` | Flutter/Admin | Application service `cancelApplication` | Required | Applicant only | 409 if not pending | Not re-run | **404** | Partially verified |
| F07 | List applications `GET /api/sharaf/workgroups/{id}/applications` | Admin, Flutter | Application service `listWorkgroupApplications` | Required | Lead or global admin | `?status=` validation | Not re-run | **404** | Partially verified |
| F08 | Approve application `POST /api/sharaf/workgroups/applications/{id}/approve` | Admin, Flutter | Application service `approveApplication` | Required | Lead or global admin | Transaction + `FOR UPDATE`; 409 on duplicate active | Not re-run | **404** | Partially verified |
| F09 | Reject application `POST /api/sharaf/workgroups/applications/{id}/reject` | Admin, Flutter | Application service `rejectApplication` | Required | Lead or global admin | Reason length/format | Not re-run | **404** | Partially verified |
| F10 | Update workgroup `PUT /api/sharaf/workgroups/{id}` | Admin, Flutter lead | Management service `updateWorkgroup` | Required | Lead or global admin | Whitelisted fields; length checks | Not re-run | **404** | Partially verified |
| F11 | Archive workgroup `POST /api/sharaf/workgroups/{id}/archive` | Admin, Flutter | Management service `archiveWorkgroup` | Required | Lead or global admin | 409 if already archived | Not re-run | **404** | Partially verified |
| F12 | Reactivate workgroup `POST /api/sharaf/workgroups/{id}/reactivate` | Admin, Flutter | Management service `reactivateWorkgroup` | Required | Lead or global admin | 409/422 issue inactive | Not re-run | **404** | Partially verified |
| F13 | List members `GET /api/sharaf/workgroups/{id}/members` | Admin, Flutter | Management service `listMembers` | Required | Active member or manager | Status filter/pagination; non-manager cannot see inactive | Not re-run | **404** | Partially verified |
| F14 | Member detail `GET .../members/{user_id}` | Admin, Flutter | Management service `getMemberDetail` | Required | Active member or manager | — | Not re-run | **404** | Partially verified |
| F15 | Change member role `PUT .../members/{user_id}/role` | Admin, Flutter lead | Management service `changeMemberRole` | Required | Lead or global admin | `reviewer/member/observer` only; never touches global `sharaf_users.role_id` | Not re-run | **404** | Partially verified |
| F16 | Suspend member `POST .../members/{user_id}/suspend` | Admin, Flutter lead | Management service `suspendMember` | Required | Lead or global admin | Owner protection 409 | Not re-run | **404** | Partially verified |
| F17 | Restore member `POST .../members/{user_id}/restore` | Admin, Flutter lead | Management service `restoreMember` | Required | Lead or global admin | State checks | Not re-run | **404** | Partially verified |
| F18 | Remove member `POST .../members/{user_id}/remove` | Admin, Flutter lead | Management service `removeMember` | Required | Lead or global admin | Owner protection | Not re-run | **404** | Partially verified |
| F19 | Leave workgroup `POST /api/sharaf/workgroups/{id}/leave` | Flutter member | Management service `leaveWorkgroup` | Required | Active non-owner member | Owner must transfer first (409); virtual admin 401 | Not re-run | **404** | Partially verified |
| F20 | Transfer leadership `POST .../transfer-leadership` | Admin, Flutter lead | Management service `transferLeadership` | Required | Lead or global admin | Target must be active member; transaction | Not re-run | **404** | Partially verified |
| F21 | Create invitation `POST /api/sharaf/workgroups/{id}/invitations` | Admin, Flutter lead | Invitation service `createInvitation` | Required | Lead or global admin | `target_role` enum; `expires_in_days` 1..90; duplicate 409; virtual admin 422 | Not re-run | **404** | Partially verified |
| F22 | List workgroup invitations `GET .../invitations` | Admin, Flutter lead | Invitation service `listWorkgroupInvitations` | Required | Lead or global admin | Status validation | Not re-run | **404** | Partially verified |
| F23 | My invitations `GET /api/sharaf/workgroups/invitations/my` | Flutter | Invitation service `getMyInvitations` | Required | Own invitations | Expiry handling | Not re-run | **404** | Partially verified |
| F24 | Invitation detail `GET .../invitations/{id}` | Flutter/Admin | Invitation service `getInvitationDetail` | Required | Target, lead, or global admin | — | Not re-run | **404** | Partially verified |
| F25 | Accept invitation `POST .../invitations/{id}/accept` | Flutter | Invitation service `acceptInvitation` | Required | Target user only (`id>0`) | Transaction + `FOR UPDATE`; 409/410 states | Not re-run | **404** | Partially verified |
| F26 | Decline invitation `POST .../invitations/{id}/decline` | Flutter | Invitation service `declineInvitation` | Required | Target user only | 409/410 states | Not re-run | **404** | Partially verified |
| F27 | Revoke invitation `POST .../invitations/{id}/revoke` | Admin, Flutter lead | Invitation service `revokeInvitation` | Required | Lead or global admin; virtual admin allowed | Pending only | Not re-run | **404** | Partially verified |
| F28 | Activity log `GET /api/sharaf/workgroups/{id}/activity` | Admin, Flutter activity tab | Management service `listActivity` | Required | Active member, lead, global admin | `event_type` regex, page/limit clamp, actor NULL + `admin_user_id` metadata | Not re-run | **404** | Partially verified |

---

## 2. Client / Platform Features

| # | Feature | Entry point | Implementation | Auth / authz | Tests | Production | Status |
|---|---|---|---|---|---|---|---|
| F29 | Flutter workgroup UI (list, detail, members, applications, invitations, activity) | Sharaf routes / screens | `parlink/lib/features/sharaf/presentation/screens/sharaf_workgroups_screen.dart`, `sharaf_workgroup_detail_screen.dart`, `SharafWorkgroupCubit`, `SharafApiClient` | Uses Sharaf token; role-gated tabs | 55 tests passed locally (fake repos / MockClient) | Production serves `/app` build dated 2026-09-22; no evidence of P1 build deployment | Partially verified |
| F30 | Admin workgroup management module | Admin SPA nav | `admin/js/modules/sharaf-workgroups.js`, wired in `index.html`/`app.js` locally | Admin JWT; `401/403` auth-boundary handling | `node --test` 9/9 pass | **Module 404 on production**; admin files have 0 references | Failed (production) |
| F31 | P1.1–P1.4 database migrations | `database/run_sharaf_p1_[1-4]_migration.php` | Idempotent `INFORMATION_SCHEMA` checks, virtual columns, unique keys | Run as DB admin | Rehearsed on MySQL 8 per report and observed in rehearsal DB (138 tables) | **Not applied to `parlink`** (134 tables, pre-P1 columns) | Partially verified |
| F32 | Admin workgroup stats panel | Admin detail view | Uncommitted change in `sharaf-workgroups.js` calling `GET /api/sharaf/workgroups/{id}/stats` | Admin JWT | Uncommitted test mocks fetch | Route does not exist in backend at all | **Failed** |
| F33 | Flutter Web (`parlink_web`) Sharaf integration | — | 0 references to Sharaf in `parlink_web/lib` | — | — | No P1 web build observed | **Failed / absent** |
| F34 | Representatives Sharaf integration | — | 0 references in `representatives/lib` and `representatives_web/lib` | — | — | `/reps` build dated 2026-09-22 | **Failed / absent** |
| F35 | Workgroup notifications | — | 0 notification calls in workgroup services/controller | — | — | — | **Failed / not implemented** |
| F36 | Backup, restore, and recovery documentation | `/var/backups/parlinkapp` | `SHARAF_P1_8_5_*` reports + recovery doc (untracked) | root only, 0600 | Not re-executed; hash, restore DB, rehearsal DB verified live | Manual backup 2026-12-16; no backup cron | Partially verified |

---

## 3. Cross-Chain / Integration Defects

1. **Production has none of the P1 chain.** Backend routes, controller, services, Admin module, and DB tables are all absent. `parlink_backend/api/sharaf/` has 13 files and no `SharafWorkgroupsController.php`.
2. **Uncommitted Admin code calls a non-existent endpoint.** `sharaf-workgroups.js` (working copy) calls `/api/sharaf/workgroups/${id}/stats`. No route or controller method exists. The accompanying test passes because it mocks `fetch`. This change is not mentioned in any report.
3. **Working tree contradicts the handover report.** The handover says no tracked files are modified; 5 are modified at audit time.
4. **Client coverage is uneven.** Flutter mobile has workgroup screens; `parlink_web` and both representatives apps have zero Sharaf references. Representatives was declared "not applicable" in earlier reports, so MP-side Sharaf workflow remains disconnected by design/omission.
5. **Legacy issue-level collaboration compatibility is unproven.** `test_sharaf_collaborations_end_to_end.php` expects repeat acceptance to be idempotent; P1.1 changed this to `409`. Earlier report documents this as a legacy test expectation conflict. Production still runs the legacy implementation.
6. **No notification integration** for invitations, applications, role changes, or leadership transfer.
7. **Admin accounts without `sharaf_users`** get `422` on invitation create (FK constraint), verified in `SharafWorkgroupInvitationService::createInvitation` lines 22–28. Documented limitation, still present.
8. **Role-change boundary is implemented correctly in local code:** `changeMemberRole` updates only `sharaf_workgroup_members.role`. Activity log uses `actor_user_id = NULL` plus `metadata.admin_user_id` for virtual admin actors, and `listActivity` renders `'مدیر سیستم'`.

---

## 4. Verification Counts

- **Discovered features/items:** 36 (F01–F36)
- **Verified fully (end-to-end, production):** 0
- **Partially verified:** 29 (F01–F29, F31, F36 — local code and/or local tests and/or rehearsal evidence, production missing)
  - Note: F30 counted as failed overall because production lacks it, though local code exists.
- **Failed:** 5 (F30 production deployment, F32 stats panel, F33 Flutter Web, F34 Representatives, F35 notifications)
- **Not tested:** 2 (live E2E user journeys; backend DB regression suites not re-executed in this read-only audit)

Some items overlap categories by design: for example, F01–F28 are "partially verified" locally and "failed" for production deployment. The failed count lists only items with no valid implementation or broken behavior.
