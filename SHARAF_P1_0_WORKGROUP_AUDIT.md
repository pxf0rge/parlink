# SHARAF P1.0 — Workgroup Management Architecture Audit

**Audit Date:** 2026-12-16  
**Mode:** Strictly Read-Only Architecture & Security Audit  
**Scope:** `parlink` (Flutter citizen app), `parlink_backend` (PHP API + Production MySQL), `representatives` (Flutter MP app), `admin` (Web admin panel)

---

## 1. Executive Summary
Workgroup Management in Parlink Sharaf currently operates as an **issue-scoped collaboration wrapper** rather than a true workgroup-scoped membership and leadership system. While users can view issue-linked workgroups, apply to an issue (`join_status = 'pending'`), respond to role-broadcast invitations (`accept`/`decline`/`reopen`), and chat in issue workspaces, **workgroups themselves have no `lead_user_id`, no `sharaf_workgroup_members` table, no leader-side application review endpoints, no targeted user invitations, no member removal/suspension/role-management within a workgroup, and no membership audit history**. Additionally, two **High** authorization flaws exist in `SharafProfileController::promoteRole` (unscoped cross-platform role escalation by any `workgroup_lead`) and `SharafInvitationService::respond` (unvalidated self-acceptance of closed, expired, or mismatched-role invitations).

---

## 2. Existing Architecture
- **Issue-Centric Grouping (`sharaf_issues` -> `sharaf_workgroups`):** Workgroups are rows in `sharaf_workgroups` linked to `sharaf_issues(id)` with a free-text `lead_name` string and optional `target_role`.
- **Issue-Scoped Membership (`sharaf_collaborations`):** User participation is tracked per `(user_id, issue_id)`, not per `workgroup_id`. Once `join_status = 'accepted'`, the user gains access to `/api/sharaf/workspace/{issue_id}/*` for all workgroups under that issue.
- **Role-Broadcast Invitations (`sharaf_invitations`):** Invitations are broadcast to a `target_role_id` on an `issue_id` (not to individual users or specific workgroups).

---

## 3. Database Relationship Map (Production DB Verified)

| Table | Purpose | Primary Key | Relationships | Constraints & Indexes | Status Fields | Integrity Findings |
|---|---|---|---|---|---|---|
| `sharaf_workgroups` (`rows=7`) | Display metadata for issue workgroups | `id` (`BIGINT UNSIGNED`) | FK `issue_id` -> `sharaf_issues(id) ON DELETE CASCADE` | `KEY fk_sharaf_wg_issue(issue_id)` | `status`: `enum('active','archived')` | **MISSING** `lead_user_id` FK, `updated_at`, and member link. `lead_name` is plain text. |
| `sharaf_collaborations` (`rows=10`) | Tracks user join status per issue | `id` (`BIGINT UNSIGNED`) | FK `user_id` -> `sharaf_users(id)`, FK `issue_id` -> `sharaf_issues(id)` | `UNIQUE uk_sharaf_user_issue(user_id, issue_id)` | `join_status`: `enum('none','pending','accepted','declined')` | **MISSING** `workgroup_id` FK, FK on `invitation_id`, `suspended`/`removed` states, and `decided_by` audit column. |
| `sharaf_invitations` (`rows=9`) | Role-targeted open calls per issue | `id` (`BIGINT UNSIGNED`) | FK `issue_id` -> `sharaf_issues(id)`, FK `target_role_id` -> `sharaf_roles(id)` | `KEY fk_sharaf_inv_issue`, `KEY fk_sharaf_inv_role` | `status`: `enum('open','closed')` | **MISSING** `workgroup_id`, `target_user_id`, `invited_by_user_id`. `expires_at` exists in schema but is ignored in code. |
| `sharaf_users` (`rows=32`) | Specialist profiles & roles | `id` (`BIGINT UNSIGNED`) | FK `role_id` -> `sharaf_roles(id)` | `UNIQUE phone(phone)` | `is_active` (`0/1`), `is_coordinator` (`0/1`) | `coordinator` and `admin` are checked in controllers but not rows in `sharaf_roles`. |
| `sharaf_roles` (`rows=16`) | Role catalog (legacy + canonical aliases) | `id` (`VARCHAR(32)`) | Referenced by `sharaf_users`, `sharaf_invitations` | `PRIMARY KEY (id)` | `is_active` (`0/1`) | Dual naming (`academia`/`university_prof`, `expert`/`specialist`, `innovation`/`young_innovator`, `ngo`/`civic_lead`, `media`/`press_rep`, `mp_office`/`mp_rep`). |
| `sharaf_issues` (`rows=4`) | Strategic policy issues | `id` (`VARCHAR(64)`) | Parent of workgroups, invitations, collaborations, records | `PRIMARY KEY (id)` | `priority_level`, `is_active` | **VERIFIED** (18 columns intact). |
| `sharaf_records` (`rows=13`) | Member submissions & outputs | `id` (`VARCHAR(64)`) | FK `user_id` -> `sharaf_users(id)`, FK `issue_id` -> `sharaf_issues(id)` | `idx_sharaf_rec_user`, `idx_sharaf_rec_issue`, `idx_sharaf_rec_status` | `draft`, `submitted`, `reviewing`, `revise_requested`, `approved`, `packet_ready`, `archived` | Tied to `issue_id`, not `workgroup_id`. |
| `sharaf_workspace_messages` (`rows=0`) | Workspace chat messages | `id` (`BIGINT UNSIGNED`) | FK `issue_id` -> `sharaf_issues(id)` | `KEY idx_wm_issue(issue_id)` | — | **MISSING** FK on `user_id` -> `sharaf_users(id)` and optional `workgroup_id`. |

