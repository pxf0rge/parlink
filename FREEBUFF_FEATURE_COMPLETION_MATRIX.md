# Parlink — Feature Completion Matrix (Post-Remediation)

**Date:** 2026-12-19
**Source of truth:** production `parlink` schema, deployed files, live probes, executed tests, and E2E evidence.
**Status legend:** NOT STARTED / IN PROGRESS / BLOCKED / IMPLEMENTED / TESTED / DEPLOYED / PRODUCTION VERIFIED / COMPLETED. "COMPLETED" = implemented + tested + deployed + production verified where applicable.

---

## 1. Workgroup API Endpoints (F01–F28 + F37 stats)

All exist in `index.php` (route lines 1386–1418 local/production) and are deployed. Public reads: `GET /workgroups`, `GET /workgroups/{id}`. All others require `SharafAuthMiddleware` JWT. Verified by real HTTP suite H01–H31 on disposable MySQL 8 DB and production read-only probes.

| # | Feature / Endpoint | Auth | Production | Status |
|---|---|---|---|---|
| F01 | `GET /api/sharaf/workgroups` | public | 200, 7 workgroups | PRODUCTION VERIFIED |
| F02 | `GET /api/sharaf/workgroups/{id}` | public | 200 | PRODUCTION VERIFIED |
| F03 | `POST .../{id}/apply` | auth | live (401 unauth) | PRODUCTION VERIFIED (routing/auth); workflow TESTED in HTTP/DB |
| F04 | `GET .../applications/my` | auth | 401 unauth | DEPLOYED + HTTP TESTED |
| F05 | `GET .../applications/{id}` | auth | deployed | HTTP TESTED (`id`) |
| F06 | `POST .../applications/{id}/cancel` | auth | deployed | DEPLOYED; service covered by P1.2 suite 9/9 |
| F07 | `GET .../{id}/applications` | lead/global admin | deployed | HTTP TESTED (403 for non-manager) |
| F08 | `POST .../applications/{id}/approve` | lead/global admin | deployed | HTTP TESTED + DB verified |
| F09 | `POST .../applications/{id}/reject` | lead/global admin | deployed | DEPLOYED; P1.2 suite covers reject |
| F10 | `PUT .../{id}` | lead/global admin | deployed | DEPLOYED; P1.4 suite covers update |
| F11 | `POST .../{id}/archive` | lead/global admin | deployed | HTTP TESTED + DB verified |
| F12 | `POST .../{id}/reactivate` | lead/global admin | deployed | HTTP TESTED |
| F13 | `GET .../{id}/members` | member/manager | deployed | HTTP TESTED (member 200, non-member 403) |
| F14 | `GET .../{id}/members/{user_id}` | member/manager | deployed | DEPLOYED; P1.4 suite |
| F15 | `PUT .../members/{uid}/role` | lead/global admin | deployed | HTTP TESTED; global role unchanged verified |
| F16 | `POST .../members/{uid}/suspend` | lead/global admin | deployed | HTTP TESTED + DB verified |
| F17 | `POST .../members/{uid}/restore` | lead/global admin | deployed | HTTP TESTED + DB verified |
| F18 | `POST .../members/{uid}/remove` | lead/global admin | deployed | DEPLOYED; P1.4 suite |
| F19 | `POST .../{id}/leave` | active member | deployed | DEPLOYED; P1.4 suite |
| F20 | `POST .../{id}/transfer-leadership` | lead/global admin | deployed | HTTP TESTED + single-lead invariant verified |
| F21 | `POST .../{id}/invitations` | lead/global admin | deployed | HTTP TESTED (201/409/403; virtual admin 422) |
| F22 | `GET .../{id}/invitations` | lead/global admin | deployed | DEPLOYED; P1.3 suite |
| F23 | `GET .../invitations/my` | auth | 401 unauth | HTTP TESTED |
| F24 | `GET .../invitations/{id}` | target/lead/global admin | deployed | DEPLOYED; P1.3 suite |
| F25 | `POST .../invitations/{id}/accept` | target | deployed | HTTP TESTED + concurrent acceptance TESTED (one 200/one 409, one membership) |
| F26 | `POST .../invitations/{id}/decline` | target | deployed | DEPLOYED; P1.3 suite |
| F27 | `POST .../invitations/{id}/revoke` | lead/global admin | deployed | DEPLOYED; P1.3 suite + virtual admin revoke logic |
| F28 | `GET .../{id}/activity` | member/manager | deployed | HTTP TESTED (events, 403 outsider, 401 anon) |
| F37 | `GET /api/sharaf/workgroups/{id}/stats` (new, REM-005) | lead/global admin | deployed (401 unauth) | COMPLETED (HTTP TESTED 200/403/404/401, Admin panel backed) |

