# Parlink — Independent Final Project Audit

**Audit date:** 2026-12-18
**Auditor:** Freebuff (independent, read-only audit)
**Workspace:** `C:\Parlink`
**Production host inspected via existing SSH:** `parlinkapp.ir` (`srv5856293126`)
**Changes made during audit:** None to application source, configuration, production database, or Git. Only the six `FREEBUFF_*.md` audit reports were created in the project root.

---

## 1. Final Classification

# NOT PRODUCTION READY

Reasons, each independently verified:

1. **The entire P1 Sharaf workgroup release is not deployed to production.**
   Production has no `SharafWorkgroupsController.php`, no `SharafWorkgroup*Service.php`, no P1 migration files, and no `admin/js/modules/sharaf-workgroups.js`.
   Live requests to `GET https://parlinkapp.ir/parlink_backend/api/sharaf/workgroups` and `/workgroups/applications/my` return **HTTP 404**.
   The production database has **134 tables** and **0 of 4** new P1 workgroup tables.
2. **Two P1.1 security remediations are also not deployed to production.**
   The deployed `SharafProfileController.php` still allows `workgroup_lead` to list all Sharaf users and change any user's global role. The deployed `SharafInvitationService.php` has no invitation status/expiry/target-role validation. Both defects were fixed in local commit `d7c9950`, but production timestamps predate that commit.
3. **No genuine end-to-end (UI → HTTP → DB → UI) acceptance testing exists.**
   The "E2E" backend test calls service classes directly without HTTP; Admin tests mock `fetch`; Flutter tests use fake repositories. No evidence of a real user journey was found.
4. **No automated production backup schedule and no rollback path.**
   Only one manual backup exists (2026-12-16). No backup cron job exists. DDL migrations auto-commit and rollback requires a full restore.

**Secondary observations**
- Production code corresponds roughly to commit `529a435` (2026-12-16 15:03), about 7 commits behind local HEAD `53fe88e`.
- Local code for P1.1–P1.7.1 is committed and largely coherent, but it is not operational in production.
- The audit request listed `WORCA_*.md` documents. **None of those files exist.** The existing documentation uses the `SHARAF_*` prefix.

---

## 2. Actual Project State (Independently Verified)

### 2.1 Git state
| Item | Verified value |
|---|---|
| Repository | Single monorepo `C:\Parlink`, branch `master` |
| HEAD | `53fe88e` — `fix(sharaf): track workgroup controller for deployment` (2026-12-16 16:45:58 +0330) |
| Tracked modified files | **5** (not zero): `admin/js/modules/sharaf-workgroups.js`, `admin/tests/sharaf_workgroups.test.mjs`, `tests/SharafP0SecurityTest.php`, `tests/SharafP11FoundationTest.php`, `tests/SharafP17IntegrationTest.php` |
| Untracked entries | 28 (23+ `SHARAF_*.md` reports, `deploy-tooling/`, 3 `.docx` files, `مشترک.docx`, `پارلینک.docx`) |
| Remote | None configured |
| Separate `.git` inside app folders | None |

**Contradiction:** `SHARAF_PROJECT_HANDOVER_AND_CURRENT_STATE_REPORT.md` claims "Tracked files modified: None". This is false at audit time; 5 tracked files are modified. Three are the P1.8.6.1 test fixes. Two Admin files contain an **unreported** change that adds a `/stats` panel calling an endpoint that does not exist in the backend.

### 2.2 Project directories
| Path | Contents | Notes |
|---|---|---|
| `parlink/` | Flutter mobile app (Citizen/Sharaf), includes Sharaf workgroup UI | Production mobile build not observable via SSH |
| `parlink_web/` | Flutter web project | **0 references to Sharaf** |
| `representatives/` | Flutter representatives app | **0 references to Sharaf/workgroup** |
| `representatives_web/` | Representatives web shell | **0 Sharaf references** |
| `xampp/htdocs/parlink_backend/` | PHP 8 API, services, models, migrations, tests | Local |
| `xampp/htdocs/admin/` | Vanilla JS Admin SPA | Local |
| `deploy-tooling/` | Untracked deployment scripts, `env.prod`, tarball | Not in `.gitignore` |
| `tools/` | Operational scripts and assets | Not in P1 scope |

