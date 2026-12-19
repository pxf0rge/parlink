# Parlink Sharaf — Implementation Roadmap

**Created:** 2026-12-13  
**Prioritization Criteria:** Security → Data Integrity → Schema/Dependencies → Core Cross-App Business Flows → UX & Cleanup.

---

## Priority 0 — Security & Data Integrity (Immediate Blockers)

| ID | Task | Repo(s) | Dependencies | Details & Target Files |
|---|---|---|---|---|
| **P0-1** | Fix infinite quest reward farming | `parlink_backend` | DB migration (`sharaf_user_quests`) | Create `sharaf_user_quests (user_id, quest_id, points_awarded, claimed_at, UNIQUE(user_id, quest_id))`. Update `SharafGamificationService::getStatus()` to expose `claimed` flag and `claimQuest()` to run in a transaction with duplicate-claim check (`409 ALREADY_CLAIMED`). |
| **P0-2** | Require authentication on workspace messages & overview | `parlink_backend`, `parlink` | None | Wrap `GET /api/sharaf/workspace/{issue_id}/messages` in `$sharafAuthMiddleware->handle(...)`; verify `issue_id` exists in `postMessage()` (return `404 ISSUE_NOT_FOUND` before insert); update `SharafApiClient::getWorkspaceMessages` to set `requiresAuth: true`. |
| **P0-3** | Fix `SharafEducationService::progressMission` ENUM & `attachMpQuestion` row check | `parlink_backend` | None | Remove invalid `'reviewed'` check against `sharaf_records.status` (use `'approved'` / `'packet_ready'`); check `rowCount()` in `SharafParliamentPacket::attachMpQuestion()` and return `404` if packet does not exist. |
| **P0-4** | Remove hardcoded `aiAccessToken` & unused `askAi` direct proxy | `parlink` | None | Deprecate/remove hardcoded `aiAccessToken` from `SharafApiClient::askAi` (lines 512–541); route any AI calls exclusively through authenticated `/api/sharaf/ai/generate`. |

---

## Priority 1 — Schema Consolidation & Role Consistency

| ID | Task | Repo(s) | Dependencies | Details & Target Files |
|---|---|---|---|---|
| **P1-1** | Reconcile `sharaf_schema.sql` with migrations | `parlink_backend` | P0-1 | Merge the 9 missing `sharaf_issues` columns (`summary_fa`, `expected_output_fa`, `owner_name_fa`, `visibility_note_fa`, `timeframe_fa`, `skills_json`, `role_reasons_json`, `sort_order`, `updated_at`) and `sharaf_user_quests` into `database/sharaf_schema.sql`; standardize `access` & `innovation` seed definitions across `run_sharaf_issues_migration.php` and `run_workspace_migration.php`. |
| **P1-2** | Standardize role IDs & permissions across DB, PHP, and Flutter | `parlink_backend`, `parlink` | P1-1 | Align `SharafProfileController::listUsers`/`promoteRole`, `SharafReviewsController`, and `SharafParliamentService` on canonical role IDs (`university_prof`, `specialist`, `young_innovator`, `civic_lead`, `press_rep`, `student`, `school`, `mp_rep`, `workgroup_lead`, `network_secretary`, `mp_office`, plus `is_coordinator`). |

---

## Priority 2 — Broken Cross-App & Two-Way Business Flows

| ID | Task | Repo(s) | Dependencies | Details & Target Files |
|---|---|---|---|---|
| **P2-1** | Connect `representatives` app to `sharaf_parliament_packets` | `parlink_backend`, `representatives` | P1-2 | Add `/api/representatives/sharaf-packets` (GET list/detail), `POST .../inquiry`, and `POST .../feedback` authenticated via `AuthMiddleware` (rep JWT). Build a Sharaf Policy Packets screen in `c:\Parlink\representatives\lib\presentation\` so real MPs can view compiled packets, submit questions, and record commission feedback. |
| **P2-2** | Support multi-packet pipeline & inquiry/feedback threads | `parlink_backend`, `parlink` | P2-1 | Update `SharafParliamentService::getPipeline()` to return all packets for an issue (`packets` list + latest `packet`) and include inquiry/feedback history; update `SharafParliamentBridgeScreen` & `SharafPacketStatusCard` to display them. |
| **P2-3** | Add media inquiry listing & response workflow (`press_rep`) | `parlink_backend`, `parlink`, `admin` | None | Add `GET /api/sharaf/media/inquiries/my` (and issue-level list for `admin`/`workgroup_lead`/`mp_office`) + response/feedback display in `SharafPresskitScreen` so journalist inquiries are two-way. |
| **P2-4** | Wire `civic_lead` field submission to `submitFieldReport` | `parlink` | None | Update `SharafFieldBoardScreen` (`_openAddFieldObservation`) to submit via `POST /api/sharaf/civic/field-report` (preserving anonymity enforcement & `transparency_watch` badge) instead of generic `SharafFormScreen`. |
| **P2-5** | Separate `student` vs `school` roles & wire `SharafSchoolMissionScreen` | `parlink`, `parlink_backend` | P1-2 | Preserve `'school'` in `SharafRole.findById` (or add an explicit `'school'` `SharafRole` entry), route `'school'` users to `SharafSchoolMissionScreen`, and enforce `student` vs `school` checks in `SharafEducationService`. |

---

## Priority 3 — Workgroup Leader & Reviewer Workflows

| ID | Task | Repo(s) | Dependencies | Details & Target Files |
|---|---|---|---|---|
| **P3-1** | Wire in-app reviewer queue UI (`SharafReviewsController`) | `parlink` | P1-2 | Add API client/repository methods for `GET /api/sharaf/reviews/queue` and `POST /api/sharaf/reviews/{id}/action`, and add a Review Queue screen/tab visible to `workgroup_lead`, `network_secretary`, `mp_office`, and coordinators. |
| **P3-2** | Wire workgroup member approval & invitation sending | `parlink_backend`, `parlink` | P1-2 | Add workgroup-lead endpoints (or expose guarded collaboration decide/invite endpoints) and add accept/decline controls on pending members in `SharafWorkspaceScreen`; wire or retire `SharafMemberManagementDialog`. |

---

## Priority 4 — Demo Data Removal, Error Handling & Polish

| ID | Task | Repo(s) | Dependencies | Details & Target Files |
|---|---|---|---|---|
| **P4-1** | Remove hardcoded demo/fallback data in Flutter Sharaf UI | `parlink` | P0-1 | Remove hardcoded unlocked `defaultBadges` in `SharafBadgeShelfDialog`, hardcoded completed quests in `SharafQuestsDialog`, hardcoded `0.85` avatar progress and `_userId = 1` default in `SharafProfileScreen`, `'شهرستان نمونه'` / `'دستیار نمونه'` text in `SharafFormScreen`, and unused `SharafAuthCubit::switchRole` / `SharafIssueModel.defaultDemoIssues`. |
| **P4-2** | Surface repository errors cleanly & install Persian PDF font/TCPDF | `parlink`, `parlink_backend` | None | Replace silent `catch (_) => [] / {}` in `SharafRepositoryImpl` with proper error/empty distinction; install TCPDF on production server so `downloadDigestPdf` renders Persian text cleanly. |
