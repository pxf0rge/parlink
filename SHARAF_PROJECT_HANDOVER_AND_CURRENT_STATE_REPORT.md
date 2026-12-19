# Sharaf / Parlink — Project Handover and Current State Report

**Date:** 2026-12-18
**Phase:** Context restoration only (read-only)
**Scope:** Read-only inspection of local repositories and production server via SSH.
**Changes made:** None to application source, databases, or Git. This report is the only new file.

---

## 1. Project Architecture

Sharaf (پارلینک شرف) is a civic-tech module inside the Parlink platform. It connects specialists, researchers, organizations, students, workgroups, the secretariat, parliament representatives, and administrators.

Key layers:

| Layer | Location (actual) | Stack |
|---|---|---|
| Main Flutter app | `parlink/` | Flutter / Dart, `flutter_bloc`, REST to `/parlink_backend` |
| Flutter web app | `parlink_web/` | Flutter Web |
| Representatives app | `representatives/` | Flutter (embedded as path dependency in `parlink`) |
| Representatives web app | `representatives_web/` | Flutter Web |
| PHP backend API | `xampp/htdocs/parlink_backend/` | PHP 8.x, PDO, custom MVC-lite router |
| Admin panel | `xampp/htdocs/admin/` | Vanilla JS SPA |
| MySQL database | Production `parlink` | MySQL 8.0.46, InnoDB, `utf8mb4_unicode_ci` for Sharaf tables |

Critical architectural distinction (target of P1.1–P1.4):

- **Global roles** live in `sharaf_users.role_id` / `sharaf_roles`. They apply to the whole platform.
- **Workgroup membership roles** live in `sharaf_workgroup_members.role` (`lead`, `reviewer`, `member`, `observer`). They apply only inside one workgroup.
- **Issue-level collaborations** remain in `sharaf_collaborations` / `sharaf_invitations` and are not replaced.
- **Workgroup leadership** is tracked by `sharaf_workgroups.lead_user_id` plus the single-active-lead DB constraint.
- **Membership state** is `active`, `suspended`, `removed`, `left`; history rows are kept.

**Important correction to the handover document:** the four apps are NOT separate Git repositories. All of them live in ONE Git repository at `C:\Parlink` on branch `master`. There is no `.git` inside `parlink`, `parlink_web`, `representatives`, `representatives_web`, `xampp/htdocs/parlink_backend`, or `xampp/htdocs/admin`. The names `parlink_backend` and `admin` from the handover correspond to `xampp/htdocs/parlink_backend` and `xampp/htdocs/admin`.

---

## 2. Repository Identity and Git Status (**VERIFIED**)

Single monorepo: `C:/Parlink`

- **Branch:** `master`
- **HEAD:** `53fe88ec1f873685fab65e77e2f4e25b4c2be2af`
- **HEAD date:** 2026-12-16 16:45:58 +0330
- **HEAD subject:** `fix(sharaf): track workgroup controller for deployment`
- **Tracked files modified:** None (`git status --porcelain` shows only `??` entries).
- **Untracked entries (26):** 23 `SHARAF_*.md` reports (including P1.8.1–P1.8.6 and this report), `deploy-tooling/`, 2 `.docx` files, `مشترک.docx`, `پارلینک.docx`.

Recent commit chain (verified with `git log --oneline`):

```
53fe88e fix(sharaf): track workgroup controller for deployment
d73160f P1.7.1: resolve Flutter test mocks, virtual admin audit attribution, and invitation revoke
103e199 P1.7: full-stack workgroup auth boundary, activity log API, and E2E validation
d7860b3 P1.6: integrate Sharaf workgroup management into Admin Panel
d9bd3c4 feat(flutter): integrate sharaf workgroup management (p1.5)
ebc1736 feat(sharaf): implement workgroup member, leadership, and lifecycle management (p1.4)
23793a8 feat(sharaf): implement targeted workgroup invitation system (p1.3)
9241e3a feat(sharaf): implement workgroup membership application workflow (p1.2)
d7c9950 feat(sharaf): remediate workgroup role/invitation security and add p1.1 schema foundation
529a435 fix(ai): propagate 503 status and centralize gapgpt key resolution
c819384 refactor(ai): remove nvidia/nproxy and migrate exclusively to gapgpt
```