### 2.3 Documentation present vs requested
Requested `WORCA_*` files that **do not exist**:
- `WORCA_PROJECT_MASTER_STATE.md`
- `WORCA_FEATURE_COMPLETION_MATRIX.md`
- `WORCA_EXECUTION_LOG.md`
- `WORCA_PRODUCTION_DEPLOYMENT_LOG.md`
- `WORCA_FINAL_COMPLETION_REPORT.md`
- `WORCA_FINAL_E2E_ACCEPTANCE_REPORT.md`
- `WORCA_FINAL_ACCEPTANCE_REPORT.md`

Equivalent documents that do exist: `SHARAF_PROJECT_HANDOVER_AND_CURRENT_STATE_REPORT.md`, `SHARAF_P1_8_*` reports (including `SHARAF_P1_8_6_1_*`), `SHARAF_P1_7_*`, `SHARAF_CURRENT_STATE.md`, `SHARAF_IMPLEMENTATION_ROADMAP.md`, and earlier P0/P1 reports. All `SHARAF_*.md` files are untracked in Git.

### 2.4 Production state (verified live)
| Check | Observed |
|---|---|
| MySQL | `8.0.46-0ubuntu0.24.04.6` |
| DBs | `parlink`, `parlink_restore_p185_20261216_133435Z`, `parlink_rehearsal_p186_20261216_154500Z`, `parlinkapp_wp` |
| `parlink` tables | 134 (0 P1 workgroup tables) |
| `sharaf_workgroups` columns | `id, issue_id, name_fa, lead_name, target_role, status, created_at` (pre-P1) |
| `sharaf_workgroups` rows | 7 |
| `sharaf_users` / `sharaf_roles` / `sharaf_issues` | 32 / 16 / 4 |
| Deployed `index.php` | 2026-12-16 14:54, 97,069 bytes; lacks the 28 workgroup routes |
| Deployed `api/sharaf/` | 13 files; **no `SharafWorkgroupsController.php`** |
| Deployed `services/` | **no `SharafWorkgroup*Service.php`** |
| Deployed admin module | **no `sharaf-workgroups.js`**; `admin/index.html` and `js/app.js` have 0 references |
| Live API | `GET /api/sharaf/workgroups` → 404; `/applications/my` → 404; `/api/sharaf/issues` → 200 |
| Config | `env=production`, `debug=false`, JWT secret set, CORS restricted to `parlinkapp.ir` origins |
| Backup | `/var/backups/parlinkapp/parlink_full_p185_20261216_133435Z.sql.gz`, SHA-256 matches `917705fe...2411` |
| Restore DB | 134 tables, 7 workgroups |
| Rehearsal DB | 138 tables, includes all 4 new P1 tables + `sharaf_workgroups` |

---

## 3. Verification Matrix (Summary)

Full detail is in `FREEBUFF_FEATURE_VERIFICATION_MATRIX.md`.

