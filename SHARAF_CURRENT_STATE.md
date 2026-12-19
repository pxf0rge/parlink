# Parlink Sharaf — Current State Audit

**Audit Date:** 2026-12-13  
**Scope:** `parlink` (Flutter Citizen App), `representatives` (Flutter Representatives App), `parlink_backend` (PHP API & Services), `admin` (Web Admin Panel).  
**Method:** Fresh line-by-line source inspection and production MySQL schema probe (`parlink` DB). No code was modified during this phase.

---

## 1. Executive Overview

Parlink Sharaf (`پارلینک شرف`) is a strategic elite-to-parliament collaboration module designed to gather domain contributions from specialists, academics, innovators, NGOs, journalists, and students, review and compile them in workgroups, and route them as policy packets to Members of Parliament (`mp_rep` / `mp_office`).

At present:
- **Admin-mediated and self-service citizen-side Sharaf flows** (auth, issue browsing, applying to issues, record submission/versioning, workspace chat, student tasks, AI drafting, presskit viewing, and Admin CRUD/moderation across 8 JS modules) are **implemented and wired**.
- **Peer/leader/MP two-way workflows** (workgroup-leader member management, in-app reviewer queue, media inquiry responses, and MP packet consumption/feedback in the `representatives` app) are **incomplete or missing**.
- **Security & data-integrity defects** exist in quest reward claiming (`claimQuest` infinite farming), unauthenticated workspace message reads, and missing `issue_id` validation on workspace writes.

---

## 2. Role-by-Role Implementation State

### Client Roles (`parlink/lib/features/sharaf/domain/entities/sharaf_role.dart`)
`SharafRole.officialRoles` defines 7 roles. `SharafRole.findById()` normalizes legacy aliases (`academia`→`university_prof`, `expert`→`specialist`, `innovation`→`young_innovator`, `ngo`→`civic_lead`, `media`→`press_rep`, `school`→`student`, `mp_office`→`mp_rep`) and defaults unknown IDs to `specialist`.