**Missing Tables:** `sharaf_workgroup_members`, `sharaf_workgroup_activity_log` (audit/membership history).

---

## 4. Complete API Inventory

| Method | Route | Controller / Service | Auth & Authorization | Status & Gaps |
|---|---|---|---|---|
| `GET` | `/api/sharaf/issues` | `SharafIssuesController::list` | Optional JWT (`authenticateOptional`) | **VERIFIED** — returns `workgroups_count`, `collaborators_count`, `user_join_status`. |
| `GET` | `/api/sharaf/issues/{id}` | `SharafIssuesController::detail` | Optional JWT | **VERIFIED** — returns `workgroups`, role-filtered `invitations`, `user_join_status`. |
| `POST` | `/api/sharaf/issues/{id}/apply` | `SharafIssuesController::apply` -> `SharafIssueService::applyForIssue` | `sharafAuthMiddleware` | **VERIFIED WITH LIMITATIONS** — upserts `(user_id, issue_id)` to `'pending'`, not scoped to `workgroup_id`; allows overwriting `'declined'` back to `'pending'` without cooldown. |
| `GET` | `/api/sharaf/invitations/my` | `SharafInvitationsController::myInvitations` | `sharafAuthMiddleware` | **VERIFIED WITH LIMITATIONS** — filters by `target_role_id` & `status="open"`, ignores `expires_at`. |
| `POST` | `/api/sharaf/invitations/{id}/respond` | `SharafInvitationsController::respond` -> `SharafInvitationService::respond` | `sharafAuthMiddleware` | **FAILED (Security)** — accepts `accept`/`decline`/`reopen` without checking `status='open'`, `expires_at`, or user's `role_id` match; immediately sets `join_status='accepted'` and awards `+10` points. |
| `GET` | `/api/sharaf/collaborations/my` | `SharafInvitationsController::myCollaborations` | `sharafAuthMiddleware` | **VERIFIED** — returns collaborations joined with active `sharaf_workgroups` per `issue_id`. |
| `GET` | `/api/sharaf/workspace/{issue_id}/overview` | `SharafWorkspaceController::overview` | `sharafAuthMiddleware` + `authorizeWorkspaceAccess` | **VERIFIED** — scoped to `issue_id`, requires `accepted` collab or privileged role. |
| `GET/POST` | `/api/sharaf/workspace/{issue_id}/messages` | `SharafWorkspaceController::getMessages/postMessage` | `sharafAuthMiddleware` + `authorizeWorkspaceAccess` | **VERIFIED** — secured in P0. |
| `GET` | `/api/sharaf/admin/users` | `SharafProfileController::listUsers` | `sharafAuthMiddleware` (`workgroup_lead`, `coordinator`, `admin`) | **FAILED (Scope)** — any `workgroup_lead` can search all platform users, not scoped to their workgroup. |
| `POST` | `/api/sharaf/admin/users/role` | `SharafProfileController::promoteRole` | `sharafAuthMiddleware` (`workgroup_lead`, `coordinator`, `admin`) | **FAILED (IDOR / Escalation)** — any `workgroup_lead` can promote/demote any user globally (including other `workgroup_lead`s). |
| `POST` | `/api/admin/sharaf/issues/{id}/workgroups` | `AdminSharafIssuesService::createWorkgroup` | `adminMiddleware` | **VERIFIED WITH LIMITATIONS** — creates workgroup with text `lead_name` only (no `lead_user_id`, no `updateWorkgroup`). |
| `DELETE` | `/api/admin/sharaf/workgroups/{id}` | `AdminSharafIssuesService::deleteWorkgroup` | `adminMiddleware` | **VERIFIED** — hard-deletes workgroup row. |
| `POST` | `/api/admin/sharaf/collaborations/{id}/decide` | `AdminSharafIssuesService::decideCollaborator` | `adminMiddleware` | **VERIFIED WITH LIMITATIONS** — admin-only; no workgroup-leader endpoint; no audit log row written by service. |
| **MISSING** | Leader application review, direct user invite, member role update, member remove/suspend, member leave, leadership transfer, workgroup update/archive | — | — | **MISSING** |