| Claim | Reported status | Independent status | Evidence | Findings |
|---|---|---|---|---|
| P1.1–P1.7.1 workgroup backend implemented | Completed | **Partially verified** | Controller, 3 services, routes (28) exist in local Git at HEAD; PHP lint 318/318 | Not deployed; backend DB test suites not re-run |
| Flutter workgroup integration | Completed | **Partially verified** | Screens + cubit + API client present; `flutter test` 55 passed | Tests use fakes; only local; `parlink_web` has 0 Sharaf refs |
| Admin workgroup integration | Completed | **Partially verified** | Module tracked at `d7860b3`; node test 9/9 passed | Not deployed; working copy adds `/stats` call with no backend route |
| Representatives integration | Not in P1 scope | **Failed / absent** | 0 matches in `representatives/lib` and `representatives_web/lib` | MP-side Sharaf flows remain disconnected |
| P1.1–P1.4 migrations | Rehearsed and ready | **Partially verified** | Migration files exist; rehearsal DB has 138 tables | Not applied to `parlink`; no rollback except backup restore |
| Production deployment | Not executed (per reports) | **Failed** | Prod backend lacks controller/services/routes; admin module 404; 0 P1 tables | Completion claim is false for production |
| Automated backend tests | 70/70 on MySQL 8.0.46 | **Not verified** | Report only; I did not create a disposable DB | Mutating tests not re-run in this read-only audit |
| Admin JS tests | 8/8 (report); 9/9 now | **Verified locally** | `node --test` exit 0, 9/9 | 9th test is uncommitted and mocks a non-existent `/stats` endpoint |
| Flutter tests / analyze | 5/5 + 50/50, analyze clean | **Verified tests; analyze has issues** | `flutter test` 55/55 passed | `flutter analyze` reported 76 issues (deprecation infos + override warnings) |
| PHP syntax | 0 errors | **Verified** | `php -l` over 318 files: 0 failures | — |
| E2E acceptance | Completed ("E2E validation") | **Failed / not genuine** | P1.7 test calls service methods directly; admin mocks `fetch`; Flutter fakes | No HTTP+UI+DB evidence; manual checklist has no execution evidence |
| Security remediation | Completed (P0, P1.1) | **Failed in production** | Prod `SharafProfileController.php:92-140` and `SharafInvitationService.php` predate `d7c9950` | Live privilege-escalation and invitation-validation defects |
| Backup / restore | Verified | **Partially verified** | Backup hash, restore DB (134), rehearsal DB (138) observed live | Backup is from Dec 16, no scheduled backup cron, no rollback automation |
| Documentation | Complete | **Partially verified** | `SHARAF_*` reports exist | All `WORCA_*` requested files absent; reports untracked |
| Production config | Hardened | **Verified** | `production`, `debug=false`, JWT secret set, restricted CORS | — |
| Known limitation: admin without Sharaf profile | Documented | **Verified in code** | `SharafInvitationService::createInvitation` returns 422 for virtual admin | Local code only; not deployed |
| Known limitation: DB privilege separation | Open | **Verified** | `parlink_user@localhost` has `ALL PRIVILEGES ON parlink.*` | Runtime and DDL privileges not separated |
| Known limitation: workgroup notifications | Not implemented | **Verified absent** | 0 notification references in workgroup services/controller | Not implemented, as reported |
| Known limitation: legacy collaboration tests | Pre-existing failures | **Partially verified** | Failure noted in P1.8.6.1; legacy acceptance test expects idempotent 200 while P1.1 returns 409 | Not re-run; legacy prod code untouched |

---

## 4. Feature Inventory (Summary)

Discovered 36 features/items in scope. Full inventory with entry points, auth, authorization, tests, and deployment status is in `FREEBUFF_FEATURE_VERIFICATION_MATRIX.md`.

| Group | Count |
|---|---|
| Workgroup API endpoints (28 routes in `index.php:1386-1417`) | 28 |
| Flutter workgroup UI (workgroups list + detail/manage/activity/invitations) | 1 |
| Admin workgroup UI module | 1 |
| P1.1–P1.4 migrations | 1 |
| Admin `/stats` panel (uncommitted) | 1 |
| Flutter Web (`parlink_web`) Sharaf integration | 1 |
| Representatives Sharaf integration | 1 |
| Workgroup notifications | 1 |
| Verified backup / recovery documentation | 1 |

**Tally**
- Discovered: **36**
- Fully independently verified end-to-end in production: **0**
- Partially verified (local code and/or local tests exist; production missing or not testable): **29**
- Failed: **5** (production deployment, `/stats` panel, `parlink_web`, representatives, notifications)
- Not tested: **2** (live E2E journeys; backend regression/MySQL 8 suites not re-executed)

---