| Role ID | Title | Current Capabilities Working | Gaps / Disconnected Flows |
|---|---|---|---|
| `university_prof` | استاد و هیئت علمی دانشگاه | Submit/edit `research` records (`SharafFormScreen`), AI Studio, join workgroups, view pipeline | No in-app reviewer UI for `SharafReviewsController` (`queue`/`action`); `resourceTitle` (`بانک شواهد`) routes to `SharafIssuesScreen`; `labTitle` routes to `SharafAiStudioScreen`. |
| `specialist` | کارشناس و متخصص ارشد صنعتی و اجرایی | Submit/edit `lesson` records, AI Studio, join workgroups | Same grid collisions (`resourceTitle` → `SharafIssuesScreen`, `labTitle` → `SharafAiStudioScreen`). |
| `young_innovator` | نوآور و نخبگان جوان | Submit/edit `pilot` records, AI Studio, join workgroups | Same grid collisions (`resourceTitle` → `SharafIssuesScreen`, `labTitle` → `SharafAiStudioScreen`). |
| `civic_lead` | تشکل‌ها، سمن‌ها و فعالان اجتماعی | View field board (`GET /api/sharaf/civic/field-board`) | Submitting a new field report opens `SharafFormScreen(kind: 'field')` (`POST /api/sharaf/records`) instead of `submitFieldReport` (`POST /api/sharaf/civic/field-report`). |
| `press_rep` | خبرنگار و تحلیل‌گر رسانه‌ای | View presskit (`SharafPresskitScreen`), download PDF, submit inquiry (`POST /api/sharaf/media/inquiry`) | **One-way only:** no UI or endpoint to list submitted media inquiries or receive secretariat/MP responses; PDF fallback (`buildFallbackPdfStream`) is ASCII-only if TCPDF is missing. |
| `student` (+ `school`) | دانشجو و دانش‌آموز پژوهشگر | Claim & submit student tasks (`SharafStudentTaskScreen`) | `SharafRole.findById('school')` normalizes `'school'` to `'student'`, making `SharafSchoolMissionScreen` (`/sharaf/school-mission`) **completely unreachable**; backend `SharafEducationService` does not enforce `student` vs `school` role separation. |
| `mp_rep` | نماینده مجلس شورای اسلامی | View 5-stage pipeline & submit single `mpInquiry` in `SharafParliamentBridgeScreen` (if logged into Sharaf) | **Disconnected from `representatives` app:** `c:\Parlink\representatives\` has **0** Sharaf references. No packet list or MP feedback endpoint exists for MPs; `SharafPacketStatusCard` only shows a single `mp_question_text`. |

### Backend/DB-Only Roles (`sharaf_roles` table — 16 rows on production)
- `workgroup_lead`, `network_secretary`, `mp_office`, plus legacy aliases (`academia`, `expert`, `innovation`, `ngo`, `media`, `school`).
- `SharafReviewsController` and `SharafParliamentController` also check `coordinator` / `admin` (`is_coordinator` flag), even though `'coordinator'` and `'admin'` are not rows in `sharaf_roles`.
- **No Flutter UI exists** for `workgroup_lead` / `network_secretary` to accept/reject pending `applyToIssue` collaborations, send invitations, or review queued records (`SharafReviewsController`). `SharafMemberManagementDialog` exists in widgets but is unreachable.

---

## 3. Confirmed Bugs vs. Architectural Recommendations

### Confirmed Bugs (Verified in Current Source & DB)
1. **Infinite Quest Point Farming (`SharafGamificationService::claimQuest`, lines 120–152):**
   - **Verified:** There is no `sharaf_user_quests` table in `sharaf_schema.sql` or production MySQL. `claimQuest()` unconditionally calls `$this->userModel->addImpactPoints($userId, $points)` on every `POST /api/sharaf/gamification/claim-quest` for any completed quest.
2. **Unauthenticated Workspace Message Read (`SharafWorkspaceController::getMessages`, lines 165–183 & `index.php` line 1394):**
   - **Verified:** `GET /api/sharaf/workspace/{issue_id}/messages` has no auth middleware and returns all workspace messages publicly. `GET /api/sharaf/workspace/{issue_id}/overview` also uses optional auth and exposes member lists (masking `school` users).
3. **500 Error on Invalid `issue_id` in `postMessage` (`SharafWorkspaceController::postMessage`, lines 185–232):**
   - **Verified:** `postMessage` inserts directly into `sharaf_workspace_messages` without checking `sharaf_issues` existence, causing a foreign-key `PDOException` returned as HTTP `500 MESSAGE_SEND_FAILED` instead of `404`.
4. **Orphaned `SharafSchoolMissionScreen` & Dead `school` Role Branch:**
   - **Verified:** `SharafRoutes.schoolMission` has 0 callers in `parlink/lib`. `SharafRole.findById('school')` normalizes `'school'` to `'student'`, and `SharafCollaborationsScreen:723` (`role.id == 'school_student' || role.id == 'school'`) is dead code.
5. **Status ENUM Mismatch in `SharafEducationService::progressMission` (line 249):**
   - **Verified:** Checks `'reviewed'` against `sharaf_records.status`, but `sharaf_records.status` ENUM only contains `draft, submitted, reviewing, revise_requested, approved, packet_ready, archived`.
6. **Non-existent `packetId` Silently Succeeds in `attachMpQuestion` (`SharafParliamentPacket.php`):**
   - **Verified:** `attachMpQuestion` returns `execute()` boolean rather than checking `rowCount()`.
7. **Hardcoded/Misleading UI Fallbacks & Unused Methods:**
   - `SharafBadgeShelfDialog` (`sharaf_badge_shelf_dialog.dart:27-36`) shows 6 hardcoded badges (2 unlocked) whenever `badges.isEmpty`.
   - `SharafQuestsDialog` (`sharaf_quests_dialog.dart:66-79`) has hardcoded completed quests in `catch (_)`.
   - `SharafProfileScreen` (`sharaf_profile_screen.dart:40,303`) defaults `_userId = 1` and hardcodes `progress: 0.85` on `SharafUserAvatar`.
   - `SharafFormScreen` (`sharaf_form_screen.dart:386-387,938`) defaults `issueId = 'water'`, `issueTitle = 'کاهش هدررفت آب در شهرستان نمونه'`, and button `'مرور این متن با دستیار نمونه'`.
   - `SharafApiClient::askAi` (lines 512–541) contains a hardcoded `aiAccessToken` and is unused; `submitFieldReport`, `searchUsers`, `promoteUserRole`, `SharafMemberManagementDialog`, `SharafAuthCubit::switchRole`, and `SharafIssueModel.defaultDemoIssues` are unused/unreachable.
8. **Silent Error Swallowing in `SharafRepositoryImpl`:**
   - `getNotices` (L294–315), `getGamificationOverview` (L318–324), `getHomeOverview` (L327–333), and `getEvents` (L336–343) catch all exceptions and return `[]` / `{}` instead of surfacing errors cleanly.

### Architectural Recommendations
1. **Cross-App Parliament Bridge (`representatives` ⇄ `parlink_backend`):** Expose representative-authenticated endpoints (`/api/representatives/sharaf-packets`, feedback submission, and inquiry listing) so real MPs in `c:\Parlink\representatives\` receive and respond to compiled packets instead of relying on Admin simulation.
2. **Two-Way Media Inquiry Thread:** Add listing and response support for `kind = 'question'` records so `press_rep` users can track answers to their inquiries.
3. **Unify `sharaf_schema.sql` & Migrations:** Fold `run_sharaf_issues_migration.php` and `run_workspace_migration.php` into a single canonical schema/migration path and resolve conflicting `access`/`innovation` seeds.
4. **In-App Workgroup Lead & Reviewer Workflows:** Wire `SharafReviewsController` and member accept/decline controls for `workgroup_lead` / `network_secretary` (or explicitly scope them to Admin + Coordinator).
5. **TCPDF / Persian PDF Packaging:** Ensure TCPDF (or a Persian-capable PDF renderer) is installed on production so `downloadDigestPdf` does not fall back to ASCII-stripping `buildFallbackPdfStream()`.
