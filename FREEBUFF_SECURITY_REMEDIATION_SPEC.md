# Parlink — Security Remediation Specification

**Planning date:** 2026-12-19
**Mode:** Read-only audit specification. No exploitation performed. No secret values reproduced.
**Related tasks:** REM-001, REM-002, REM-012, REM-013, REM-014, REM-015, REM-018, REM-025.

---

## 1. Scope and Status

Two HIGH findings, three MEDIUM, two LOW, one INFORMATIONAL from `FREEBUFF_SECURITY_AUDIT_REPORT.md` were rechecked against production on 2026-12-19. All remain open. Local fixes exist in Git HEAD for both HIGH findings but are **not deployed**.

| ID | Severity | Component | Status | Owner task |
|---|---|---|---|---|
| SEC-01 | HIGH | Production `api/sharaf/SharafProfileController.php` | CONFIRMED (local fix exists, not deployed) | REM-001 |
| SEC-02 | HIGH | Production `services/SharafInvitationService.php` | CONFIRMED (local fix exists, not deployed) | REM-002 |
| SEC-03 | MEDIUM | MySQL runtime privileges | CONFIRMED | REM-012 |
| SEC-04 | MEDIUM | Local secrets / un-ignored `deploy-tooling/` | CONFIRMED | REM-013 |
| SEC-05 | MEDIUM | Production clone DBs | CONFIRMED | REM-021 |
| SEC-06 | LOW | JWT fallback secret | CONFIRMED | REM-014 |
| SEC-07 | LOW | No automated backup | CONFIRMED | REM-015 |
| SEC-08 | INFO | Legacy AI credential revocation record | CONFIRMED (not recorded) | REM-025 |

---

## 2. Finding A — Workgroup Lead Global Role Escalation (SEC-01)

### 2.1 Exact production code path

**Routes (deployed `index.php`, lines 1418–1419):**

- `GET /api/sharaf/admin/users` → `$sharafAuthMiddleware->handle(... $sharafProfile->listUsers($user))`
- `POST /api/sharaf/admin/users/role` → `$sharafAuthMiddleware->handle(... $sharafProfile->promoteRole($user))`

**File:** `/var/www/parlinkapp/parlink_backend/api/sharaf/SharafProfileController.php` (production timestamp 2026-11-24 21:36, 6,001 bytes).

**Methods and lines (production):**

- `listUsers(array $currentUser)` — line 92.
  - Line 95: `if ($roleId !== 'workgroup_lead' && !in_array($roleId, ['workgroup_lead', 'coordinator', 'admin'], true)) {`
  - Effect: the first clause makes the condition false for `workgroup_lead`, so a `workgroup_lead` passes and receives the global user list from `SharafUser::searchUsers($query)`.
- `promoteRole(array $currentUser)` — line 112.
  - Line 115: same faulty condition.
  - Lines 124–127: allowed target roles on production are `academia, innovation, expert, ngo, student, school, media, workgroup_lead`.
  - Effect: a `workgroup_lead` can change any Sharaf user's global `sharaf_users.role_id` to any allowed role, including `workgroup_lead`, without owning or leading that user's workgroup.

**Auth layer:** `SharafAuthMiddleware::authenticate()` resolves the JWT to a `sharaf_users` row; `$currentUser['role_id']` is the global role from `sharaf_users.role_id`. There is no workgroup-scoped check in this controller.

**Local fixed version (HEAD `53fe88e`):**

- `isGlobalRoleAdmin(array $currentUser)` at line 92 returns true only for `['admin', 'network_secretary', 'coordinator']`.
- `listUsers()` line 98 and `promoteRole()` line 117 both use `if (!$this->isGlobalRoleAdmin($currentUser))` → `403 FORBIDDEN`.
- Local `promoteRole()` allowed target roles are expanded to pair aliases: `academia, university_prof, innovation, young_innovator, expert, specialist, ngo, civic_lead, student, school, media, press_rep, workgroup_lead`. It still does **not** include `admin`, `coordinator`, or `network_secretary` as assignable targets. Verify this list is intentional before deployment.

### 2.2 Required authorization policy

Separate two concepts permanently:

1. **Global role** — `sharaf_users.role_id` (e.g. `admin`, `network_secretary`, `coordinator`, `workgroup_lead`, specialist roles). Controls global capabilities and is never changed by workgroup membership actions.
2. **Workgroup role** — `sharaf_workgroup_members.role` (`lead`, `reviewer`, `member`, `observer`). Controls only actions inside that one workgroup. Leadership is also recorded in `sharaf_workgroups.lead_user_id`.