## 5. Backend and Database Findings

Verified in local source:
- 28 workgroup routes exist in `xampp/htdocs/parlink_backend/index.php:1386-1417`, each guarded by `SharafAuthMiddleware` except the two public reads (`GET /workgroups`, `GET /workgroups/{id}`).
- Services use prepared statements. The only dynamic SQL is a whitelisted column list in `SharafWorkgroupManagementService::updateWorkgroup()` line 102 and clamped integer `LIMIT/OFFSET` values. No SQL injection found in P1 code.
- Role separation is implemented in local code: global roles (`sharaf_users.role_id`), workgroup roles (`sharaf_workgroup_members.role`), leadership (`sharaf_workgroups.lead_user_id`), membership state, and activity log are distinct.
- Member management calls `assertCanManage` (lead or global admin roles). Virtual admin actor (`id=0`, `is_admin_panel_actor=true`) is constructed only for active DB users with `role='admin'` and a JWT `type='access'`.
- Invariants are enforced by DB unique keys added in P1.2/P1.4: `uk_sharaf_wg_active_member`, `uk_sharaf_wg_single_active_lead`, `uk_sharaf_wg_pending_app`, `uk_sharaf_wg_pending_inv`.
- Legacy issue-level collaboration code (`sharaf_collaborations`, `sharaf_invitations`) is untouched in local code.

Not verified:
- The six backend test suites and the 13 DB invariant checks were not re-run because they mutate a database; no disposable DB was created in this read-only audit.
- Production schema is pre-P1 and could not be tested against P1 code.

---

## 6. Security Summary

Full details, file/line references and remediation are in `FREEBUFF_SECURITY_AUDIT_REPORT.md`.

| Severity | Count | Key items |
|---|---|---|
| CRITICAL | 0 | — |
| HIGH | 2 | Live production privilege escalation via `SharafProfileController` (`workgroup_lead` can list users and set global roles); live production invitation acceptance lacks status/expiry/role/locking validation |
| MEDIUM | 3 | Runtime DB user has ALL PRIVILEGES; plaintext API key in ignored local config and an un-ignored `deploy-tooling/` containing tokens; production replication DBs hold copies of production data with no documented lifecycle |
| LOW | 2 | JWT secret fallback `parlink-secret` in middleware if production config key is missing; no automated backup cron / backup freshness |
| INFORMATIONAL | 1 | Prior P0.3 gate notes issuer revocation of the legacy AI credential was never formally confirmed |

---

## 7. Performance and Reliability (Inspection Only)

Theoretical concerns observed by inspection, not measured under load:
- `SharafWorkgroupApplicationService::listWorkgroups()` runs 2 extra queries per workgroup for a logged-in user (`my_membership_status`, `my_application_status`). With 7 current workgroups this is small, but it is an N+1 pattern.
- `SharafWorkgroupManagementService::getWorkgroupDetail()` uses a correlated subquery for member count; fine at current scale, indexed by `idx_wg_mem_wg`.
- Activity log reads run a `COUNT(*)` plus a paged select; acceptable with `(workgroup_id, created_at)` index.
- No rate limiting was observed on public workgroup reads or application submission in the P1 routes.
- No live latency or concurrency measurement was performed; single-process tests do not prove multi-client concurrency.

---

## 8. E2E Acceptance Review

Evidence inspected:
- `SharafP17IntegrationTest.php` instantiates services directly (`$appSvc->submitApplication(...)`, `$mgmtSvc->transferLeadership(...)`) and uses `PDO`/`Database::connection`. It does not issue HTTP requests and does not exercise the router or middleware chain.
- `admin/tests/sharaf_workgroups.test.mjs` mocks `global.fetch`.
- Flutter workgroup tests use `MockClient` / `Fake` repositories.
- The P1.7 report's "Manual Verification Checklist" describes steps but records no observed results, IDs, timestamps or screenshots.

