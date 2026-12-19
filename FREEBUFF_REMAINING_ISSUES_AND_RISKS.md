# Parlink — Independent Remaining Issues and Risks

**Audit date:** 2026-12-18
**Source:** Read-only audit of local repository at `53fe88e`, live production server via SSH, and documentation review.

Severity legend: **Blocker** = prevents production readiness; **High** = serious risk; **Medium** = should fix before/soon after release; **Low** = hygiene/process.

---

## 1. Blockers (Must Resolve Before Production)

| # | Issue | Evidence | Impact | Recommended action |
|---|---|---|---|---|
| B1 | P1 Sharaf workgroup release is not deployed | Production: no `SharafWorkgroupsController.php`, no `SharafWorkgroup*Service.php`, no P1 migration files, no `admin/js/modules/sharaf-workgroups.js`; live `GET /api/sharaf/workgroups` = 404; admin module = 404 | The entire reported workgroup feature is unavailable to users | Authorize and execute a coordinated release: fresh verified backup → migrations P1.1–P1.4 → backend files → admin module → Flutter build → post-deploy smoke checks |
| B2 | Production still has unfixed global-role escalation for `workgroup_lead` | Prod `/var/www/parlinkapp/parlink_backend/api/sharaf/SharafProfileController.php:92-140` has pre-fix role check; local fix in `d7c9950` not deployed | A `workgroup_lead` can search all Sharaf users and change any user's global role | Deploy hardened `SharafProfileController.php`, `SharafInvitationsController.php`, `SharafInvitationService.php`, `SharafInvitation.php` from `d7c9950`/HEAD urgently; verify live 403 for non-admin |
| B3 | Production invitation acceptance lacks validation | Prod `SharafInvitationService.php` dated 2026-11-25; `expires_at` count = 0; fix in `d7c9950` not deployed | Expired/closed invitations can be accepted; role/issue/workgroup checks missing; transaction locking absent; error messages exposed | Deploy hardened service with B2 |
| B4 | Production DB lacks P1 workgroup tables | Prod `parlink` = 134 tables, 0 of 4 P1 tables; `sharaf_workgroups` pre-P1 columns | P1 code cannot work even if files were copied | Run idempotent migrations in order after fresh backup; verify 138 tables and constraints |
| B5 | No genuine E2E acceptance evidence | `SharafP17IntegrationTest.php` calls services directly; Admin tests mock fetch; Flutter tests fake repositories; manual checklist has no recorded results | Cross-layer regressions are undetected; completion claim is unsupported | Run scripted E2E acceptance on staging or controlled production accounts, recording steps and evidence |
| B6 | No fresh pre-migration backup and no rollback automation | Only backup is 2026-12-16 17:05 local; no backup cron; DDL auto-commits; rollback requires restore | If deployment breaks production, recent writes are lost and recovery is manual | Take fresh verified backup immediately before deployment; document and test rollback procedure |

---

## 2. High-Risk Issues

| # | Issue | Evidence | Recommended action |
|---|---|---|---|
| H1 | Runtime DB account has DDL privileges | `GRANT ALL PRIVILEGES ON parlink.* TO parlink_user@localhost` | Split migration/runtime users; runtime user read/write only |
| H2 | Test evidence is not reproducible from Git HEAD | 5 tracked files are modified (3 test files, 2 admin files) and uncommitted; 70/70 MySQL 8 result used those modified files | Commit the test fixes and admin changes (or revert unreported admin change), then re-run suites from a clean tree |
| H3 | Uncommitted Admin code calls missing backend endpoint | Working copy `sharaf-workgroups.js` calls `/api/sharaf/workgroups/{id}/stats`; no route/controller method in backend; test mocks it and passes | Either implement the `/stats` endpoint with authorization or remove the panel/test; do not deploy half-wired UI |
| H4 | Workspace secrets exposure | Plaintext AI key in `config.local.php`; `deploy-tooling/env.prod` has tokens and is not ignored; untracked `deploy-tooling/` | Rotate keys, move secrets out of repo, add `deploy-tooling/` to `.gitignore`, verify `git ls-files` has no secrets |
| H5 | Representatives app has no Sharaf integration | 0 matches in `representatives/lib` and `representatives_web/lib`; `/reps` build dated 2026-09-22 | Decide and scope the MP-facing workflow; otherwise record as explicitly out of scope for release |
| H6 | `parlink_web` has no Sharaf integration | 0 matches in `parlink_web/lib` | Decide whether web is in scope; web users cannot access workgroups |
| H7 | Workgroup notifications not implemented | 0 notification references in workgroup services/controller | Implement or explicitly defer; users receive no notification of invitations, approvals, role changes |

