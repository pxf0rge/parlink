# SHARAF P0.1 — Independent Post-Deployment Verification Report

**Audit Date:** 2026-12-16  
**Audited Commit:** `e30d1ec` (`fix: stabilize sharaf security and data integrity`)  
**Mode:** Read-Only Independent Audit (Local + Production)

---

## Executive Verification Matrix

| Area | Scope | Status | Summary |
| :--- | :--- | :--- | :--- |
| 1. Quest Claiming | Code + Production DB | **VERIFIED** | All 5 quests are one-time milestones; `UNIQUE(user_id, quest_id)` + `FOR UPDATE` + transaction + `23000` handling match business rules. |
| 2. Workspace Authorization | Code + Routes | **VERIFIED WITH LIMITATIONS** | Auth middleware (`401`), issue check (`404`), membership/role check (`403`), and length validation (`422`) are enforced in code; runtime HTTP `401/403/404` negative tests are not automated due to `Response::error` `exit`. |
| 3. AI Credential Exposure | All 4 Repos + Git + Prod | **UNVERIFIED** | Hardcoded token removed from Flutter & `NvidiaAiController` (`e30d1ec`), and production fails closed (`503`, token `EMPTY`). Rotation/revocation of the previously exposed token in prior commits (`693685d`, `f80d44b`) is **UNVERIFIED**. |
| 4. Production Migration | Production DB + Backup | **VERIFIED** | `sharaf_user_quests` and all 18 `sharaf_issues` columns verified on production; existing rows intact (`sharaf_users=32`, `sharaf_issues=4`, `sharaf_records=13`, `sharaf_collaborations=10`); backup (`690M`, 133 `CREATE TABLE` statements) verified intact. |
| 5. MP Inquiry & Education | Code + Local Tests | **VERIFIED WITH LIMITATIONS** | `attachMpQuestion` checks `rowCount() > 0` and guards against overwrite; `submitMpInquiry` uses transaction + `FOR UPDATE` (`404`/`409`/`403`); `progressMission` removed `'reviewed'`, validates `issue_id`, prevents regression, and computes `progress_percent`. |
| 6. Test Quality | `SharafP0SecurityTest.php` | **VERIFIED WITH LIMITATIONS** | `16 passed, 0 failed` locally; several workspace & AI tests inspect source strings or Reflection positive paths instead of live HTTP negative responses. |
| 7. Deployment & Git | Git + Production SFTP | **VERIFIED** | All 11 deployed backend files on `/var/www/parlinkapp/parlink_backend/` match commit `e30d1ec` byte-for-byte (`sha256sum` MATCH). No tracked files have uncommitted edits. |

---

## 1. Quest Claiming — Recurrence & Concurrency
- **Evidence:** `xampp/htdocs/parlink_backend/services/SharafGamificationService.php` (`getStatus`, `claimQuest`), `xampp/htdocs/parlink_backend/api/sharaf/SharafGamificationController.php`, production `SHOW CREATE TABLE sharaf_user_quests`.
- **Recurrence Analysis:** All 5 quests (`quest_profile`, `quest_collaboration`, `quest_first_record`, `quest_revision`, `quest_packet`) are one-time milestone quests. None are daily, weekly, or recurring. `UNIQUE KEY uk_sharaf_user_quest (user_id, quest_id)` matches the current business rules.
- **Atomicity & Concurrency:** `claimQuest()` opens a PDO transaction (`beginTransaction()`), locks the user row (`SELECT impact_score FROM sharaf_users WHERE id = :id FOR UPDATE`), checks `sharaf_user_quests`, inserts the claim row, updates `impact_score = impact_score + :pts`, and catches `PDOException` SQLSTATE `23000` -> `RuntimeException('QUEST_ALREADY_CLAIMED')` -> HTTP `409`.

## 2. Workspace Authorization Matrix

| Route | Auth Middleware | Issue Check | Membership / Role Scope | Input Validation |
| :--- | :--- | :--- | :--- | :--- |
| `GET /api/sharaf/workspace/{issue_id}/overview` | `$sharafAuthMiddleware->handle` (`401`) | `404 ISSUE_NOT_FOUND` | Accepted in `sharaf_collaborations` OR `workgroup_lead`, `network_secretary`, `mp_office`, `admin`, `is_coordinator` (`403`) | Trimmed `issue_id` |
| `GET /api/sharaf/workspace/{issue_id}/messages` | `$sharafAuthMiddleware->handle` (`401`) | `404 ISSUE_NOT_FOUND` | Same `authorizeWorkspaceAccess` (`403`) | Trimmed `issue_id` |
| `POST /api/sharaf/workspace/{issue_id}/messages` | `$sharafAuthMiddleware->handle` (`401`) | `404 ISSUE_NOT_FOUND` | Same `authorizeWorkspaceAccess` (`403`) | Non-empty, `<= 2000` UTF-8 chars, `attachments` array check (`422`) |

