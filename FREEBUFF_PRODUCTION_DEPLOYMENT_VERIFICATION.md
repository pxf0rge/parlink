# Parlink — Independent Production Deployment Verification

**Audit date:** 2026-12-18 (UTC ~21:50)
**Host:** `parlinkapp.ir` (`srv5856293126`)
**Access:** Existing root SSH key worked; all checks were read-only. No credentials are reproduced.
**Claim under test:** That the Parlink / Sharaf workgroup release is complete, integrated, tested, and operational in production.

---

## 1. Verdict

**Production deployment of the P1 Sharaf workgroup release: NOT DEPLOYED.**
Production matches approximately commit `529a435` (2026-12-16 15:03) and is about 7 commits behind local HEAD `53fe88e` (2026-12-16 16:45). P1 database migrations have never been applied to `parlink`.

---

## 2. Server and Database Identity (Verified Live)

| Item | Observed |
|---|---|
| Hostname | `srv5856293126` |
| MySQL version | `8.0.46-0ubuntu0.24.04.6` |
| PHP CLI | `8.3.6` |
| Databases | `parlink`, `parlink_restore_p185_20261216_133435Z`, `parlink_rehearsal_p186_20261216_154500Z`, `parlinkapp_wp` |
| Production backend path | `/var/www/parlinkapp/parlink_backend` |
| Production admin path | `/var/www/parlinkapp/admin` |
| Production web app path | `/var/www/parlinkapp/app` (Flutter web build dated 2026-09-22) |
| Production reps path | `/var/www/parlinkapp/reps` (dated 2026-09-22) |

---

## 3. Deployed Backend vs Repository

| File / Area | Production | Local HEAD (`53fe88e`) | Match |
|---|---|---|---|
| `index.php` | 97,069 bytes, 2026-12-16 14:54 | 103,589 bytes | **No** — production lacks `$sharafWorkgroups` bootstrap and all 28 workgroup routes (`index.php:1386-1417` local) |
| `api/sharaf/SharafWorkgroupsController.php` | **Absent** | Present (16,340 bytes) | **No** |
| `services/SharafWorkgroupApplicationService.php` | **Absent** | Present | **No** |
| `services/SharafWorkgroupInvitationService.php` | **Absent** | Present | **No** |
| `services/SharafWorkgroupManagementService.php` | **Absent** | Present | **No** |
| `database/run_sharaf_p1_[1-4]_migration.php` | **Absent** | Present | **No** |
| `api/sharaf/SharafProfileController.php` | 2026-11-24 (pre-P1.1 security fix) | Hardened in `d7c9950` | **No** |
| `services/SharafInvitationService.php` | 2026-11-25 (pre-P1.1 validation) | Hardened in `d7c9950` | **No** |
| `bootstrap.php` | 2026-12-16 14:53, 21,910 bytes | 2026-12-16 15:20, 22,063 bytes | **No** |
| `admin/js/modules/sharaf-workgroups.js` | **Absent** | Present (61,886 bytes) | **No** |
| `admin/index.html` and `js/app.js` references to `sharaf-workgroups` | 0 | Wired | **No** |

Recent production deployment artifacts suggest the last backend/admin deploy occurred around 2026-12-16 14:53–15:03, before P1.1 (`d7c9950` at 15:14). Backups directory contains dated deployment backups up to `20261210_015835_backend` and no P1 deployment backup.

---

## 4. Production Database Schema vs Expected P1 Schema

| Check | Production `parlink` | Expected after P1 | Status |
|---|---|---|---|
| Base tables | 134 | 138 | **Mismatch** |
| `sharaf_workgroup_members` | Absent | Present | **Failed** |
| `sharaf_workgroup_applications` | Absent | Present | **Failed** |
| `sharaf_workgroup_invitations` | Absent | Present | **Failed** |
| `sharaf_workgroup_activity_log` | Absent | Present | **Failed** |
| `sharaf_workgroups` columns | `id, issue_id, name_fa, lead_name, target_role, status, created_at` | Plus `lead_user_id`, `updated_at` | **Pre-P1** |
| Unique keys `uk_sharaf_wg_active_member`, `uk_sharaf_wg_single_active_lead`, `uk_sharaf_wg_pending_app`, `uk_sharaf_wg_pending_inv` | Absent | Present | **Failed** |
| Row counts | `sharaf_workgroups=7`, `sharaf_users=32`, `sharaf_roles=16`, `sharaf_issues=4` | Preserved | Baseline intact |