Global user listing and global role changes are **global-admin-only**. Workgroup lead status — whether from `sharaf_workgroups.lead_user_id` or from `sharaf_workgroup_members.role='lead'` — grants **no** global privilege and **no** access to other users' global roles.

Policy matrix for `GET /api/sharaf/admin/users` and `POST /api/sharaf/admin/users/role`:

| Caller global role | `listUsers` (global) | `promoteRole` (global) |
|---|---|---|
| `admin` | Allow (200) | Allow (200), subject to allowed target roles |
| `network_secretary` | Allow (200) | Allow (200) |
| `coordinator` | Allow (200) | Allow (200) |
| `workgroup_lead` | **Deny (403)** | **Deny (403)** |
| Specialist roles (`academia`, `university_prof`, `innovation`, `young_innovator`, `expert`, `specialist`, `ngo`, `civic_lead`, `student`, `school`, `media`, `press_rep`, other existing roles) | **Deny (403)** | **Deny (403)** |
| Member with no Sharaf account (virtual admin actor, `role_id='admin'`, `id=0`) | Allow for reads if needed by modern admin code | Allow only if main `users.role='admin'` (the middleware creates actor with `role_id='admin'`) |
| Unauthenticated | 401 | 401 |

For workgroup-scoped endpoints, the separate policy applies: lead or global admin may review/manage that workgroup; active member may read allowed views; outsider gets 403/404 per service; global roles are never mutated by workgroup endpoints.

### 2.3 Required backend changes

1. Deploy the local HEAD `api/sharaf/SharafProfileController.php` (REM-001). No schema change.
2. Confirm the local allowed-role list in `promoteRole()`: decide whether pair aliases are the intended canonical set. Do not allow granting `admin`, `coordinator`, or `network_secretary` through this endpoint unless product explicitly requires it (current list does not).
3. Verify all other routes referencing `listUsers`/`promoteRole` (local lines 1454–1455; deployed 1418–1419) remain guarded by `SharafAuthMiddleware`, and that no other controller duplicates the faulty `workgroup_lead` check. Run a repository-wide search for `workgroup_lead` in authorization conditionals and review each match before deploy.
4. Ensure error responses do not leak exception text: local controller returns generic messages on failure; keep that.

### 2.4 Required negative security tests

All tests must call over real HTTP in staging (or direct controller with actor in unit tests) and check DB state:

| Test | Actor | Request | Expected HTTP | Expected DB |
|---|---|---|---|---|
| N1 | `workgroup_lead` | `GET /api/sharaf/admin/users` | 403 `FORBIDDEN` | No data returned |
| N2 | `workgroup_lead` | `GET /api/sharaf/admin/users?q=<name>` | 403 | No user rows in body |
| N3 | `workgroup_lead` | `POST /api/sharaf/admin/users/role` `{user_id: <other>, role_id: "student"}` | 403 | Target `role_id` unchanged |
| N4 | `workgroup_lead` | Same with `role_id: "workgroup_lead"` | 403 | Target `role_id` unchanged |
| N5 | Specialist role (`student`, `specialist`, `media`, etc.) | Both endpoints | 403 | Unchanged |
| N6 | `workgroup_lead` (member of wg A) | Target is user in wg B; request | 403 | Unchanged |
| N7 | No token | Both endpoints | 401 | — |
| N8 | `admin` / `coordinator` / `network_secretary` | `GET` list | 200 | — |
| N9 | `admin` | `POST` with allowed role for existing user | 200 | `role_id` updated |
| N10 | `admin` | `POST` with `role_id: "admin"` or unknown role | 422 `INVALID_ROLE` | Unchanged |
| N11 | `admin` | `POST` nonexistent user | 404 | — |
| N12 | `workgroup_lead` vs member | Workgroup-scoped role change `PUT /api/sharaf/workgroups/{id}/members/{uid}/role` for own workgroup | 200 | Only `sharaf_workgroup_members.role` changes; `sharaf_users.role_id` unchanged |

### 2.5 Regression tests

- Existing `tests/SharafP11FoundationTest.php` includes the subprocess `promoteRole` role-escalation test; ensure it passes (11/11) after REM-004 in disposable DB.
- Manually verify admin/coordinator/network_secretary can still list users and promote roles in staging.
- Verify workgroup lead can still manage own workgroup via P1 endpoints after deployment.

