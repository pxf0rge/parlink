# Parlink — Real E2E Acceptance Test Plan

**Planning date:** 2026-12-19
**Mode:** Specification. No E2E test was executed in this planning pass.
**Principle:** Mocked fetch, fake repositories, and direct service calls are **not** E2E evidence. Real E2E means a user action in the real UI produces a real HTTP request to the real PHP router and middleware, changes the real MySQL 8 database, and the UI reflects the result. Every scenario captures request/response/DB/UI evidence.

---

## 1. Environments and Separation

### 1.1 Isolated environment (all state-changing E2E)

- **Preferred:** staging copy of the deployed backend + Admin + Flutter web/emulator client, with its own database cloned from production backup after P1 migrations, using non-production config (staging host or protected path on the server).
- **Acceptable minimal:** production server host but a separate staging virtual host/path and separate database; never the `parlink` database or production site config.
- For Flutter mobile flows: emulator or test device pointed at the staging API base URL (build with staging flavor/config if available; otherwise intercept with a local proxy or use the Flutter web build in a browser).
- Accounts are created inside the isolated DB. Use recognizable names (e.g. `e2e_lead_<stamp>`) and record ids.

### 1.2 Safe production smoke (read-only / non-mutating)

Only these may run against production:

- `GET /parlink_backend/api/sharaf/workgroups` → 200 JSON array.
- `GET /parlink_backend/api/sharaf/workgroups/{existing_id}` → 200.
- `GET /parlink_backend/api/sharaf/workgroups/applications/my` with no token → 401.
- `GET /parlink_backend/api/sharaf/workgroups/invitations/my` with no token → 401.
- `GET /parlink_backend/api/sharaf/admin/users` with a `workgroup_lead` account token (if an existing non-privileged account is available) → 403. This GET is non-mutating; do not create accounts on production for this.
- `GET /parlink_backend/api/sharaf/issues` → 200.
- `GET /admin/` → 200; `GET /admin/js/modules/sharaf-workgroups.js` → 200.
- Read-only DB queries (`SELECT`/`information_schema`) for table count 138, keys, row counts.
- No POST/PUT/PATCH/DELETE, no account changes, no application/invitation creation, no role changes, no archive.

---

## 2. Test Accounts and Roles (in isolated DB)

| Alias | Purpose | Setup |
|---|---|---|
| `ANON` | Anonymous visitor | No token |
| `APPLICANT1` | Regular Sharaf user who applies | `sharaf_users` row with common global role (e.g. `student` or `specialist`); valid login token |
| `APPLICANT2` | Second applicant / target member | Same; separate user |
| `OUTSIDER` | Non-member Sharaf user | Separate user, no membership |
| `LEAD` | Workgroup lead | Active membership with role `lead` and `sharaf_workgroups.lead_user_id = LEAD.id` (bootstrap via global admin as documented in migration plan) |
| `MEMBER` | Active member | Approved applicant or accepted invitation, membership role `member` |
| `REVIEWER` | Active member with reviewer role | Membership role `reviewer` |
| `OBSERVER` | Active member with observer role | Membership role `observer` |
| `SUSPENDED` | Suspended member | Membership status `suspended` via suspend action |
| `ADMIN_SHARAF` | Sharaf user with global role `admin` (or `coordinator` / `network_secretary`) | Global role in `sharaf_users.role_id`; acts as global admin |
| `ADMIN_PANEL` | Main Parlink admin without `sharaf_users` row | `users.role='admin'`, `is_active=1`, main access token (`type=access`) → virtual admin actor (`id=0`, `is_admin_panel_actor=true`) |
| `WG_LEAD_GLOBAL` | Sharaf user whose global role is `workgroup_lead` but is not lead of target workgroup | For SEC-01 negative checks; global role `workgroup_lead` |

Token acquisition: use the real login endpoint/UI used by the apps. Do not hand-forge tokens except if login cannot be automated in staging; if forged, use the same JWT format/secret as staging and document it.

Each scenario lists cleanup. Unless noted, cleanup = delete fixtures in FK-safe order in the isolated DB only: activity log → invitations → applications → memberships → role/lead updates → workgroups (test-created only) → test users. Never clean up by dropping the shared staging DB mid-suite; use a dedicated disposable DB per full E2E run and drop it at the end.

Evidence for every scenario: UI screenshot(s) or recording, HTTP request method/path, auth role, response status + key body fields, before/after DB query rows, timestamp, build/commit identifier. No tokens/secrets in evidence.

---

## 3. Scenarios

