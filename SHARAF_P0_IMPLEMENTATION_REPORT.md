# SHARAF P0 Implementation Report

**Date:** 2026-12-13  
**Scope:** Critical Sharaf Stabilization & Security Remediation (Tasks 1–7)  
**Repositories Modified:** `parlink_backend`, `parlink`

---

## Summary of P0 Fixes

### Task 1 — Prevent Duplicate Quest Rewards (`SharafGamificationService::claimQuest`)
- **Original Problem:** `sharaf_user_quests` did not exist in the production or local database; `claimQuest()` checked in-memory eligibility without recording claims or locking rows, allowing repeated reward claims and potential race-condition double-awarding.
- **Root Cause:** Missing persistent quest-claim tracking table with uniqueness enforcement, missing row-level locking (`FOR UPDATE`), and missing transaction boundaries.
- **Files Modified:**
  - `xampp/htdocs/parlink_backend/services/SharafGamificationService.php`
  - `xampp/htdocs/parlink_backend/api/Sharaf/SharafGamificationController.php`
  - `parlink/lib/features/sharaf/presentation/widgets/sharaf_quests_dialog.dart`
  - `xampp/htdocs/parlink_backend/database/sharaf_schema.sql`
  - `xampp/htdocs/parlink_backend/database/run_sharaf_p0_migration.php`
- **Database Changes:** Added `sharaf_user_quests` (`id`, `user_id`, `quest_id`, `points_awarded`, `claimed_at`) with `UNIQUE KEY uk_sharaf_user_quest (user_id, quest_id)` and FK to `sharaf_users(id) ON DELETE CASCADE`.
- **API Behavior Changes:**
  - `GET /api/sharaf/gamification/status` now returns `'claimed' => bool` on each quest item.
  - `POST /api/sharaf/gamification/quests/claim` returns `404 QUEST_NOT_FOUND` for unknown quest IDs, `409 QUEST_ALREADY_CLAIMED` for duplicate claims, and `422` for ineligible users.
- **Fix Implemented:** Wrapped `claimQuest()` in `PDO::beginTransaction()`, locked `sharaf_users` row via `SELECT impact_score FROM sharaf_users WHERE id = :id FOR UPDATE`, verified server-side eligibility, checked `sharaf_user_quests`, inserted claim row (catching SQLSTATE `23000` -> `QUEST_ALREADY_CLAIMED`), and incremented `impact_score` atomically using server-defined reward values.
- **Remaining Risks:** Current quests are one-time milestones; if future quests support recurring periods (daily/weekly), `sharaf_user_quests` should add a `period_key` column and extend the unique key to `(user_id, quest_id, period_key)`.

### Task 2 — Secure Sharaf Workspace Messaging
- **Original Problem:** `GET /api/sharaf/workspace/{issue_id}/overview` and `GET /api/sharaf/workspace/{issue_id}/messages` were publicly accessible without authentication, `postMessage()` did not verify issue existence or membership, and catch blocks returned raw `$e->getMessage()`.
- **Root Cause:** Unauthenticated route definitions in `index.php`, `requiresAuth: false` in `SharafApiClient::getWorkspaceMessages`, and missing `authorizeWorkspaceAccess()` gate in `SharafWorkspaceController`.
- **Files Modified:**
  - `xampp/htdocs/parlink_backend/index.php`
  - `xampp/htdocs/parlink_backend/api/Sharaf/SharafWorkspaceController.php`
  - `parlink/lib/features/sharaf/data/datasources/sharaf_api_client.dart`
- **API Behavior Changes:**
  - `GET /overview`, `GET /messages`, and `POST /messages` now require a valid Sharaf Bearer token (`401` if unauthenticated).
  - Non-existent `issue_id` returns `404 ISSUE_NOT_FOUND`.
  - Authenticated users who are neither accepted members in `sharaf_collaborations` nor privileged roles (`workgroup_lead`, `network_secretary`, `mp_office`, `admin`, or `is_coordinator`) receive `403 FORBIDDEN`.
  - Message text is validated non-empty and `<= 2000` UTF-8 characters (`422 VALIDATION_ERROR`); `attachments` if present must be an array (`422`).
  - Internal exception strings are no longer returned in HTTP 500 responses.