---

## 5. Permission & Authorization Matrix

| Action | Normal Member | `workgroup_lead` (Current) | `workgroup_lead` (Intended) | `network_secretary` / `admin` |
|---|---|---|---|---|
| View private workspace (`overview`/`messages`) | Accepted collab only (`VERIFIED`) | Allowed globally (`VERIFIED`) | Scoped to own workgroup / issue | Allowed (`VERIFIED`) |
| Apply to issue/workgroup | Allowed (`VERIFIED`) | Allowed (`VERIFIED`) | Allowed | Allowed |
| Approve/reject pending application | Denied (`VERIFIED`) | **MISSING** (Admin-only) | Scoped to own workgroup | Allowed (`decideCollaborator`) |
| Invite specific user to workgroup | Denied (`VERIFIED`) | **MISSING** | Scoped to own workgroup | Admin creates role-broadcast `sharaf_invitations` |
| Promote/change member role | Denied (`VERIFIED`) | **VULNERABLE** (`promoteRole` global!) | Scoped to own workgroup; cannot demote other leaders | Allowed |
| Remove/suspend member | **MISSING** | **MISSING** | Scoped to own workgroup | **MISSING** |
| Leave workgroup | **MISSING** | **MISSING** | Allowed | Allowed |
| Create/update/archive workgroup | Denied (`VERIFIED`) | **MISSING** | Update own workgroup | Create/Delete only (`update`/`archive` **MISSING**) |

---

## 6. Membership Lifecycle Diagram

```
[none] --(POST /issues/{id}/apply)--> [pending] --(Admin decide: accepted)--> [accepted]
   ^                                      |                                       |
   |                                      +--(Admin decide: declined)--> [declined]
   |
   +--(POST /invitations/{id}/respond: reopen) <-- [declined]
   +--(POST /invitations/{id}/respond: accept [UNVALIDATED]) -------------------> [accepted]

Missing Lifecycle States: [suspended], [removed], [left/terminated], [expired_invitation]
```

---

## 7. Flutter Screen Inventory (`parlink/lib/features/sharaf/`)