### 2.6 Production live-safety note

The 403 negative checks for `listUsers` are non-mutating and can be run on production with a dedicated test `workgroup_lead` account or existing account. Do **not** run a positive mutation on production for verification; positive mutation tests belong to staging. For the unauthenticated 401 check, a plain GET is safe.

---

## 3. Finding B — Legacy Invitation Acceptance Validation (SEC-02)

### 3.1 Exact production code path

**File:** `/var/www/parlinkapp/parlink_backend/services/SharafInvitationService.php` (production timestamp 2026-11-25 17:10, 2,870 bytes).

- `respond(int $userId, int $invitationId, string $action)` — line 45.
- No `beginTransaction`, no `FOR UPDATE`, no `expires_at` reference (grep count 0 in deployed service).
- Reads invitation by id (no ownership check against user; invitations are targeted by role in legacy system via `getForUserRole`), maps action `accept|decline|reopen`, calls `SharafCollaboration::setStatus`, then `addImpactPoints($userId, 10)` if previously not accepted.
- Exceptions carry Persian message text; controller maps code to HTTP status and returns the message.

**Controller:** production `api/sharaf/SharafInvitationsController.php` (2026-11-25) — `respond()` passes action through; local HEAD version maps exception code in `[403,404,409,410,422]` to that status, else `400`. Local controller still passes `$e->getMessage()` to the client (message is user-facing Persian text in the service; internal exception text for uncaught DB errors is converted to 400 with raw message). Required improvement: map unknown exceptions to a generic message and status 500, never expose SQL/exception text.

**Model:** production `models/SharafInvitation.php` (2026-11-25) vs local HEAD — deploy local version with the service.

**Routes:** deployed `index.php:1379-1380` (`GET /api/sharaf/invitations/my`, `POST /api/sharaf/invitations/{id}/respond`); local `index.php:1381-1382`.

**Note:** This is the **legacy** issue-level invitation flow (`sharaf_invitations`, `sharaf_collaborations`), distinct from the new P1 workgroup invitation flow (`sharaf_workgroup_invitations`, `SharafWorkgroupInvitationService`). Both must be correct.

### 3.2 Required validation rules (legacy acceptance)

The local HEAD implementation in `services/SharafInvitationService.php::respond()` (line 45) implements most of these. The spec defines the required end state:

| # | Check | Required behavior | Local HEAD status | Expected failure response |
|---|---|---|---|---|
| V1 | Action valid (`accept`, `decline`, `reopen`) | Only these allowed | Yes, explicit 422 check before transaction | 422 |
| V2 | User exists and is active | Lock user row; reject missing user | `SELECT ... FROM sharaf_users WHERE id=:id FOR UPDATE`; missing → 404 | 404 |
| V3 | Invitation exists | Lock/read invitation; missing → 404 | `SELECT * FROM sharaf_invitations` (no lock on invitation row — see V10) | 404 |
| V4 | Ownership / recipient | Acceptance must be by an entitled user. Legacy invitations are role-targeted (`target_role_id`) rather than per-user. Required: user's global `role_id` must be compatible with `target_role_id` via `isRoleCompatible()`; missing/empty roles reject. For new workgroup invitations, `target_user_id` must equal actor (`403`). | Legacy role compatibility yes (`isRoleCompatible` line 162); actor is authenticated `currentUser['id']`. | 403 |
| V5 | Status | For `accept`/`reopen`, invitation status must be `open`; closed/revoked/accepted → reject. `reopen` only when previous collaboration status is `declined`. | Yes, checked. Repeated accept: if collaboration already `accepted` → 409; if `declined` → 409 with reopen instruction. | 409 |
| V6 | Expiration | If `expires_at` is non-empty and `<= now`, reject with 410. Empty `expires_at` allowed for legacy rows without the column value. | Yes. (Column must exist in schema; verify in disposable DB. If `sharaf_invitations` lacks `expires_at`, confirm model/schema before deploying code that references it.) | 410 |
| V7 | Target role compatibility | Alias pairs: academia/university_prof, expert/specialist, innovation/young_innovator, ngo/civic_lead, media/press_rep, mp_office/mp_rep; exact match otherwise. | Yes (`isRoleCompatible`). | 403 |
| V8 | Related issue state | Issue must exist and `is_active = 1`. | Yes. | 422 |
| V9 | Related workgroup state | If any workgroups exist for the issue, at least one must have `status='active'`; if none exist at all (legacy issue without workgroups), allow. | Yes (current rule). Confirm this matches product intent. | 422 |
| V10 | Transaction boundaries and row locks | Wrap all reads/writes in one transaction: lock user row, collaboration row (`FOR UPDATE`), and ideally the invitation row (`SELECT * FROM sharaf_invitations WHERE id=:id FOR UPDATE`) to serialize concurrent accept/reopen/decline on the same invitation. Roll back on any error. | Partially: transaction + user FOR UPDATE + collaboration FOR UPDATE; invitation read is `LIMIT 1` **without** `FOR UPDATE`. **Required fix:** add `FOR UPDATE` to the invitation select (or lock by id before status checks). | — |
| V11 | Existing acceptance / duplicate acceptance | Repeat accept returns 409, awards no points. | Yes. | 409 |
| V12 | Concurrent acceptance | Two simultaneous accepts on same invitation/user: one succeeds, the other gets 409 or a serialized result; impact points added exactly once. | Transaction + user lock serializes per user; adding invitation `FOR UPDATE` closes the same-invitation race. | 409 (loser) |
| V13 | Reward / side-effect duplication | `addImpactPoints(+10)` only on first acceptance, inside same transaction, after validations; rollback on failure. Return `points_awarded` 0 or 10. | Yes. | — |
| V14 | Error disclosure | Unknown/internal exceptions must not return exception text. Controller should return generic message for unexpected errors (500) while preserving explicit validation errors. | Controller passes `$e->getMessage()` for all; service throws messages with codes. **Required fix in controller:** if exception code not in known set, return generic message and 500. | 500 generic |

