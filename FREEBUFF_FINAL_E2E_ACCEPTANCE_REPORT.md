# Parlink — Final E2E Acceptance Report

**Date:** 2026-12-19
**Mode:** Real HTTP against a running PHP server (`php -S 127.0.0.1:8899` with the real `index.php` router and bootstrap) and a real MySQL 8.0.46 database (`parlink_http_rem_20261219_105641Z`, fresh clone of verified backup + P1.1–P1.4 migrations). No mocks, no fake repositories, no direct service calls in the suite. Production was tested only with read-only/non-mutating probes.

**Suite:** `ops/http_e2e.php` — result **52 passed, 0 failed**, exit 0.
**Artifacts:** production fresh backup, staging config generated from production config with DB name replaced (mode 600, later deleted), test DB dropped after evidence capture, `/tmp` artifacts removed.

---

## 1. Scenarios Covered and Results

| Scenario | Coverage in real HTTP suite | Result |
|---|---|---|
| S01 User login/identity | Authentication boundary exercised through real JWT middleware on every protected endpoint; anonymous calls return 401; valid tokens resolve `sharaf_users` and role gates (H03, H21–H23, H26d, H20c). Actual login UI not browser-automated (see limitations). | PASS (API/auth layer) |
| S02 Workgroup discovery | H01 public list (active only, contains test workgroup), H02 detail 200, H02b missing 404, H18b archived hidden | PASS |
| S03 Application submission | H03 anonymous 401; H04 apply 201 + DB pending row; H05 duplicate 409; H06 my applications contains own app | PASS |
| S04 Lead approval | H07 outsider detail denied 403/404; H08 non-manager list 403; H09 lead approve 200 + active membership created; H09c repeat approve 409 | PASS |
| S05 Invitation creation | H10 lead create 201; H10b duplicate 409; H10c member create 403 | PASS |
| S06 Invitation acceptance | H11 target my invitations; H12 accept 200; H13 repeat 409; H12b/H13b single membership & status accepted; H24 expired legacy 410; H25 legacy accept 200/duplicate 409/+10 once; H30 concurrent accept one 200/one 409/single membership | PASS |
| S07 Member role change | H14 role reviewer 200; H14b membership role updated and global `sharaf_users.role_id` unchanged; H14c assign `lead` via role change 422 | PASS |
| S08 Leadership transfer | H15 transfer 200; H15b `lead_user_id` and single active lead updated; old lead management access revoked (P1.7 suite also covers 403 after transfer) | PASS |
| S09 Suspension/restoration | H16 suspend 200 + DB suspended; H17 restore 200; H17b owner/self suspend blocked | PASS |
| S10 Archive/reactivation | H18 archive 200; H18b hidden from public list; H18c apply to archived 422; H19 reactivate 200 | PASS |
| S11 Activity history | H20 activity 200 contains invitation_accepted, leadership_transferred, workgroup_archived; H20b outsider 403; H20c anonymous 401 | PASS |
| S12 Admin workgroup management | Production: `/admin/` 200, module JS 200, index wiring present; Admin JS tests 9/9 incl. stats rendering. Staging API: manager endpoints, stats endpoint H26–H26d, virtual admin policy (invite 422, stats allowed) verified on disposable DB. No browser automation of Admin SPA. | PASS (served + API + unit); browser UI not automated |
| S13 Security negatives | H21/H22 `workgroup_lead` global list/role 403 + DB unchanged (also verified on production); H23/H23b auth negatives; H26b outsider stats 403; H31 non-member members 403; H28 no SQL leak; H20b/H20c; owner protections | PASS |

Additional endpoint/feature tests executed in the same suite:
- H26/H26b/H26c/H26d stats endpoint (lead 200 expected keys, non-manager 403, missing 404, anonymous 401).
- H30 concurrent invitation acceptance (two simultaneous HTTP POSTs): exactly one 200 and one 409, one active membership row.
- H24/H25 legacy invitation expiry/duplicate/points (SEC-02) over real HTTP.

## 2. What Was Not Executed

- Browser-driven click-through of Flutter web/mobile UI and Admin SPA was not automated in this environment. Verified instead by: real backend HTTP flows, Admin module tests (9/9, jsdom/DOM logic), Flutter widget/unit tests (55/55), and live serving of Admin assets.
- Real device installation of the rebuilt Android APK and push/notification flows.
- Production state-changing E2E (intentionally excluded; only non-mutating reads and 403/401 checks).

## 3. Production vs Isolated Testing

| Test type | Environment | Evidence |
|---|---|---|
| Mutating flows (apply, approve, invite, accept, role change, transfer, suspend, archive, legacy respond) | Isolated MySQL 8 DB + real PHP server | 52/52 HTTP assertions with DB checks |
| Schema migration | Rehearsal DB then production backup + gated migration | 138 tables, 13/13 invariants on production |
| Production reads | Live HTTPS | 200 on public routes, 401 on protected, admin assets 200 |
| Production authz negatives | Live HTTPS with real `workgroup_lead` token, non-mutating | 403 on admin users, role change, and stats; DB role unchanged |

## 4. Evidence Summary

- Suite output: `Summary: 52 passed, 0 failed. DB=parlink_http_rem_20261219_105641Z` (exit 0).
- Backend suites on disposable MySQL 8.0.46: P0 16/16, P1.1 11/11, P1.2 9/9, P1.3 6/6, P1.4 7/7, P1.7 22/22 (71/71).
- Production invariants: 13/13.
- Legacy collaboration suite: 9/9 after aligning duplicate-accept expectation to 409.
- Production smoke after cleanup: workgroups 200, workgroup detail 200, stats unauth 401, issues 200, admin 200, module JS 200.
