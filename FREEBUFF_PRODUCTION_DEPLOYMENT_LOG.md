# Parlink — Production Deployment Log

**Deployment date:** 2026-12-19 (UTC ~10:27–11:20)
**Host:** `parlinkapp.ir` (`srv5856293126`)
**Database:** MySQL 8.0.46-0ubuntu0.24.04.6, schema `parlink`
**Source deployed:** local Git HEAD `d73cc8e` (runtime code) with migrations/admin; subsequent commit `197b5c1` changes tests only.
**Deployment method:** reviewed `git archive` of exact manifest files, installed with owner `www-data:www-data` mode 644; no local config, tests, docs, or tooling deployed.

---

## 1. Pre-Deployment State

| Item | Value |
|---|---|
| Production `parlink` | 134 tables; `sharaf_workgroups` 7 rows pre-P1 columns |
| Production backend | no workgroup controller/services/routes; old `SharafProfileController` (2026-11-24), old `SharafInvitationService` (2026-11-25) |
| Production Admin | 0 `sharaf-workgroups` references; module absent |
| Production config | unchanged, `env=production`, `debug=false`, JWT secret set, CORS restricted |
| Code snapshot | `/var/backups/parlinkapp/code_pre_remediation_20261219_105641Z.tar.gz` (11.7 MB, mode 600) |

## 2. Pre-Migration Backup (verified before any migration)

- File: `/var/backups/parlinkapp/parlink_full_remediation_20261219_105641Z.sql.gz`
- Size/mode: 146,103,365 bytes, `root:root`, 600
- SHA-256 file: `.sha256`; `sha256sum -c` → OK
- `gzip -t` → OK
- MySQL dump header: `MySQL dump 10.13 Distrib 8.0.46`
- Restored into fresh DB `parlink_restore_rem_20261219_105641Z` → 134 tables, workgroups 7, users 32, roles 16, issues 4 (usable proof)
- Rehearsal DB `parlink_rehearsal_rem_20261219_105641Z` → P1.1–P1.4 applied; 138 tables; keys `uk_sharaf_wg_active_member`, `uk_sharaf_wg_pending_app`, `uk_sharaf_wg_pending_inv`, `uk_sharaf_wg_single_active_lead`; `sharaf_workgroups` columns include `lead_user_id`, `updated_at`; row counts unchanged; idempotent re-run OK.

## 3. Production Migrations Applied

Executed on `parlink` after verifying `SELECT DATABASE()` = `parlink` (MySQL 8.0.46):

| Script | Output |
|---|---|
| `run_sharaf_p1_1_migration.php` | Added `lead_user_id`, `updated_at`, index `idx_sharaf_wg_lead`, FK `fk_sharaf_wg_lead`; created `sharaf_workgroup_members`, `sharaf_workgroup_activity_log`; workgroups=7 |
| `run_sharaf_p1_2_migration.php` | Added `idx_wg_mem_wg`, virtual `active_user_id`, `uk_sharaf_wg_active_member`; dropped legacy `uk_sharaf_wg_member` (new table empty); created `sharaf_workgroup_applications` |
| `run_sharaf_p1_3_migration.php` | Created `sharaf_workgroup_invitations` with generated `pending_target_user_id` and `uk_sharaf_wg_pending_inv` |
| `run_sharaf_p1_4_migration.php` | Added generated `active_lead_marker` and `uk_sharaf_wg_single_active_lead` |

Post-migration verification (production):
- `tables=138`
- 4 new tables + `sharaf_workgroups`
- unique keys: all 4 expected; legacy key absent
- row counts unchanged: workgroups 7, users 32, roles 16, issues 4; all 4 new tables 0 rows
- invariants: 13/13 passed

## 4. Deployed Files and Hashes (production, lowercase hex)

Backend (`/var/www/parlinkapp/parlink_backend`):
- `index.php` — `2c0704126a9a7838ca415cda977162b9e1bd97823f77ec1be1384405280c9d72`
- `bootstrap.php` — `c4325780537fd80dbb9e01601beb29049450d208a7b876203d92569c15c749c2`
- `middleware/SharafAuthMiddleware.php` — `66bcc733af270f83bc2eb8a3b848a342c0160b0d099c134c537bb4ed9ffcf1e0`
- `models/SharafInvitation.php` — `c5b404e044d4b0b4a905bef3d388810d69e1cc4c2de4f475f1457caa7fc5042a`
- `api/sharaf/SharafProfileController.php` — `c737b96d02ede5dffd6ca64b96146739a59acec2f30504d8d62d0b88f55d1cd3`
- `api/sharaf/SharafInvitationsController.php` — `28a08501b98d852fae0b012946a4aaeaa10ff7d67f73d4d51d8525cf20cc8f4d`
- `api/sharaf/SharafWorkgroupsController.php` — `8a6bbe46c256a3d317ff201b5e275536ed96f4accdeac287759881e0ebc84561`
- `services/SharafInvitationService.php` — `96272874275c2593142aceb86e06d6dfb93a9bdfd3e79207ecf5f8444c46d7d7`
- `services/SharafWorkgroupApplicationService.php` — `759bbb45380f08991a811ef62b1b7cdefc306b7e107ace7e04bd8960ab46a592`
- `services/SharafWorkgroupInvitationService.php` — `93f6a3b2647cbcb2fd0fde8c2ac04a73ab2d34e8b68c82e9e9c2f9d86c0c5f01`
- `services/SharafWorkgroupManagementService.php` — `5a524fe98d842650bd78067e0e09fdffaff149aa3990fdb5107df62928a0d4bb`
- `database/run_sharaf_p1_1..4_migration.php`, `database/sharaf_schema.sql` installed