## 2. Client / Platform Features (F29–F36)

| # | Feature | Production | Status |
|---|---|---|---|
| F29 | Flutter mobile Sharaf workgroup UI (`parlink`) | Backend API live; Android release APK rebuilt locally (see completion report) | IMPLEMENTED + TESTED (55/55 widget/unit); APK built; device distribution owner action |
| F30 | Admin SPA workgroup module + stats panel | `admin/js/modules/sharaf-workgroups.js` 200; `index.html` wired | PRODUCTION VERIFIED (loading served); JS tests 9/9 |
| F31 | P1.1–P1.4 migrations | Applied to production; 138 tables; 13/13 invariants | COMPLETED |
| F32 | Admin `/stats` panel | Backed by new authorized endpoint | COMPLETED |
| F33 | `parlink_web` Sharaf integration | 0 Sharaf references; product scope is citizen web app without Sharaf module; production `/app` built from `parlink_web` per `DEPLOY_INFO.md` | OUT OF SCOPE / DOCUMENTED (Q2, Q6) |
| F34 | Representatives (`representatives`, `representatives_web`) Sharaf integration | `representatives` pubspec describes UI-only demo with mock data; `representatives_web` has no Sharaf references; `/reps` from `representatives_web` | OUT OF SCOPE / DOCUMENTED |
| F35 | Workgroup notifications | Not implemented; existing `NotificationService` targets main users / representative inbox (`UserNotification`, `RepAppSettings`), no Sharaf-user inbox or UI | DEFERRED — documented limitation (Q3) |
| F36 | Backup, restore, recovery | Verified fresh pre-migration backup, restore proof, rehearsal; automated daily backup installed and verified; restore drill documented | COMPLETED (off-host copy remains owner action) |

## 3. Security Remediation Status

| Finding | Status | Evidence |
|---|---|---|
| SEC-01 global role escalation | COMPLETED / PRODUCTION VERIFIED | Deployed `SharafProfileController` hash `c737b9…`; live `workgroup_lead` GET users 403, POST role 403, DB role unchanged; P1.1 suite passes |
| SEC-02 invitation validation | COMPLETED / PRODUCTION VERIFIED (staging workflows) | Deployed hardened service/controller/model hashes; P1.1 suite; HTTP H24 (expired 410), H25 (accept 200, duplicate 409, +10 once), H28 (invalid 422, no SQL leak), H30 (concurrent one 200/one 409) |
| SEC-03 runtime DB privileges | COMPLETED / PRODUCTION VERIFIED | Grants now `SELECT, INSERT, UPDATE, DELETE` on `parlink.*`; app smoke passes |
| SEC-04 local secrets | PARTIAL — owner action | `deploy-tooling/` + baseline ignored; secret rotation requires provider access; local ignored config not deployed |
| SEC-05 production clones | COMPLETED | Old and temporary clones dropped; grants revoked; backups retained |
| SEC-06 JWT fallback secret | COMPLETED / DEPLOYED | Middleware fail-closed; no literal fallback; deployed |
| SEC-07 automated backups | COMPLETED (off-host pending) | Daily cron + script installed and verified once; 14-day local retention |
| SEC-08 legacy AI credential revocation | OPEN — owner action | Requires written confirmation from issuer |

## 4. Open Scope / Deferred Items

- Workgroup notifications (F35) — deferred with impact: users do not receive in-app/push notifications for applications, invitations, role changes, leadership transfer, suspension, or archive events; all state is visible in workgroup screens/activity log.
- `parlink_web` and representatives Sharaf integration — confirmed outside current product scope (no Sharaf module in those apps); not deployed.
- Admin account without Sharaf profile cannot create workgroup invitations (`422` message) — accepted policy (Q4) preserving real-user distinction; no synthetic records created; admin can still manage workgroups, applications, members, activity, and stats.
- 7 pre-existing workgroups have `lead_user_id = null` and 0 members after migration — bootstrap leadership via global admin approving an application or invitation acceptance, then transfer-leadership (documented).