### Task 3 — Remove Hardcoded AI Access Token
- **Original Problem:** `SharafApiClient::aiAccessToken` (`parlink_sec_16eb2661b4c7e3f192c92cb4e519a8efa10ed61104dfccd7`) and `askAi()` were embedded in the Flutter client, and `NvidiaAiController::DEFAULT_ACCESS_TOKEN` had the same hardcoded fallback token.
- **Root Cause:** Legacy direct-proxy helper left in `SharafApiClient` and fallback constant in `NvidiaAiController`.
- **Files Modified:**
  - `parlink/lib/features/sharaf/data/datasources/sharaf_api_client.dart`
  - `parlink/lib/features/sharaf/domain/repositories/sharaf_repository.dart`
  - `parlink/lib/features/sharaf/data/repositories/sharaf_repository_impl.dart`
  - `xampp/htdocs/parlink_backend/api/Ai/NvidiaAiController.php`
- **Fix Implemented:** Verified `askAi()` was unused across the Flutter codebase and removed `aiEndpoint`, `aiAccessToken`, and `askAi()` from `SharafApiClient`, `SharafRepository`, and `SharafRepositoryImpl`. Removed `DEFAULT_ACCESS_TOKEN` from `NvidiaAiController` and configured it to fail closed with HTTP `503` when `PARLINK_AI_ACCESS_TOKEN` / `AI_ACCESS_TOKEN` / `config['ai']['proxy_access_token']` is absent.
- **Remaining Risks:** Because `parlink_sec_16eb2661b4c7e3f192c92cb4e519a8efa10ed61104dfccd7` was previously committed to Git history and client builds, it must be rotated on the production server (`PARLINK_AI_ACCESS_TOKEN` / `config.local.php`).

### Task 4 — Fix Education Mission Progress Logic
- **Original Problem:** `SharafEducationService::progressMission()` checked for `'reviewed'` (which is not a valid `sharaf_records.status`), could regress `'approved'` / `'packet_ready'` / `'reviewing'` records back to `'submitted'` or `'draft'`, did not validate `issue_id`, and did not return `progress_percent`.
- **Files Modified:**
  - `xampp/htdocs/parlink_backend/services/SharafEducationService.php`
- **Fix Implemented:** Removed `'reviewed'` from `$submittedStatuses` (`['submitted', 'reviewing', 'revise_requested', 'approved', 'packet_ready']`), added `sharaf_issues` existence check, preserved `'approved'`, `'packet_ready'`, and `'reviewing'` statuses from regression, and added `calculateMissionProgress()` returning consistent `progress_percent` (`0`, `50`, `60`, `75`, `85`, `100`) in both `getCurrentMission()` and `progressMission()`.

### Task 5 — Fix `attachMpQuestion` Validation
- **Original Problem:** `SharafParliamentPacket::attachMpQuestion()` returned `$stmt->execute(...)` without checking `rowCount()`, causing `submitMpInquiry()` to report false success on missing packet IDs and overwrite existing MP questions.
- **Files Modified:**
  - `xampp/htdocs/parlink_backend/models/SharafParliamentPacket.php`
  - `xampp/htdocs/parlink_backend/services/SharafParliamentService.php`
  - `xampp/htdocs/parlink_backend/api/Sharaf/SharafParliamentController.php`
- **Fix Implemented:** Added `rowCount() > 0` check to `attachMpQuestion()` and `attachMpFeedback()`, guarded `UPDATE` with `AND (mp_question_text IS NULL OR TRIM(mp_question_text) = "")`, wrapped `submitMpInquiry()` in a transaction with `SELECT ... FOR UPDATE` returning `404 PACKET_NOT_FOUND` for missing packets and `409 DUPLICATE_MP_QUESTION` if a question already exists.

### Task 6 — Database Schema & Migration Consistency
- **Files Modified / Created:**
  - `xampp/htdocs/parlink_backend/database/sharaf_schema.sql`
  - `xampp/htdocs/parlink_backend/database/run_sharaf_p0_migration.php`
- **Fix Implemented:** Reconciled `sharaf_issues` in `sharaf_schema.sql` with the 9 enrichment columns from `run_sharaf_issues_migration.php`, added `sharaf_user_quests` table definition, and created idempotent `run_sharaf_p0_migration.php`.