- **Flutter Client:** `SharafApiClient::getWorkspaceMessages` uses `requiresAuth: true`.

## 3. AI Credential Exposure (Local, Git History, Production)
- **Repository Scan:** Recursive scan of `parlink/lib`, `representatives/lib`, `parlink_backend`, and `admin` confirmed **zero** remaining hardcoded `parlink_sec_`, `DEFAULT_ACCESS_TOKEN`, or `aiAccessToken` values in working trees.
- **Git History:** `git log -S "aiAccessToken"` confirmed the token existed in prior commits `693685d` and `f80d44b` and was removed in `e30d1ec`.
- **Production Configuration (Redacted Read-Only Check):**
  - `config['ai']['proxy_access_token']` = `EMPTY`
  - `PARLINK_AI_ACCESS_TOKEN` = `EMPTY`
  - `AI_ACCESS_TOKEN` = `EMPTY`
  - `NvidiaAiController::handleChat()` fails closed with HTTP `503` when unconfigured. Rotation of the previously exposed token is **UNVERIFIED**.

## 4. Production Migration & Backup Verification (Read-Only)
- **Production `sharaf_user_quests`:** Verified via `SHOW CREATE TABLE sharaf_user_quests` — exact columns (`id`, `user_id`, `quest_id`, `points_awarded`, `claimed_at`), `UNIQUE KEY uk_sharaf_user_quest (user_id, quest_id)`, `KEY idx_suq_user`, and `FK fk_sharaf_suq_user`.
- **Production `sharaf_issues`:** Verified via `SHOW COLUMNS FROM sharaf_issues` — all 18 columns present (`id` through `updated_at`).
- **Production Row Counts:** `sharaf_users=32`, `sharaf_issues=4`, `sharaf_records=13`, `sharaf_collaborations=10`, `sharaf_user_quests=0`, `sharaf_parliament_packets=0`, `sharaf_workspace_messages=0`.
- **Backup Integrity:** `/var/backups/parlinkapp/sharaf_p0_pre_migration_20261216_013242.sql` is `690M`, contains `133` `CREATE TABLE` statements, and ends cleanly with `-- Dump completed on 2026-12-16  5:03:11`.

## 5. MP Inquiry & Education Logic
- **MP Inquiry:** `SharafParliamentPacket::attachMpQuestion()` checks `rowCount() > 0` and `AND (mp_question_text IS NULL OR TRIM(mp_question_text) = "")`. `SharafParliamentService::submitMpInquiry()` uses `beginTransaction()` + `FOR UPDATE`, returning `404` on missing packet, `409` on duplicate inquiry, and `403` on unauthorized role.
- **Education:** `SharafEducationService::progressMission()` removed `'reviewed'`, validates `issue_id` in `sharaf_issues`, preserves `'approved'`, `'packet_ready'`, and `'reviewing'` statuses, and computes `progress_percent` (`0/50/60/75/85/100`).

## 6. Test Quality (`SharafP0SecurityTest.php`)
- **Local Execution:** `16 passed, 0 failed` against local XAMPP MySQL (isolated `p0_test_issue_*` fixtures cleaned up in `finally`).
- **Strengths:** Real PDO + service execution for Gamification (`first`, `duplicate`, `23000`, `invalid`, `ineligible`), Education (`draft -> submitted -> approved`, invalid `issue_id`), MP Question (`rowCount`, `403`, `404`, `409`), and Schema checks.
- **Limitations:** Workspace negative responses (`401/403/404`) and `NvidiaAiController` runtime `503/401` responses are verified by source/Reflection assertions rather than live HTTP/subprocess controller execution; Gamification transaction rollback on mid-transaction DB failure and true parallel concurrency are not exercised in the script.

## 7. Deployment & Git Verification
- **Commit:** `e30d1ec7ea76d9242e2566fb76c2d77d526da7ee` (`19 files changed, 930 insertions(+), 93 deletions(-)`).
- **Production Hash Parity:** `sha256sum` across all 11 deployed PHP/SQL files on `/var/www/parlinkapp/parlink_backend/` returned `MATCH` for all 11 files.
- **Working Tree:** No modified tracked files remain; only untracked Phase 0 docs, `deploy-tooling/`, and `.docx` files exist.

---

## Final Recommendation: **NO-GO for P1**
**Reason:** One **High** unresolved operational security item remains: the previously exposed AI access token (`693685d`, `f80d44b`) has **UNVERIFIED** rotation, and production `PARLINK_AI_ACCESS_TOKEN` / `config['ai']['proxy_access_token']` is currently `EMPTY` (causing `/ai` to return `503`).