### S01 — User login and identity
- **Starting state:** `APPLICANT1` exists and can authenticate via the real login flow; no active session.
- **Test account/role:** `APPLICANT1` (regular Sharaf user).
- **UI action:** Open the app/Admin login screen, enter credentials, submit; navigate to a Sharaf workgroup screen.
- **Expected HTTP:** `POST` to the real login endpoint (existing Sharaf auth endpoint; record exact path from client code) → 200 with token; subsequent `GET /api/sharaf/workgroups` (or my applications) carries `Authorization: Bearer`.
- **Backend behavior:** Credentials validated; token issued; middleware resolves `sharaf_users` row.
- **Expected DB:** No unintended writes beyond normal login side effects (e.g. OTP/session if any); user row unchanged.
- **Expected UI:** Authenticated state; user name/profile visible; workgroup entry accessible.
- **Cleanup:** Logout / discard token; no DB change.
- **Evidence:** Login request/response status, screenshot of logged-in state.

### S02 — Workgroup discovery
- **Starting state:** At least one active workgroup and one archived workgroup exist in isolated DB.
- **Test account/role:** `ANON`, then `APPLICANT1`.
- **UI action:** Open workgroups list without login, then as user; open an active workgroup detail; verify archived workgroup handling.
- **Expected HTTP:** `GET /api/sharaf/workgroups` → 200 list of active workgroups (no archived); `GET /api/sharaf/workgroups/{id}` → 200 for active/archived detail as per service; `GET /api/sharaf/workgroups/{missing}` → 404.
- **Backend behavior:** Public routes without auth middleware; active filter; `my_membership_status`/`my_application_status` included for logged-in user.
- **Expected DB:** No writes.
- **Expected UI:** List renders active workgroups with names/issue info; detail shows members count and actions appropriate to role; archived not in public list.
- **Cleanup:** None needed.
- **Evidence:** HTTP status/body summary per call; screenshots of list and detail.

### S03 — Application submission
- **Starting state:** Active workgroup exists; `APPLICANT1` is not a member and has no pending application.
- **Test account/role:** `APPLICANT1`; also `ANON` negative.
- **UI action:** Open workgroup detail, submit application with a message (≤1000 chars); repeat submission; then attempt empty/too-long message.
- **Expected HTTP:** `POST /api/sharaf/workgroups/{id}/apply` → 201 with application data; repeat → 409; overlong → 422; `ANON` → 401.
- **Backend behavior:** Creates pending application; enforces real Sharaf user (`id>0`), non-suspended, workgroup active, issue active; duplicate pending prevented by service and unique key.
- **Expected DB:** One row in `sharaf_workgroup_applications` with `status='pending'`, correct user/workgroup; activity row if service logs application submission (check actual behavior and record exact event); no duplicate pending row.
- **Expected UI:** Success message; application state shows pending in "my applications"; repeated submit shows error message; detail button state changes to pending.
- **Cleanup:** Cancel application via UI/API or delete fixture row; record activity.
- **Evidence:** 201/409/422 responses; DB row before/after; screenshots.

### S04 — Lead approval (and rejection path)
- **Starting state:** `APPLICANT1` has pending application in `LEAD`'s workgroup.
- **Test account/role:** `LEAD` (manager); `OUTSIDER` negative; `ADMIN_SHARAF` alternative.
- **UI action:** Lead opens Admin/Flutter applications tab, approves the application; also test reject with reason on a second application.
- **Expected HTTP:** `GET /api/sharaf/workgroups/{id}/applications?status=pending` → 200 for lead; 403 for `OUTSIDER`/non-manager; `POST /api/sharaf/workgroups/applications/{appId}/approve` → 200; approve again → 409; reject flow on separate pending → 200 with `rejection_reason` stored.
- **Backend behavior:** Transaction with row locks; inserts active membership with role `member` (or target default); updates application `approved`; writes activity log; enforces single active membership.
- **Expected DB:** Application `status='approved'`, `reviewed_by=LEAD.id`, `reviewed_at` set; one `sharaf_workgroup_members` row active; activity rows for approval (and rejection); rejected application stores reason; rejected user is not a member.
- **Expected UI:** Application disappears from pending; member appears in members list; reject shows reason; user sees updated status.
- **Cleanup:** Remove approved membership and delete application/activity fixtures; or use dedicated disposable DB.
- **Evidence:** approve/reject HTTP; DB rows; screenshots.