All historical commit hashes in the handover match the repository, except that the handover listed them as separate-repo hashes. They are commits in this one monorepo.

**Verified shared code presence:**
- `xampp/htdocs/parlink_backend/api/sharaf/SharafWorkgroupsController.php` is tracked (lowercase `sharaf`, 16,340 bytes).
- Migration scripts `run_sharaf_p1_1_migration.php` through `run_sharaf_p1_4_migration.php` are tracked.
- Flutter workgroup screens exist under `parlink/lib/features/sharaf/presentation/screens/`.
- Admin module `xampp/htdocs/admin/js/modules/sharaf-workgroups.js` and test `tests/sharaf_workgroups.test.mjs` exist.
- Backend Sharaf tests `SharafP0SecurityTest.php`, `SharafP11FoundationTest.php`, `SharafP12ApplicationTest.php`, `SharafP13InvitationTest.php`, `SharafP14ManagementTest.php`, `SharafP17IntegrationTest.php` exist.

---

## 3. Migration File Inventory (**VERIFIED**)

Location: `xampp/htdocs/parlink_backend/database/`

| Order | File | What it does | Idempotency |
|---|---|---|---|
| 1 | `run_sharaf_p1_1_migration.php` | Adds `sharaf_workgroups.lead_user_id` (nullable, FK to `sharaf_users(id)` ON DELETE SET NULL), `updated_at`, index `idx_sharaf_wg_lead`, FK `fk_sharaf_wg_lead`. Creates `sharaf_workgroup_members` (with `uk_sharaf_wg_member (workgroup_id, user_id)`) and `sharaf_workgroup_activity_log`. | Checks `INFORMATION_SCHEMA` before each ALTER; `CREATE TABLE IF NOT EXISTS`. |
| 2 | `run_sharaf_p1_2_migration.php` | Adds index `idx_wg_mem_wg`, virtual column `active_user_id`, unique key `uk_sharaf_wg_active_member (workgroup_id, active_user_id)`, drops old `uk_sharaf_wg_member`. Creates `sharaf_workgroup_applications` with virtual `pending_user_id` and `uk_sharaf_wg_pending_app`. | Checks `INFORMATION_SCHEMA`; `CREATE TABLE IF NOT EXISTS`. |
| 3 | `run_sharaf_p1_3_migration.php` | Creates `sharaf_workgroup_invitations` with `target_role` ENUM(member/reviewer/observer), virtual `pending_target_user_id`, `uk_sharaf_wg_pending_inv`, FKs to workgroups and users. | `CREATE TABLE IF NOT EXISTS`. |
| 4 | `run_sharaf_p1_4_migration.php` | Adds virtual column `active_lead_marker` and unique key `uk_sharaf_wg_single_active_lead (workgroup_id, active_lead_marker)` to `sharaf_workgroup_members`. | Checks `INFORMATION_SCHEMA` before ALTER. |

**Connection selection:** Each script loads `config/config.php`, merges `config/config.local.php` if present, and calls `Database::connection($config)`. No database name is hardcoded. The target database is whatever `config.local.php` points to. This means a safe rehearsal needs a `config.local.php` that points to the rehearsal database (as reported in P1.8.6).

**Behavior notes:**
- No explicit transaction around DDL. MySQL DDL auto-commits, so a failure between statements leaves partial state. Rollback is not automatic; restore from backup is required.
- P1.2 drops the P1.1 unique key `uk_sharaf_wg_member` and replaces it with the active-only unique key. This is additive for historical rows but changes the index set.
- No destructive `DROP TABLE` of existing tables, no deletion/rewriting of `sharaf_workgroups` or `sharaf_users` data. Existing `sharaf_collaborations` and `sharaf_invitations` are not touched.
- On a pre-P1 baseline (production), tables `sharaf_workgroup_members`, `sharaf_workgroup_applications`, `sharaf_workgroup_invitations`, `sharaf_workgroup_activity_log` do not exist yet. The assumed-input checks for duplicate active memberships/leads are therefore not applicable before P1.1 creates the table.