**Conclusion:** E2E acceptance is **incomplete / not genuinely performed**. No journey for anonymous visitor, member, reviewer, lead, representative, admin, network secretary, or coordinator was verified across UI → HTTP → DB → UI. The representatives app has no Sharaf UI at all.

---

## 9. Overall Completion Estimate

**Methodology:** weighted coverage of the audited P1 Sharaf workgroup scope plus deployment/operational readiness. Weights: backend implementation 25%, database migration readiness 10%, client integration (Flutter + Admin) 20%, security remediation 15%, automated tests 10%, production deployment 15%, E2E acceptance 5%.

| Area | Weight | Score | Weighted |
|---|---|---|---|
| Backend implementation (local, committed) | 25% | 95% | 23.8% |
| DB migration readiness (rehearsed on MySQL 8, not applied) | 10% | 80% | 8.0% |
| Client integration (Flutter yes, Admin local yes, Web/Reps no) | 20% | 60% | 12.0% |
| Security remediation (local P0/P1 fixes, prod not deployed) | 15% | 60% | 9.0% |
| Automated tests (local suites pass, E2E missing, not re-run backend) | 10% | 65% | 6.5% |
| Production deployment | 15% | 0% | 0% |
| E2E acceptance | 5% | 0% | 0% |
| **Total** | **100%** | | **≈ 59%** |

**Estimate: approximately 59% of the audited P1 Sharaf scope is complete in practice**, against a local implementation that is much closer to complete. Production delivery is the largest gap.

---

## 10. Most Important Remaining Blockers

1. Production does not serve any P1 workgroup functionality (404).
2. Production still contains the unfixed `SharafProfileController` global-role escalation path and unvalidated invitation acceptance.
3. No genuine end-to-end acceptance evidence.
4. No scheduled production backups and no tested rollback for P1 DDL.
5. Database privilege separation is absent (`parlink_user` has DDL rights).
6. Representatives app and `parlink_web` have no Sharaf integration.
7. Working tree contains uncommitted, unreported Admin `/stats` code that calls a missing endpoint.
8. All phase reports are untracked; requested `WORCA_*` documents do not exist.
9. Secrets handling in the local workspace (`config.local.php`, un-ignored `deploy-tooling/`).
10. Known limitation unchanged: admin accounts without a `sharaf_users` row cannot create invitations (422).

---

## 11. Recommended Next Actions (Priority Order)

1. **Decide on deployment authorization and execute a controlled release** of backend, admin module, migrations P1.1–P1.4, and Flutter build, using a fresh verified backup in a maintenance window.
2. **Deploy the P1.1 security fixes first** (or together) and verify live that `workgroup_lead` receives 403 on `/api/sharaf/admin/users/role` and user listing.
3. **Remove or implement the `/stats` endpoint** and reconcile the uncommitted Admin changes, admin test, and working tree with Git.
4. **Run a real E2E acceptance pass** against a staging environment or controlled production accounts, with recorded evidence for each role.
5. **Create an automated, verified database backup schedule** and document/test restore and rollback.
6. **Separate runtime and migration DB privileges** (least-privilege runtime user without DDL).
7. **Remove or rotate the plaintext API key** in local `config.local.php`; add `deploy-tooling/` to `.gitignore` or relocate secrets; confirm the issuer revoked the legacy AI credential.
8. **Clean up production replication DBs** (`parlink_restore_*`, `parlink_rehearsal_*`) or document retention/access.
9. **Decide scope** for representatives, `parlink_web`, and workgroup notifications.
10. **Commit/retire the audit and phase documents** into the repository so deployment artifacts and decision history travel with the code.

---

*See the companion reports: `FREEBUFF_FEATURE_VERIFICATION_MATRIX.md`, `FREEBUFF_SECURITY_AUDIT_REPORT.md`, `FREEBUFF_PRODUCTION_DEPLOYMENT_VERIFICATION.md`, `FREEBUFF_TEST_VERIFICATION_REPORT.md`, `FREEBUFF_REMAINING_ISSUES_AND_RISKS.md`.*