---

## 3. Medium Issues

| # | Issue | Evidence | Recommended action |
|---|---|---|---|
| M1 | Production-data clones left on production host | `parlink_restore_p185_*` and `parlink_rehearsal_p186_*` databases exist | Drop or archive; document retention and access |
| M2 | Admin without Sharaf profile cannot create invitations | `SharafWorkgroupInvitationService::createInvitation` returns 422 when virtual admin `id <= 0`; FK `inviter_user_id` | Documented limitation; either allow Admin to invite via a designated system inviter or link admin accounts to `sharaf_users` |
| M3 | Admin test suite mocks backend contract | `tests/sharaf_workgroups.test.mjs` uses mocked fetch; passes for nonexistent `/stats` | Add contract/integration tests or backend-level smoke tests |
| M4 | Flutter analyze reports 76 issues | Deprecated `material.dart` infos + 4 `override_on_non_overriding_member` warnings in test doubles | Fix warnings and track deprecations; record real exit codes in reports |
| M5 | All phase reports are untracked; requested `WORCA_*` files absent | 28 untracked entries; no `WORCA_*` files exist | Commit or archive reports; provide the requested master state/acceptance documents or correct the handover naming |
| M6 | Legacy collaboration acceptance tests fail by design drift | `test_sharaf_collaborations_end_to_end.php` expects idempotent 200; P1.1 returns 409 | Update legacy test expectations or document API change; verify legacy issue-level collaborations still work after deployment |
| M7 | Rehearsal DB cleanup ownership undocumented | `parlink_rehearsal_p186_20261216_154500Z` still present | Assign owner and cleanup date |
| M8 | Handover document factual contradictions | Claimed no tracked modifications (5 present); claimed four separate repos (single monorepo); referenced P1.8.6 as next step after it was already executed | Correct handover documentation; verify claims against Git/live state before publishing |

---

## 4. Known Limitations Re-Checked

| Limitation | Current status |
|---|---|
| Workgroup notifications | **Still not implemented.** No notification calls in workgroup services/controller. |
| Admin accounts without a Sharaf profile | **Still limited.** Virtual admin works for management and activity reads, but `createInvitation` returns `422`. |
| Runtime vs migration DB privileges | **Still not separated.** `parlink_user@localhost` has `ALL PRIVILEGES` on `parlink.*`. |
| Production backup and restore readiness | **Partial.** One verified manual backup + isolated restore + rehearsal DB exist. No automated schedule, backup is 2 days old, no rollback test after P1 DDL. |
| Migration rollback limitations | **Unchanged.** DDL auto-commits; P1.2 drops a unique key and adds virtual columns; rollback requires restoring pre-migration backup. No tested rollback. |
| Legacy issue-level collaboration compatibility | **Present in production (old code), unproven under P1.** Local P1 code leaves `sharaf_collaborations`/`sharaf_invitations` untouched, but legacy E2E test conflicts (409 vs idempotent) are unresolved. |
| Incomplete modules discovered | `parlink_web` and `representatives` have zero Sharaf integration; `SharafSchoolMissionScreen` remains orphaned per `SHARAF_CURRENT_STATE.md`; reviewer queue UI absent; media inquiry responses one-way; demo-data cleanup outstanding. These were documented earlier and remain unresolved. |

---

## 5. Risks Accepted If Released As-Is

1. Users cannot access the new workgroup feature on production at all.
2. A live privilege-escalation path remains for the `workgroup_lead` role.
3. Expired/invalid invitations can be accepted.
4. Any serious bug in deployment cannot be rolled back without data loss since 2026-12-16 13:34 UTC.
5. Secrets in the local workspace can leak or be committed.
6. Cross-platform inconsistency (mobile vs web vs representatives).

---

## 6. Recommended Priority Order

1. Deploy the P1.1 security fixes to production immediately after a fresh verified backup.
2. Complete the P1 release: migrations → backend → admin → Flutter build; verify live endpoints and schema.
3. Fix or remove uncommitted Admin `/stats` code; commit test fixes and reconcile Git working tree.
4. Run real E2E acceptance for each role and record evidence.
5. Establish automated verified backups and least-privilege DB accounts.
6. Rotate/relocate secrets; harden `.gitignore`.
7. Clean up production clone databases; document lifecycle.
8. Close or explicitly defer remaining scope: notifications, representatives, `parlink_web`, admin-invitation limitation.
9. Update and commit all handover/audit documentation with evidence-based status.

---

*No application code, configuration, database, or Git state was modified to produce this report.*