Verified in rehearsal DB `parlink_rehearsal_p186_20261216_154500Z`: 138 tables including all four P1 tables plus `sharaf_workgroups`. This proves the migrations were rehearsed, not that they were applied to production.

---

## 5. Live Route and Endpoint Probes (Read-Only)

| Probe | HTTP result | Interpretation |
|---|---|---|
| `GET https://parlinkapp.ir/parlink_backend/api/sharaf/workgroups` | **404** `{"success":false,"code":"NOT_FOUND","message":"Route not found."}` | Workgroup feature not deployed |
| `GET https://parlinkapp.ir/parlink_backend/api/sharaf/workgroups/applications/my` | **404** | Not deployed |
| `GET https://parlinkapp.ir/admin/` | 200 | Admin shell loads |
| `GET https://parlinkapp.ir/admin/js/modules/sharaf-workgroups.js` | **404** | Admin workgroup module not deployed |
| `GET https://parlinkapp.ir/parlink_backend/api/sharaf/issues` | 200 | Existing Sharaf functionality operational |
| `GET https://parlinkapp.ir/parlink_backend/api/sharaf/home` | 404 | Route absent in deployed version (not a P1 endpoint) |

No write requests were made to production.

---

## 6. Configuration Verification (Values Redacted)

Verified from `/var/www/parlinkapp/parlink_backend/config/config.local.php` key structure only:
- `app.env = production`
- `app.debug = false`
- `jwt.secret` present (non-empty)
- `cors.allowed_origins` = `["https://parlinkapp.ir","https://www.parlinkapp.ir","https://parlinkapp.ir/app","https://parlinkapp.ir/rep","https://parlinkapp.ir/admin"]`
- DB and AI credentials present (not printed)
- Nginx site config has deny rules for `.bak`, `.sql`, `.log`, `.ini`, `.conf`, backup suffixes and dotfiles.

Production config is properly hardened. It is consistent with the pre-P1 deployed code.

---

## 7. Backups and Recovery

| Item | Observed |
|---|---|
| Backup file | `/var/backups/parlinkapp/parlink_full_p185_20261216_133435Z.sql.gz` |
| Size / permissions | 146,101,346 bytes, `root:root`, mode `600` |
| SHA-256 | `917705fe34b6bc248e4b9f1b3838ee845f2120cab3bd8ff024f3079f84302411` (recomputed live; matches `.sha256` file and report) |
| Restore DB | `parlink_restore_p185_20261216_133435Z` — 134 tables, 7 workgroups (intact) |
| Rehearsal DB | `parlink_rehearsal_p186_20261216_154500Z` — 138 tables, P1 schema present |
| Backup age at audit | ~2 days (2026-12-16 17:05 local; live writes since then are not captured) |
| Automated backup schedule | **None found** in `/etc/cron.d/` or root crontab for `parlink` |
| Recovery documentation | `SHARAF_P1_8_5_RECOVERY_INSTRUCTIONS.md` exists locally only (untracked) |
| Rollback path | DDL migrations auto-commit; rollback = restore pre-migration backup, not yet tested after P1 |

---

## 8. Production Flutter / Client Status

- Production `/app` (Flutter Web) build is dated 2026-09-22; no workgroup screens or P1 assets deployed.
- Production `/reps` (Representatives Web) is dated 2026-09-22.
- A local Android release APK exists at `parlink/build/app/outputs/flutter-apk/app-release.apk` (not independently rebuilt in this audit; no evidence of distribution to users).
- No P1 Flutter code can be confirmed in production mobile clients; app-store/device distribution is outside SSH visibility. Regardless, the backend endpoints it depends on return 404 in production.

---

## 9. Production Claims That Remain Unverified

- Production mobile app binary installed on real user devices.
- Live API concurrency under load.
- Whether the legacy AI credential issuer formally revoked the credential (SEC-08).
- Automatic backup/restore drill in production.

---

## 10. Conclusion

Production is operational for the **pre-P1** platform (`/api/sharaf/issues` = 200, admin shell = 200, 134 tables intact, verified backup). Production is **not running the P1 workgroup release** in any layer: backend, admin, database, or web client. The deployment-related completion claims in the handover and P1.7/P1.8 reports are not supported by the live system. The P1.1 security fixes are also missing from production.