---

## 4. Historical Phase Completion Summary

Status meaning: VERIFIED = directly confirmed in this session, or confirmed by report evidence where noted; UNVERIFIED = not re-executed in this session.

| Phase | Report present | Claimed result | My verification status |
|---|---|---|---|
| P0 | Yes (multiple docs) | Security and data-integrity fixes | Supported by tracked code/commits; not re-run. |
| P0.5 / P0.6.1 | Yes | GapGPT-only AI integration; commit `529a435` present in history | Commit `529a435` VERIFIED in git log. |
| P1.0 | Yes | Workgroup architecture audit | Report exists. |
| P1.1 | Yes; commit `d7c9950` | Workgroup foundation and security | Migration and commit VERIFIED in git. Tests not re-run this session. |
| P1.2 | Yes; commit `9241e3a` | Applications | Commit and migration VERIFIED in git. |
| P1.3 | Yes; commit `23793a8` | Targeted invitations | Commit and migration VERIFIED in git. Notifications were not implemented. |
| P1.4 | Yes; commit `ebc1736` | Members, leadership, lifecycle | Commit and migration VERIFIED in git. |
| P1.5 | Yes; commit `d9bd3c4` | Flutter integration | Commit and files VERIFIED in git. |
| P1.6 | Yes; commit `d7860b3` | Admin integration | Commit and files VERIFIED in git. |
| P1.7 | Yes; commit `103e199` | Full-stack integration, activity API, virtual admin actor | Commit and files VERIFIED in git. |
| P1.7.1 | Yes; commit `d73160f` | Flutter test fixes, activity attribution, revoke permission | Commit VERIFIED in git. |
| P1.8 | Yes | Production readiness audit, CONDITIONAL GO | Report exists. |
| P1.8.1 | Yes | APK build, local HTTP smoke, Git tracking gap found | Report exists. |
| P1.8.2 | Yes; commit `53fe88e` | Controller tracked in Git | HEAD VERIFIED. |
| P1.8.3 | Yes | Local-only DB/backup readiness, CONDITIONAL GO | Superseded by P1.8.4/P1.8.5. |
| P1.8.4 | Yes | Live production preflight, GO FOR BACKUP PHASE | Production values re-verified live (see Sections 5–8). |
| P1.8.5 | Yes | Full backup + isolated restore verification | Backup hash/size/restore DB re-verified live (see Sections 6–8). |
| **P1.8.6** | **Yes — report already exists** | Migration rehearsal on `parlink_rehearsal_p186_20261216_154500Z`; migrations and idempotency passed; 3 test-script Linux/strict-mode issues; CONDITIONAL GO | Rehearsal DB exists with the 4 new tables and key constraints (see Section 9). Full test results were not re-run this session. |

---

## 5. Production Environment Status (**VERIFIED live via SSH on 2026-12-18**)

- Host: `parlinkapp.ir` / hostname `srv5856293126` (SSH as `root`, key-based).
- MySQL: `8.0.46-0ubuntu0.24.04.6`.
- Databases matching `parlink%`:
  - `parlink` (production)
  - `parlinkapp_wp` (unrelated WordPress database)
  - `parlink_restore_p185_20261216_133435Z` (verified original restore)
  - `parlink_rehearsal_p186_20261216_154500Z` (P1.8.6 rehearsal)
- Production `parlink`:
  - Base tables: **134**
  - `sharaf_workgroups` = **7**, `sharaf_users` = **32**, `sharaf_roles` = **16**, `sharaf_issues` = **4**
  - Pre-P1 schema: `sharaf_workgroups` has columns `id, issue_id, name_fa, lead_name, target_role, status, created_at` (no `lead_user_id`, no `updated_at`).
  - The four P1 tables are absent.
  - Production is untouched by P1.1–P1.4 migrations.

---

## 6. Verified Backup Details (**VERIFIED live**)