Admin (`/var/www/parlinkapp/admin`):
- `index.html` — `d6b2abd9275f0568cabe2b3b92e9a581c26d90370edd9907c07d431d0b3dc7b0` (includes `sharaf-workgroups.js?v=20261216a`)
- `js/app.js` — `9cac4d20ea8e615d0c2f8ece00837075327e324401f0a2ae16f2676d9a5d709d`
- `js/modules/sharaf-workgroups.js` — `e65b79552e0a3c158d16da15a70c7206a471cc75497d88da6e231dd90712facd`

Note: production files retain CRLF line endings from the Windows archive; content matches the local Git blobs modulo line endings. Production `index.php`/`bootstrap.php` were normalized-diffed against HEAD before deployment: the only differences were the P1 workgroup additions; no production-only code was overwritten.

Post-deploy checks:
- `php -l` on 11 changed PHP files: all "No syntax errors"
- `systemctl reload php8.3-fpm`; `is-active` → active
- Production `config/config.local.php` mtime unchanged (2026-12-16 14:54)

## 5. Live Verification (HTTPS)

| Probe | Result |
|---|---|
| `GET /parlink_backend/api/sharaf/workgroups` | 200 (JSON list, 7 existing workgroups, `lead_user_id: null`) |
| `GET /parlink_backend/api/sharaf/workgroups/1` | 200 |
| `GET /parlink_backend/api/sharaf/workgroups/applications/my` (no token) | 401 |
| `GET /parlink_backend/api/sharaf/workgroups/invitations/my` (no token) | 401 |
| `GET /parlink_backend/api/sharaf/workgroups/1/members` (no token) | 401 |
| `GET /parlink_backend/api/sharaf/workgroups/1/activity` (no token) | 401 |
| `GET /parlink_backend/api/sharaf/workgroups/1/stats` (no token) | 401 |
| `GET /parlink_backend/api/sharaf/admin/users` (no token) | 401 |
| `GET /parlink_backend/api/sharaf/issues` | 200 |
| `GET /admin/` | 200 |
| `GET /admin/js/modules/sharaf-workgroups.js` | 200 |
| Admin index contains module reference | `sharaf-workgroups.js?v=20261216a` |

SEC-01 live negative (non-mutating HTTP with valid `workgroup_lead` JWT from production config secret, token not logged/printed):
- `GET /api/sharaf/admin/users` → **403 FORBIDDEN**
- `POST /api/sharaf/admin/users/role` (nonexistent target, invalid for mutation) → **403 FORBIDDEN**
- `GET /api/sharaf/workgroups/1/stats` → **403 FORBIDDEN**
- role in DB unchanged → `yes`

SEC-02 verification: production files match hardened version (hash above); expiry/status/role/duplicate/concurrency behaviors exercised over real HTTP on isolated MySQL 8 DB (H24, H25, H30, legacy P1.1 suite) — see test report.

## 6. Production Hardening

- DB grants before: `GRANT ALL PRIVILEGES ON parlink.* TO parlink_user@localhost` (+ temporary test DB grants)
- After: `GRANT USAGE ON *.*` + `GRANT SELECT, INSERT, UPDATE, DELETE ON parlink.*`
- Verified all runtime `CREATE TABLE IF NOT EXISTS`/`ALTER TABLE` guarded paths target objects that already exist in production (`admin_audit_logs`, `sharaf_workspace_messages`, `sharaf_presskit_briefs`, `sharaf_events`, `sharaf_user_quests`, `sharaf_users.is_active`, `is_coordinator`); no views.
- App smoke after grant change: workgroups 200, issues 200, admin 200.
- Automated backup:
  - Script `/usr/local/sbin/parlink_backup.sh` (root, 700): `mysqldump --single-transaction --quick --routines --triggers --events --hex-blob` → gzip → sha256 → gzip test → sha256 verify → retain 14 days → log via logger.
  - Cron `/etc/cron.d/parlink-backup`: `15 2 * * * root ...`.
  - Verified run: `/var/backups/parlinkapp/parlink_daily_20261219_110856Z.sql.gz` (146,104,273 bytes, 600) + sha256.
- Clone cleanup: dropped `parlink_restore_p185_20261216_133435Z`, `parlink_rehearsal_p186_20261216_154500Z`, and all `*_rem_20261219_105641Z` DBs; revoked their grants; Parlink DBs remaining: `parlink` (138 tables), `parlinkapp_wp`.
- Removed staged code/config copies from `/tmp`.

## 7. Logs

- No application error log entries after deployment (`storage/logs/` contains only existing `laws_cron.log`/`reports_cron.log`; no app.log).
- Nginx error log tail shows unrelated WordPress site errors (bahamcity.ir), none for `parlinkapp.ir` probes.
- PHP built-in server staging log reviewed for HTTP suite; no fatal errors.

## 8. Recovery Information

- Pre-migration DB backup: `/var/backups/parlinkapp/parlink_full_remediation_20261219_105641Z.sql.gz` (+ `.sha256`), verified.
- Automated daily backup: `/var/backups/parlinkapp/parlink_daily_20261219_110856Z.sql.gz`.
- Pre-deployment code snapshot: `/var/backups/parlinkapp/code_pre_remediation_20261219_105641Z.tar.gz` (extract over `/var/www/parlinkapp` to roll back backend/admin; does not include uploads/storage logs).
- Code rollback: old code works with migrated (additive) schema; or restore DB backup into fresh DB and swap.
- DB rollback: DDL auto-commits; restore backup into fresh DB and swap/restore; writes after backup are lost.
- Runtime DB grant recovery: root via Unix socket can re-grant; runtime account needs only DML for normal operation; future migrations must run as root/CLI (or a dedicated migration account).