### S05 — Invitation creation
- **Starting state:** `LEAD` manages active workgroup; `APPLICANT2` is not active member and has no pending invitation.
- **Test account/role:** `LEAD`; `MEMBER` negative; `ADMIN_PANEL` (virtual admin) documented limitation check.
- **UI action:** Lead opens invitations tab, creates invitation for `APPLICANT2` with role `member`, message, `expires_in_days`; duplicate invite; invalid role; invalid expiry window.
- **Expected HTTP:** `POST /api/sharaf/workgroups/{id}/invitations` → 201 with invitation (pending, `expires_at` in future); duplicate → 409; invalid role/expiry → 422; `MEMBER`/non-manager → 403; `ADMIN_PANEL` → 422 (known limitation; record) unless REM-018 changes it.
- **Backend behavior:** Transaction, locks workgroup, validates workgroup/issue active, target user exists, target not active/suspended member, no duplicate pending; inserts invitation; logs `invitation_created`.
- **Expected DB:** One pending row in `sharaf_workgroup_invitations` with correct `inviter_user_id=LEAD.id`, `target_user_id=APPLICANT2.id`, `target_role`, `expires_at`; activity row `invitation_created`.
- **Expected UI:** Invitation appears in pending list; duplicate shows conflict error; invalid input shows validation message.
- **Cleanup:** Revoke invitation via API/UI → status `revoked`, activity row; or delete fixture.
- **Evidence:** request/response, DB rows, screenshots.

### S06 — Invitation acceptance (including negative states)
- **Starting state:** Pending unexpired invitation for `APPLICANT2` created by `LEAD`; second invitation for `OUTSIDER`; second invitation for `APPLICANT2` in another workgroup; a pending invitation already expired.
- **Test account/role:** `APPLICANT2` (recipient); `OUTSIDER` negative on `APPLICANT2`'s invitation; `MEMBER`; `SUSPENDED`.
- **UI action:** As `APPLICANT2`, open my invitations in app UI, accept; repeat accept; attempt accept of another user's invitation id; accept expired invitation; decline then re-invite then decline flow for `OUTSIDER`.
- **Expected HTTP:** `GET /api/sharaf/workgroups/invitations/my` → 200 (own only); `POST .../invitations/{id}/accept` → 200 with invitation+membership+role; repeat → 409; non-target user → 403; expired → 410 and invitation status becomes `expired`; archived workgroup/inactive issue → 422; suspended target → 403; already active member → 409.
- **Backend behavior:** Transaction with `FOR UPDATE`; validations per security spec §3.2; inserts active membership with `target_role`; updates invitation `accepted`/`responded_at`; logs `invitation_accepted` (or `invitation_expired`); duplicate-key safety; no reward duplication.
- **Expected DB:** Membership row active with role from invitation; invitation `status='accepted'`; activity log one acceptance row; expired invitation updated with no membership; no partial rows on failures.
- **Expected UI:** Invitation moves to accepted/history; workgroup detail shows member; errors display appropriate messages; counts/status refresh.
- **Cleanup:** Invitations and membership fixtures removed; activity log rows removed; disposable DB preferred.
- **Evidence:** all negative and positive status codes; DB before/after; screenshots.

### S07 — Member role changes
- **Starting state:** `MEMBER` active member with membership role `member` in `LEAD`'s workgroup; `ADMIN_SHARAF` available.
- **Test account/role:** `LEAD`, `ADMIN_SHARAF`; `MEMBER` self-negative; `OUTSIDER` negative.
- **UI action:** Lead opens member management, changes `MEMBER` role to `reviewer`, then to `observer`, attempts `lead` (not allowed via role change), attempts changing own role/owner protection, non-manager attempts change.
- **Expected HTTP:** `PUT /api/sharaf/workgroups/{id}/members/{uid}/role` with `{role:"reviewer"}` → 200; `{role:"observer"}` → 200; invalid role (e.g. `lead`/`admin`) → 422; non-manager → 403; owner attempt → 409/403 per service.
- **Backend behavior:** Only `sharaf_workgroup_members.role` changes; never `sharaf_users.role_id`; activity row logged (`member_role_changed` or actual type).
- **Expected DB:** Membership role updated; `sharaf_users.role_id` byte-for-byte unchanged; activity row; `sharaf_workgroups.lead_user_id` unchanged.
- **Expected UI:** Member list shows new role; non-manager sees forbidden; validation errors visible.
- **Cleanup:** Restore membership role to `member` or delete fixtures.
- **Evidence:** DB comparison of global role before/after; screenshots; HTTP.

