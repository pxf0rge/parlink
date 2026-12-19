# Parlink — Independent Security Audit Report

**Audit date:** 2026-12-18
**Mode:** Read-only. No exploitation was attempted. No credentials are reproduced in this report.
**Scope:** Local HEAD `53fe88e`, production server files/config, production database privileges, P1 workgroup authorization model, and client auth boundaries.

---

## Findings Summary

| ID | Severity | Component | Finding |
|---|---|---|---|
| SEC-01 | **HIGH** | Production `api/sharaf/SharafProfileController.php` | Global role escalation and user enumeration available to `workgroup_lead` on live production |
| SEC-02 | **HIGH** | Production `services/SharafInvitationService.php` | Production invitation acceptance lacks status, expiry, role-compatibility, issue/workgroup, and row-lock validation |
| SEC-03 | **MEDIUM** | Production MySQL privileges | Runtime DB user `parlink_user@localhost` has `ALL PRIVILEGES` on `parlink.*`, including DDL |
| SEC-04 | **MEDIUM** | Local workspace secrets | Plaintext AI API key in ignored local `config.local.php`; un-ignored `deploy-tooling/env.prod`/tarball contains tokens |
| SEC-05 | **MEDIUM** | Production DB lifecycle | Restore and rehearsal clones of production data remain on the production host with no documented lifecycle |
| SEC-06 | **LOW** | `middleware/SharafAuthMiddleware.php` | JWT secret falls back to literal `'parlink-secret'` if config value is missing |
| SEC-07 | **LOW** | Operations | No scheduled database backup; only one manual backup exists for production |
| SEC-08 | **INFORMATIONAL** | Prior P0.3 gate | Issuer revocation of the legacy AI credential is not formally recorded (carried forward from `SHARAF_P0_3_FINAL_SECURITY_GATE.md`) |

No CRITICAL finding was confirmed. SEC-01/SEC-02 are rated HIGH because they enable unauthorized global role changes and invalid invitation acceptance on live production, but neither directly grants the `admin` role within the allowed role list examined.

---

## SEC-01 — Live production global-role escalation path for `workgroup_lead`

- **Severity:** HIGH
- **Component:** Production `/var/www/parlinkapp/parlink_backend/api/sharaf/SharafProfileController.php`, lines 92–140; route `/api/sharaf/admin/users/role` (`index.php:1419` on production)
- **Verification method (read-only):** SSH read of deployed file; confirmed it contains the pre-fix check:
  ```php
  if ($roleId !== 'workgroup_lead' && !in_array($roleId, ['workgroup_lead', 'coordinator', 'admin'], true)) {
  ```
  at lines 95 and 115. Local fixed version at HEAD uses `isGlobalRoleAdmin()` allowing only `admin`, `network_secretary`, `coordinator`.
- **Evidence:** Production file timestamp `2026-11-24 21:36:47 +0330`; local fix committed in `d7c9950` (`2026-12-16 15:14:58 +0330`). The P1.1 report explicitly confirms the vulnerability existed before remediation.
- **Actual impact:** Any Sharaf account with global role `workgroup_lead` can:
  1. Call `listUsers` to search and enumerate all Sharaf users.
  2. Call `promoteRole` to change any user's global role to any of `academia, innovation, expert, ngo, student, school, media, workgroup_lead`, without owning the target's workgroup. This breaks the global-role vs workgroup-role boundary and can be used to grant the privileged `workgroup_lead` role to arbitrary accounts.
- **Missing fix also affects:** `xampp/htdocs/parlink_backend/services/SharafInvitationService.php` — P1.1 hardening not deployed.
- **Recommended remediation:** Deploy the fixed `SharafProfileController.php` (and related middleware/services) from commit `d7c9950` or HEAD as an urgent priority, after a verified backup. Verify live that `workgroup_lead` receives `403` on `/api/sharaf/admin/users/role` and user listing.

---