| Screen | State Management | Data Source | Actions | Permissions | Backend Integration | Missing Behavior |
|---|---|---|---|---|---|---|
| `SharafCollaborationsScreen` (`sharaf_collaborations_screen.dart`) | `StatefulWidget` + `SharafRepository` | `/api/sharaf/collaborations/my`, `/invitations/my`, `/records/my` | View active/pending collabs, accept/decline/reopen invitations, open workspace | Role-based view (`isSchoolRole`) | **VERIFIED** | No leave-workgroup action; no pending application cancel; no leader review tab. |
| `SharafIssueDetailScreen` (`sharaf_issue_detail_screen.dart`) | `StatefulWidget` + `SharafRepository` | `/api/sharaf/issues/{id}`, `/issues/{id}/apply` | View workgroups list, apply to issue, open workspace | Authenticated apply | **VERIFIED** | Workgroup cards are display-only; cannot apply to a specific workgroup. |
| `SharafWorkspaceScreen` (`sharaf_workspace_screen.dart`) | `StatefulWidget` + `SharafAuthCubit` | `/api/sharaf/workspace/{issue_id}/overview`, `/messages`, `/records/by-issue/{id}` | Switch workgroup tabs (UI), view members & outputs, send/poll messages | Checks `widget.isJoined` | **VERIFIED WITH LIMITATIONS** | Workgroup switcher filters UI label only (messages/members are issue-wide); no leader member-management UI, no invite UI, no leave button. |

- **Representatives App (`representatives/`):** No workgroup management screens exist (**NOT APPLICABLE** for leader/member flows; consumes parliamentary packets only).

---

## 8. Admin Panel Inventory (`xampp/htdocs/admin/`)
- **`sharaf-issues.js`** (`AdminSharafIssues`): Lists issues, views issue detail modal, shows pending/accepted collaborators with **Accept (`accepted`) / Decline (`declined`)** buttons calling `/api/admin/sharaf/collaborations/{id}/decide`, lists active workgroups, creates workgroups (`name_fa`, `lead_name` text), and deletes workgroups. **Missing:** Edit/archive workgroup, assign `lead_user_id` from user picker, suspend/remove active members, view membership history.
- **`sharaf-invitations.js`** (`AdminSharafInvitations`): Full CRUD for role-broadcast `sharaf_invitations` (`/api/admin/sharaf/invitations`). **Missing:** User-targeted invitations, workgroup scoping, expiration UI.
- **`sharaf-members.js`** (`AdminSharafMembers`): Lists members, promotes/changes user role, shows member's collaborations tab. **Missing:** Workgroup leadership assignment/transfer, member suspension/removal per workgroup.

---

## 9. Issue & Policy Workflow Integration Map
- `sharaf_issues` -> `sharaf_workgroups` (1:N metadata) & `sharaf_collaborations` (1:N membership) -> `sharaf_records` (submissions) -> `SharafReviewService` (review queue) -> `sharaf_parliament_packets` (compiled policy packets).
- **Gap:** `SharafReviewService` and `SharafRecordsController::byIssue` authorize by global role (`workgroup_lead`, `network_secretary`, etc.) rather than checking workgroup leadership/membership on the specific `issue_id` / `workgroup_id`.

---

## 10. Security Findings
1. **[High] Unscoped Global Role Escalation (`SharafProfileController::promoteRole`, lines 112–157; `listUsers`, lines 92–110):** Any `workgroup_lead` can promote/demote any user globally across all workgroups/issues without ownership verification.
2. **[High] Unvalidated Self-Acceptance of Invitations (`SharafInvitationService::respond`, lines 45–80):** Does not check `status === 'open'`, `expires_at`, or `target_role_id` match against the caller's role; grants immediate `'accepted'` membership and `+10` points.
3. **[Medium] `SharafRecordsController::byIssue` Missing Membership Check (`SharafRecordsController.php:75-86`):** Authenticated users outside an issue's workgroup can query records by `issue_id`.
4. **[Low] `SharafAuthMiddleware::authenticateOptional` (`SharafAuthMiddleware.php:97-112`):** Does not check `is_active === 0` (unlike `authenticate()`), though private endpoints use `authenticate()`.

---

## 11. Data Integrity Findings
1. `sharaf_workgroups.lead_name` is a plain string with no `lead_user_id` FK (`sharaf_users.id`).
2. `sharaf_collaborations` is keyed by `(user_id, issue_id)` with no `workgroup_id` FK and no FK on `invitation_id`.
3. `sharaf_workspace_messages.user_id` has no FK to `sharaf_users(id)`.
4. `sharaf_collaborations.join_status` lacks `suspended`, `removed`, and `left` states, and has no audit history table.
5. `AdminSharafIssuesService::decideCollaborator` and `SharafInvitationService::respond` award `+10` points without `SELECT ... FOR UPDATE` inside a transaction (minor race condition on simultaneous accept requests).