### S08 — Leadership transfer
- **Starting state:** Active workgroup with `LEAD` as `lead_user_id` and active lead membership, plus `MEMBER` active.
- **Test account/role:** `LEAD`, `ADMIN_SHARAF`; `MEMBER` non-manager negative; `OUTSIDER` target negative.
- **UI action:** Lead opens transfer leadership action, selects `MEMBER` as target; attempt invalid target (`OUTSIDER` non-member) and invalid user id.
- **Expected HTTP:** `POST /api/sharaf/workgroups/{id}/transfer-leadership` with `{target_user_id: MEMBER.id}` → 200; non-active target → 422; outsider caller → 403; `LEAD` then cannot manage as lead (403 on manager-only actions unless global admin).
- **Backend behavior:** Transaction and lock; requires caller is current lead or global admin; target is active member; updates `sharaf_workgroups.lead_user_id`, demotes old lead membership role (to `member` or per code), promotes target membership role to `lead`; enforces single active lead constraint; logs `leadership_transferred`.
- **Expected DB:** `lead_user_id = MEMBER.id`; exactly one active lead membership (target); old lead no longer lead; global roles unchanged; activity row.
- **Expected UI:** Detail shows new lead; old lead loses management controls; target gains them; history/activity shows event.
- **Cleanup:** Optionally transfer back to original for reuse, or delete fixtures.
- **Evidence:** before/after DB (lead_user_id, membership rows), HTTP, screenshots.

### S09 — Member suspension and restoration
- **Starting state:** `MEMBER` active in `LEAD`'s workgroup; `LEAD` is `lead_user_id`.
- **Test account/role:** `LEAD`, `ADMIN_SHARAF`; `MEMBER`; attempt suspend the lead/owner (owner protection).
- **UI action:** Lead suspends `MEMBER` with reason; verify `MEMBER` loses member-only access; lead restores `MEMBER`; attempt suspend of lead by self/other.
- **Expected HTTP:** `POST .../members/{uid}/suspend` → 200; `MEMBER` protected actions while suspended → 403/appropriate; `POST .../members/{uid}/restore` → 200; `MEMBER` regains access; owner protection → 409; non-manager → 403.
- **Backend behavior:** Status transitions active→suspended→active; reason stored in metadata/activity; activity rows.
- **Expected DB:** Membership `status='suspended'` then `'active'`; unique active invariant preserved on restore (no duplicate active row); activity rows; global role unchanged.
- **Expected UI:** Status shown in member list; suspended user sees access denied on member-only views; restore re-enables.
- **Cleanup:** Ensure member active or delete fixtures.
- **Evidence:** DB status transitions, HTTP, screenshots.

### S10 — Workgroup archival and reactivation
- **Starting state:** Active workgroup managed by `LEAD`; its `sharaf_issues.is_active = 1`.
- **Test account/role:** `LEAD` and `ADMIN_SHARAF`; `MEMBER`/`OUTSIDER` negative.
- **UI action:** Lead archives workgroup; verify public list excludes it and applications/invitations are blocked; reactivate; then test reactivation when issue inactive (set issue inactive in fixture) → 422; non-manager archive → 403.
- **Expected HTTP:** `POST .../archive` → 200; repeat → 409; `POST .../reactivate` → 200 with issue active, 422 with issue inactive; public list behavior; apply/invite to archived workgroup → 422; non-manager → 403.
- **Backend behavior:** Status active↔archived; reactivation checks issue active; activity rows (`workgroup_archived`, `workgroup_reactivated`).
- **Expected DB:** `sharaf_workgroups.status` transitions; activity log rows; no membership/invitation corruption.
- **Expected UI:** Archived state visible in detail; public list excludes it; actions disabled; reactivation restores; error shown when issue inactive.
- **Cleanup:** Restore active status and issue active flag.
- **Evidence:** DB transitions, HTTP, screenshots.

### S11 — Activity history
- **Starting state:** A workgroup that has produced events from S03–S10 (application, approval, invitation create/accept, role change, transfer, suspend/restore, archive/reactivate). Use a dedicated workgroup or rerun a compact sequence in an isolated DB for this scenario.
- **Test account/role:** `LEAD`/active `MEMBER` (can view); `OUTSIDER` negative; `ANON` → 401; `ADMIN_PANEL` virtual admin read.
- **UI action:** Open activity tab in Admin and/or Flutter; filter by event type; page through; verify actor labels (including virtual admin `'مدیر سیستم'` with `admin_user_id` in metadata).
- **Expected HTTP:** `GET /api/sharaf/workgroups/{id}/activity?page=1&limit=20&event_type=...` → 200 with `data` and `meta` total/page/limit; invalid `event_type` → 422; non-member outsider → 403; anonymous → 401.
- **Backend behavior:** `listActivity` authz: active member, lead, or global admin; `event_type` regex validation; page/limit clamped; virtual admin actor metadata rendering.
- **Expected DB:** No writes; returned rows match `sharaf_workgroup_activity_log` rows for the workgroup ordered by time; actor null + metadata for admin actions.
- **Expected UI:** Chronological list with labels, pagination works, filter works, empty state correct.
- **Cleanup:** None.
- **Evidence:** request/response, matching DB rows, screenshots.