- File: `/var/backups/parlinkapp/parlink_full_p185_20261216_133435Z.sql.gz`
- Size: `146,101,346` bytes
- Mode / owner: `600` / `root:root`
- SHA-256: `917705fe34b6bc248e4b9f1b3838ee845f2120cab3bd8ff024f3079f84302411`
- Metadata file exists: `...sql.gz.sha256` (132 bytes, mode `600`, same hash).
- `sha256sum` output matches the recorded value.
- `gzip -t` passes.

---

## 7. Original Restore Status (**VERIFIED live**)

- Database: `parlink_restore_p185_20261216_133435Z`
- Base tables: **134**
- Rows: `sharaf_workgroups` = 7, `sharaf_users` = 32, `sharaf_roles` = 16, `sharaf_issues` = 4
- P1 workgroup tables absent (0 of 4).
- Still intact and not used as the rehearsal target.

---

## 8. Disk Capacity (**VERIFIED live**)

- `/` total 48G, used 20G, **29G available** (41% used).
- `/var/lib/mysql` total size: 5.3G.
- Backup directory `/var/backups/parlinkapp` exists (`drwx------ root:root`) with the P1.8.5 backup and many older dated backend/admin backup folders.

---

## 9. P1.8.6 Rehearsal Evidence Observed (**VERIFIED live, partial**)

The P1.8.6 report file `SHARAF_P1_8_6_PRODUCTION_MIGRATION_REHEARSAL_REPORT.md` is present (untracked), dated 2026-12-16. The rehearsal database already exists on production host.

Directly observed on `parlink_rehearsal_p186_20261216_154500Z`:

- Base tables: **138** (134 + 4 new).
- Row counts preserved: `sharaf_workgroups` = 7, `sharaf_users` = 32, `sharaf_roles` = 16, `sharaf_issues` = 4.
- New tables present: `sharaf_workgroup_members`, `sharaf_workgroup_activity_log`, `sharaf_workgroup_applications`, `sharaf_workgroup_invitations`.
- `sharaf_workgroups` has new columns `lead_user_id` and `updated_at`.
- New unique keys present: `uk_sharaf_wg_active_member`, `uk_sharaf_wg_single_active_lead`, `uk_sharaf_wg_pending_app`, `uk_sharaf_wg_pending_inv`.

Reported by the P1.8.6 report (not re-executed now):
- All 4 migrations exited 0 on first run and on idempotency rerun.
- P1.2 (9/9), P1.3 (6/6), P1.4 (6/6) passed on MySQL 8.0.46.
- P1.1 had 8/11 passed: 3 subprocess tests hardcode a Windows path `c:/Parlink/xampp/htdocs/parlink_backend/core/Database.php`.
- P1.7 test failed at line 94: `Field 'organization' doesn't have a default value` under MySQL 8 strict mode (test fixture INSERT into `sharaf_users` omits NOT NULL columns).
- P0 security test failed at line 32: hardcoded `api/Sharaf/` casing in `require_once` on case-sensitive Linux (actual tracked dir is lowercase `api/sharaf/`).
- These were classified as test-fixture defects, not migration/service defects.

**Important:** The handover document says P1.8.6 is "the next task". Current evidence shows P1.8.6 has already been executed (or at least its report and rehearsal database exist). Treat that report's results as historical claims; only the schema/row counts were re-verified by me.

---

## 10. Remaining Technical Risks