**P1 workgroup invitation acceptance** (`SharafWorkgroupInvitationService::acceptInvitation()` line 231, local HEAD) must also be verified for the same categories before production use. Current local implementation already includes: invitation `FOR UPDATE` (404), target user check (403), status pending (409), expiry check with status set to `expired` + activity log + 410, workgroup active + issue active check (422), target role enum validation (422), existing active membership 409 / suspended 403, transaction with rollback, duplicate-key 23000 → 409, activity log inside transaction. Add tests as listed below; also confirm no reward/points side effect exists for workgroup invitations (currently none — confirm intended).

### 3.3 Expected HTTP responses (legacy `respond`)

| Scenario | HTTP | Error code (body) |
|---|---|---|
| Missing/invalid action | 422 | `VALIDATION_ERROR` (controller) / `INVITATION_RESPONSE_FAILED` |
| Unauthenticated | 401 | middleware `UNAUTHORIZED` |
| Invitation not found | 404 | `INVITATION_RESPONSE_FAILED` |
| User not found | 404 | same |
| Issue inactive | 422 | same |
| No active workgroup for issue | 422 | same |
| Invitation closed (not `open`) | 409 | same |
| Invitation expired | 410 | same |
| Role incompatible | 403 | same |
| Already accepted (accept) | 409 | same |
| Previously declined (accept) | 409 | same |
| Reopen when not declined | 409 | same |
| Unexpected server error | 500 generic | no exception text |

For P1 workgroup invitation endpoints, use the controller's `handleException()` mapping: codes 401→`UNAUTHORIZED`, 403→`FORBIDDEN`, 404→`NOT_FOUND`, 409→`CONFLICT`, 410→`EXPIRED`, 422→`VALIDATION_ERROR`; unknown → 500 generic.

### 3.4 Required tests to prove the fix

**Backend (disposable MySQL 8 database):**

1. `tests/SharafP11FoundationTest.php` — existing security tests including invitation validation and role checks; must pass 11/11 (part of 70/70).
2. New/extended negative tests for legacy `respond()`:
   - accept nonexistent invitation → 404, no collaboration row, points unchanged;
   - accept with invalid action → 422;
   - expired invitation (`expires_at` in past) → 410, no points;
   - closed invitation (`status != open`) → 409;
   - role-incompatible user → 403;
   - inactive issue → 422;
   - all workgroups for issue archived → 422;
   - duplicate accept → 409 and points added exactly once;
   - decline then reopen then accept → allowed sequence with correct statuses;
   - concurrent accept from two PDO connections (two processes) → exactly one success, one 409, points added once;
   - response body on force exception does not include SQL/stack text (controller-level test).