## SEC-02 — Live production invitation acceptance lacks validation

- **Severity:** HIGH
- **Component:** Production `/var/www/parlinkapp/parlink_backend/services/SharafInvitationService.php`, `api/sharaf/SharafInvitationsController.php`, `models/SharafInvitation.php`
- **Verification method (read-only):** SSH timestamps (`2026-11-25`) and grep of deployed service: `expires_at` count = `0`. Local fixed service in commit `d7c9950` adds transaction + `FOR UPDATE`, status/expiry checks, target-role compatibility, and active issue/workgroup validation.
- **Actual impact:** On live production, `respond()` does not verify that an invitation is `open`/unexpired, does not check `target_role_id` compatibility, does not verify the related issue/workgroup is active, does not lock rows, and returns internal error messages in HTTP 400 responses. This permits invalid or expired invitations to be accepted and exposes exception text.
- **Recommended remediation:** Deploy the hardened `SharafInvitationService.php` / `SharafInvitationsController.php` / `SharafInvitation.php` with the P1.1 release; do not deploy P1 workgroup endpoints without these fixes.

---

## SEC-03 — Runtime database account has full DDL privileges

- **Severity:** MEDIUM
- **Component:** MySQL grants on production
- **Evidence (verified live):**
  ```
  GRANT USAGE ON *.* TO `parlink_user`@`localhost`
  GRANT ALL PRIVILEGES ON `parlink`.* TO `parlink_user`@`localhost`
  ```
- **Impact:** The web runtime account can `DROP`, `ALTER`, `TRUNCATE` tables and manage indexes/FKs. Any SQL-injection or file-write compromise becomes full data destruction. Runtime and migration privileges are not separated. This was known from P1.8.4 and is still open.
- **Recommended remediation:** Create a separate migration account with DDL rights; grant runtime user only `SELECT, INSERT, UPDATE, DELETE` on the application schema; remove `ALL PRIVILEGES`.

---

## SEC-04 — Plaintext secrets in local workspace and un-ignored deployment folder

- **Severity:** MEDIUM
- **Component:** Local workspace (not tracked in Git)
- **Evidence:**
  - `xampp/htdocs/parlink_backend/config/config.local.php` contains a plaintext AI API key (`api_key` field at lines 33, 49, 57). The file is ignored by `.gitignore`, so it is not in Git history, but it is readable in the workspace.
  - `.deploy-secrets` and `GapGPT API Key.txt` are ignored by `.gitignore`.
  - `deploy-tooling/env.prod` contains tokens for another service (`GOALTIME_API_TOKEN`, `FOOTBALL_DATA_TOKEN`, `DJANGO_SECRET_KEY`) and `deploy-tooling/` is **not** listed in `.gitignore`; it is currently untracked, so a future `git add .` would commit these secrets. `deploy-tooling/gt_deploy.tar.gz` is also untracked.
- **Impact:** Credential exposure to anyone with workspace access; accidental credential commitment to Git is one command away.
- **Recommended remediation:** Rotate any key that has been shared or stored in plaintext. Move secrets outside the repository, add `deploy-tooling/` to `.gitignore` (or remove the secret file from it), and confirm no secrets are tracked (`git ls-files` check). Restrict file permissions on Windows where possible.

---

## SEC-05 — Production-data clones remain on the production host

- **Severity:** MEDIUM
- **Component:** Production MySQL databases
- **Evidence (verified live):** `parlink_restore_p185_20261216_133435Z` (134 tables, 7 workgroups) and `parlink_rehearsal_p186_20261216_154500Z` (138 tables, includes all P1 tables) exist on the production server. No cleanup schedule or lifecycle is documented.
- **Impact:** Duplicate copies of production personal/business data increase attack surface and data-retention exposure. Rehearsal data may contain test fixtures.
- **Recommended remediation:** Drop or archive clones after acceptance, restrict DB access, and document ownership/retention.

---

## SEC-06 — JWT secret fallback to a known literal