1. **Production is still pre-P1.** P1.1–P1.4 migrations and the backend/admin/Flutter workgroup release are not deployed.
2. **Backup freshness:** The only verified backup is from 2026-12-16 13:34 UTC. Any production writes after that time are not in it. A fresh backup is needed immediately before any authorized production migration.
3. **Test-script portability:** `SharafP11FoundationTest.php` hardcodes Windows paths; `SharafP0SecurityTest.php` hardcodes `api/Sharaf/` casing; `SharafP17IntegrationTest.php` omits NOT NULL columns on MySQL 8 strict mode. These block clean test runs on the production-like Linux/MySQL 8 environment until fixed.
4. **Privilege separation:** Runtime DB user `parlink_user` has `ALL PRIVILEGES` on `parlink.*` (reported in P1.8.4; not re-checked in this session). Runtime vs migration privileges are not separated.
5. **Admin invitation creation limitation:** A pure admin account without a `sharaf_users` row receives `422` on invitation creation because of the `inviter_user_id` FK. This is intentional but an operational limitation.
6. **Notifications:** Targeted workgroup notifications are not implemented (no suitable Sharaf inbox/target mapping).
7. **Rollback:** DDL auto-commits. Rollback after P1.1–P1.4 requires restoring the pre-migration backup; P1.2 and P1.4 alter existing index structure.
8. **Rehearsal database cleanup:** `parlink_rehearsal_p186_20261216_154500Z` still exists on production. Its ownership/lifecycle is not documented.
9. **Untracked reports:** All phase reports are untracked in Git. They will not travel with a Git-based deploy/archive.
10. **Old roadmap items (P2/P3/P4):** Representatives app has zero Sharaf integration. Reviewer queue UI, media inquiry responses, student/school role separation, and demo-data cleanup remain open per `SHARAF_CURRENT_STATE.md` and `SHARAF_IMPLEMENTATION_ROADMAP.md`. These are outside the workgroup P1 scope.

---

## 11. Contradictions and Missing Historical Evidence

1. **Repository layout mismatch:** Handover describes four separate repos (`parlink`, `parlink_backend`, `admin`, `representatives`). Reality: one monorepo at `C:\Parlink` with `parlink`, `parlink_web`, `representatives`, `representatives_web`, `xampp/htdocs/parlink_backend`, `xampp/htdocs/admin`.
2. **P1.8.6 already done:** Handover says P1.8.6 is the next task. A P1.8.6 report and rehearsal DB already exist. The actual next step is not "start P1.8.6"; it is to decide on fixing the P1.8.6 test defects and/or preparing an authorized production migration phase.
3. **Test counts differ between reports:** P1.7 report says P1.7 integration 17/17; P1.7.1 and later reports say 22/22. The 22/22 figure is the latest and matches the handover. Not re-run this session.
4. **P1.8.5 preflight user count:** P1.8.4 reported `sharaf_users` = 29; P1.8.5 and live checks report 32 (live traffic between 16:52 and 17:05). Consistent with live writes, but the backup snapshot has 32.
5. **Controller casing history:** P1.8.1/P1.8.2 mention `api/Sharaf/` while current git tracks lowercase `api/sharaf/`. On this Windows checkout only lowercase `api/sharaf/` exists. `SharafP0SecurityTest.php` still references uppercase `api/Sharaf/`, which breaks on Linux.
6. **Not independently re-verified in this session:** Automated test suites (P0, P1.1–P1.7, Admin 8/8, Flutter 5/5 and 50/50), APK build, local HTTP smoke tests, and the full P1.8.6 test run. These rest on historical reports and committed test files.

---

## 12. Exact Current Development Position

- Implementation of P1.1–P1.7.1 workgroup management is committed on `master` at `53fe88e` and present in the working tree.
- Production is still on the pre-P1 schema and untouched.
- A verified full backup and a verified isolated restore exist on production.
- P1.8.6 rehearsal has already run against a separate clone of the verified restore. The rehearsal schema matches the intended P1.1–P1.4 design. Three test-fixture portability/strict-mode defects remain open in the test scripts.
- No production migration or deployment has been authorized or performed.
- Phase boundary: **context restored; stop.**

---

## 13. Recommended Next Action

1. Fix the three test-script defects from P1.8.6 (Windows path hardcoding in `SharafP11FoundationTest.php`, `api/Sharaf/` casing in `SharafP0SecurityTest.php`, and missing NOT NULL columns in `SharafP17IntegrationTest.php` INSERT) in a small, dedicated change, then re-run the full backend regression suite on a MySQL 8 / Linux-compatible environment.
2. Re-run the P1.1/P1.7/P0 tests against the rehearsal database, confirm all pass, and record exact counts.
3. Prepare a separate, explicitly authorized production migration plan: fresh pre-migration backup, read-only preflight checks, maintenance window, migration order P1.1 -> P1.2 -> P1.3 -> P1.4, post-migration verification, rollback via backup.
4. Do not migrate `parlink` production or deploy backend/admin/Flutter until the operator explicitly authorizes that phase.

---

*End of report.*