### S12 — Admin workgroup management (Admin SPA)
- **Starting state:** Admin SPA accessible; `ADMIN_PANEL` main admin token active; a workgroup exists in isolated DB; `WG_LEAD_GLOBAL` and `MEMBER` tokens available for negative checks.
- **Test account/role:** `ADMIN_PANEL` (virtual admin), `ADMIN_SHARAF`, `WG_LEAD_GLOBAL`, `MEMBER`.
- **UI action:** Log into Admin SPA, open workgroups module, list workgroups, open detail, view members/applications/invitations/activity, perform one management action (e.g. update workgroup name/description, approve/reject application, revoke invitation), handle a 401/403 state (expired/invalid token).
- **Expected HTTP:** List/detail/related GETs → 200 with admin token; 401 when token missing/invalid; 403 for non-admin roles (e.g. `MEMBER`) on admin-only routes; `/admin/js/modules/sharaf-workgroups.js` 200; no request to `/stats` unless REM-005 option B implemented.
- **Backend behavior:** Admin auth middleware/Sharaf middleware resolves virtual admin actor for main admin (`id=0`, `is_admin_panel_actor=true`, `role_id='admin'`); workgroup actions by virtual admin allowed per service rules except `createInvitation` → 422 limitation; activity attribution uses `admin_user_id`.
- **Expected DB:** Actions write corresponding rows/activity with `actor_user_id NULL` and `metadata.admin_user_id` for virtual admin; no global role modifications.
- **Expected UI:** Module renders; actions succeed with confirmation/refresh; auth boundary shows appropriate message; no broken `/stats` panel (option A) or working stats panel (option B).
- **Cleanup:** Revert test edits or disposable DB.
- **Evidence:** Browser network log (method/status), screenshots, DB rows/activity.

### S13 — Cross-cutting security negatives in UI/HTTP
- **Starting state:** Accounts and one active workgroup with `LEAD`, `MEMBER`, `WG_LEAD_GLOBAL`, `OUTSIDER`.
- **UI action / HTTP:** Attempt with `WG_LEAD_GLOBAL` token: `GET /api/sharaf/admin/users`, `POST /api/sharaf/admin/users/role` (target `MEMBER`, role `student`/`workgroup_lead`). Attempt legacy `respond` with expired/closed invitation. Attempt workgroup endpoints as `ANON`, `OUTSIDER`, `SUSPENDED`.
- **Expected HTTP:** 403 for both global-admin endpoints; DB roles unchanged; 410/409 for invitation negatives; no points change; appropriate 401/403/404 elsewhere; no SQL/exception text in any error body.
- **Expected DB:** Confirm target global role and impact points unchanged; invitation statuses/rows unchanged on failures (except expiry transition where intended); activity log has no entries for rejected requests.
- **Expected UI:** Forbidden/error messages shown without leaking internals (if UI entry exists).
- **Cleanup:** None needed for failed actions; verify DB unchanged.
- **Evidence:** status codes, response bodies (redacted), DB before/after.

---

## 4. Evidence Checklist per Scenario

Record all of the following in one evidence file per run:

1. Scenario id, timestamp, commit hash, build identifiers, environment base URL, DB name (isolated), operator.
2. Starting state snapshot queries (accounts, workgroup, memberships, invitations, applications).
3. UI action steps and screenshots (before/after for key screens; admin network log).
4. HTTP requests: method, path, auth role (no token), request body summary, response status, response body excerpt.
5. DB queries after: rows changed/created with ids and statuses.
6. Pass/fail per expected item from this plan, with actual observed value.
7. Cleanup performed and confirmation (queries returning to expected state or DB dropped).

Pass criteria: every expected HTTP, DB, and UI item matches in all 13 scenarios, and production smoke (section 1.2) passes.

Fail criteria: any mismatch; any internal error 500 unexpected; any missing route; any authorization leak; any state change in production during smoke.

---

## 5. Automation Guidance

- Use a script (e.g. Node/Python/PHP/Bash) for HTTP + DB setup/assertions where possible; use browser automation or documented manual steps with screenshots for UI.
- Keep HTTP/DB checks reproducible; do not mark a scenario pass based only on script mocks.
- Run the full suite on a fresh disposable DB; record the DB name and drop it after evidence is saved (or keep only if retention is approved under REM-021).
- Re-run S01–S13 after any fix to a failing scenario; rerun the affected DB/HTTP tests too.