- **Severity:** LOW
- **Component:** `xampp/htdocs/parlink_backend/middleware/SharafAuthMiddleware.php` (`authenticate()` and `authenticateOptional()`)
- **Evidence:** `$secret = (string) ($this->config['jwt']['secret'] ?? 'parlink-secret');`
- **Impact:** If the `jwt.secret` key is missing or empty in a deployment, tokens could be forged with the known fallback string. Production config was verified to have a JWT secret set, so production is not currently affected.
- **Recommended remediation:** Fail closed when `jwt.secret` is absent instead of using a default string.

---

## SEC-07 — No automated production database backup

- **Severity:** LOW
- **Component:** Production operations
- **Evidence:** One manual backup exists at `/var/backups/parlinkapp/parlink_full_p185_20261216_133435Z.sql.gz` (hash matches report). No ParLink backup job exists in `/etc/cron.d/` or root crontab; existing cron entries cover law/report sync and legacy notification scripts only.
- **Impact:** Data loss window grows with live writes; no point-in-time recovery. Rollback for P1 DDL depends on a fresh backup that does not exist yet.
- **Recommended remediation:** Add a scheduled `mysqldump --single-transaction` job with checksum verification, retention policy, and off-host copy; verify restore periodically.

---

## SEC-08 — Legacy AI credential revocation not formally confirmed

- **Severity:** INFORMATIONAL
- **Source:** `SHARAF_P0_3_FINAL_SECURITY_GATE.md`
- **Status at audit:** Not re-verified. The prior gate marked issuer revocation of the legacy AI proxy credential as "OPERATOR ACTION REQUIRED". No evidence in the repository shows formal confirmation. Production AI is reported fail-closed (`503`); this audit did not send a POST to test it.
- **Recommended remediation:** Obtain written confirmation from the credential issuer and store it with the security records.

---

## Verified Security Controls (Local HEAD)

These were checked in source and are sound in the local code (not deployed):

- **Authentication middleware:** JWT decoded with configured secret; supports Sharaf token (`sub = sharaf_users.id`) and main Parlink `type=access` token (`sub = users.id`). Rejects invalid/expired tokens with `401`.
- **Virtual admin boundary:** Virtual actor is created only when no `sharaf_users` row exists, JWT `type === 'access'`, DB `users.role === 'admin'`, and `is_active === 1`. No synthetic `sharaf_users` row is created. Virtual admin cannot submit applications, leave, or accept invitations (`401`), and cannot create invitations (`422`).
- **IDOR protections:** Workgroup-scoped checks in application/invitation detail and management services verify actor is applicant/target, active member, lead, or global admin. Member listings restrict non-managers to active members only.
- **SQL safety:** Prepared statements used throughout P1 services. The only dynamic SQL fragments are a whitelisted column list (`name_fa`, `target_role`) and integer-clamped `LIMIT/OFFSET` (`min(100, max(1, ...))`).
- **Transactions and integrity:** Workgroup write paths use `beginTransaction()` / `FOR UPDATE`; DB unique keys enforce single active lead and single active membership; duplicate-key `23000` mapped to `409`.
- **Role separation:** Workgroup role changes update only `sharaf_workgroup_members.role`; global `sharaf_users.role_id` is not modified.
- **Error disclosure:** Controller maps exceptions to generic error messages through `handleException()`; production `debug=false`.
- **Production config (verified booleans only):** `app.env=production`, `app.debug=false`, JWT secret set, CORS origins restricted to `parlinkapp.ir` / `www.parlinkapp.ir` / subpaths.

---

## Out of Scope / Not Tested

- No active exploitation or load testing was performed.
- No scan of all legacy Parlink modules (laws, office, meetings, representatives) was performed; findings focus on Sharaf workgroup release and the production deployment surface.
- No verification of client token storage (`localStorage`, secure storage) was performed.
- No verification of file upload paths or Nginx rules beyond the deny rules observed.