3. New negative tests for P1 workgroup `acceptInvitation`:
   - non-target user accepts → 403; nonexistent → 404; expired → 410 and invitation status becomes `expired`; non-pending (accepted/declined/revoked) → 409; archived workgroup or inactive issue → 422; already active member → 409; suspended member → 403; target role invalid in DB → 422; two concurrent accepts → one membership row active, one 409; activity log contains one `invitation_accepted` (and `invitation_expired` when expired path taken).
4. `tests/SharafP13InvitationTest.php` — existing P1.3 suite, must pass 6/6 (part of 70/70).

**HTTP-level (staging):**

- POST `/api/sharaf/invitations/{id}/respond` with each scenario above; verify status code and that JSON does not include SQL text.
- POST `/api/sharaf/workgroups/invitations/{id}/accept` equivalent scenarios with real JWT.

### 3.5 Deployment constraints

- SEC-02 fix touches `SharafInvitationService.php`, `SharafInvitationsController.php`, `SharafInvitation.php`. Confirm that the `sharaf_invitations` table in production has all columns referenced by the local model/service (particularly `expires_at` and `target_role_id`) before deployment. If the production column set differs, that is a migration gap and a deployment blocker until reconciled. Check with `SHOW COLUMNS FROM sharaf_invitations` in the disposable clone and production read-only.
- Deploy together with SEC-01 (REM-001) or before any P1 route exposure. Both are independent of P1.1–P1.4 schema changes.

---

## 4. Other Security Findings

### SEC-03 — Runtime DB privileges (MEDIUM → REM-012)
- Current production: `GRANT ALL PRIVILEGES ON parlink.* TO parlink_user@localhost`.
- Required: migration account with DDL; runtime account `SELECT, INSERT, UPDATE, DELETE` only on `parlink.*`; verify with `SHOW GRANTS`; run application smoke after change; document rollback (re-grant temporarily if app breaks).
- Acceptance: `SHOW GRANTS` for runtime user has no `CREATE/ALTER/DROP/INDEX/REFERENCES/TRIGGER`; app endpoints work.

### SEC-04 — Local secrets and `deploy-tooling/` (MEDIUM → REM-013)
- Rotate AI key in ignored `config.local.php` if shared. Add `deploy-tooling/` to `.gitignore` or move secret-bearing files out. Confirm `git ls-files` has no `.deploy-secrets`, `GapGPT API Key.txt`, `config.local.php`, `deploy-tooling/env.prod`.
- Acceptance: `git check-ignore -v deploy-tooling/env.prod` succeeds; `git ls-files | grep -i -E 'secret|env\.prod|config\.local|GapGPT'` returns nothing. Record rotation confirmation without values.

### SEC-05 — Production data clones (MEDIUM → REM-021)
- `parlink_restore_p185_20261216_133435Z` and `parlink_rehearsal_p186_20261216_154500Z` remain. Archive/drop after acceptance; document retention and access; restrict MySQL network access as applicable.
- Acceptance: schema list contains only `parlink`, `parlinkapp_wp`, and short-lived documented test DBs; or written retention record with owner/date.

### SEC-06 — JWT secret fallback (LOW → REM-014)
- Lines 49 and 131 of local `middleware/SharafAuthMiddleware.php` fall back to `'parlink-secret'`. Replace with fail-closed behavior (throw/401/500) when config secret missing or empty. Production config has a secret; behavior unchanged there.
- Acceptance: unit test with missing secret fails closed; no `'parlink-secret'` literal remains; existing tests pass.

### SEC-07 — Automated backups (LOW → REM-015)
- Add scheduled verified backup with retention and off-host copy; verify at least one automatic archive; document restore drill. Preserve the policy that every migration requires a fresh verified backup immediately before execution.

### SEC-08 — Legacy AI credential revocation (INFO → REM-025)
- Obtain written issuer confirmation and store with security records; do not include credential value.

---

## 5. Negative Test Execution Policy

- Never run database-mutating security tests against production.
- Run the full negative suites against a disposable MySQL 8 database cloned from production backup.
- Production may receive only read-only GET checks and 401/403 authorization checks that cannot mutate state. If a production check requires a token for `workgroup_lead`, use an existing non-privileged test account or create one only in staging; do not create accounts on production as part of testing.
- Record request method, path, status code, and observed DB state for each negative test; do not record tokens or secrets.