---

## 12. Missing Functionality
- Workgroup leader assignment (`lead_user_id`) & leadership transfer.
- Leader-side pending application queue, approval, and rejection.
- User-targeted workgroup invitations & expiration enforcement.
- Workgroup member role management (scoped), suspension, removal, and member self-leave.
- Workgroup edit & archive lifecycle.
- Workgroup membership/activity audit log.

---

## 13. Existing Tests & Coverage Gaps
- **Existing Backend Tests:** `test_sharaf_collaborations_end_to_end.php`, `test_sharaf_workspace_end_to_end.php`, `test_sharaf_issues_end_to_end.php`, `test_admin_sharaf.php`, `SharafP0SecurityTest.php`.
- **Coverage Gaps:** Zero tests for `SharafProfileController::promoteRole` authorization boundaries, `SharafInvitationService::respond` closed/expired/wrong-role rejection, leader-scoped member management, workgroup-scoped membership, or Flutter widget/BLoC workgroup tests (`NOT TESTED`).

---

## 14. Prioritized P1 Implementation Roadmap

- **P1.1 — Database Schema & Authorization Foundation**
  - *Scope:* Add `lead_user_id` + `updated_at` to `sharaf_workgroups`; create `sharaf_workgroup_members` (`workgroup_id`, `user_id`, `member_role`, `status`: `active|suspended|removed|left`, `joined_at`, `updated_at`) and `sharaf_workgroup_activity_log`; add FKs & backfill existing `accepted` collaborations safely; fix `SharafProfileController::promoteRole` IDOR and `SharafInvitationService::respond` validation (`open`, `expires_at`, `role_id`, transaction).
  - *Acceptance Criteria:* Cross-workgroup escalation and expired/closed invitation acceptance return `403`/`422`; idempotent migration preserves all 32 users, 7 workgroups, and 10 collaborations.
- **P1.2 — Membership Application Management**
  - *Scope:* Scope applications to `workgroup_id` (with `issue_id` compatibility), add leader/admin endpoints to list pending applications, approve, and reject with reason, plus atomic `sharaf_workgroup_members` creation & audit log.
  - *Acceptance Criteria:* Only the workgroup's `lead_user_id` or `admin`/`network_secretary` can approve/reject; duplicate pending applications are blocked.
- **P1.3 — Targeted Invitation System**
  - *Scope:* Support user-targeted invitations (`target_user_id`, `workgroup_id`, `invited_by_user_id`, `expires_at`) alongside role-broadcast open calls; enforce recipient & expiry checks.
  - *Acceptance Criteria:* User A cannot accept an invitation targeted to User B (`403`); expired invitations return `410`/`422`.
- **P1.4 — Member & Leadership Management**
  - *Scope:* Endpoints for workgroup update/archive, member list, scoped member role change, member suspend/remove, self-leave, and leadership transfer; enforce `suspended`/`removed` denial in `SharafWorkspaceController`.
  - *Acceptance Criteria:* Suspended/removed members receive `403` on workspace endpoints; all actions recorded in `sharaf_workgroup_activity_log`.
- **P1.5 — Flutter Integration (`parlink`)**
  - *Scope:* Update `SharafWorkspaceScreen`, `SharafCollaborationsScreen`, and `SharafIssueDetailScreen` with workgroup-scoped membership, pending applications management (for leaders), member controls, leave button, and clear error/empty states.
  - *Acceptance Criteria:* UI actions map 1:1 to verified backend endpoints; `flutter analyze` passes with 0 errors.
- **P1.6 — Admin Panel Integration (`admin`)**
  - *Scope:* Enhance `sharaf-issues.js` and `sharaf-members.js` with `lead_user_id` assignment, workgroup edit/archive, active member suspension/removal, and membership activity history viewer.
  - *Acceptance Criteria:* All admin overrides audited and functional against real backend APIs.
- **P1.7 — Integration Testing & Production Readiness**
  - *Scope:* End-to-end authorization, concurrency, and lifecycle tests covering all 7 scenarios in Section 5; production migration & verification.
  - *Acceptance Criteria:* All negative authorization tests (`401`/`403`/`404`/`409`/`422`) pass before production rollout.
