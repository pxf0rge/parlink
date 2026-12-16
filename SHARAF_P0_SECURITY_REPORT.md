# SHARAF P0 Security Report

**Date:** 2026-12-13  
**Scope:** Security Vulnerabilities Remediated in P0

---

## 1. Duplicate Gamification Reward Exploit (CWE-362 / CWE-841)
- **Vulnerability:** Users could repeatedly invoke `POST /api/sharaf/gamification/quests/claim` for the same quest and accumulate unbounded `impact_score`.
- **Remediation:**
  - Added `sharaf_user_quests` with `UNIQUE KEY uk_sharaf_user_quest (user_id, quest_id)`.
  - Enforced `BEGIN` + `SELECT ... FOR UPDATE` on `sharaf_users` + server-side quest eligibility + SQLSTATE `23000` duplicate detection (`409 QUEST_ALREADY_CLAIMED`).
  - Reward points are derived strictly from server-side quest definitions; client input cannot specify point values.

## 2. Unauthenticated & Unauthorized Workspace Access (CWE-306 / CWE-639 / CWE-209)
- **Vulnerability:** `GET /api/sharaf/workspace/{issue_id}/overview` and `GET /api/sharaf/workspace/{issue_id}/messages` had no authentication middleware, and `POST /messages` did not check whether the user belonged to the issue's workgroup or whether the issue existed. Error handlers leaked `$e->getMessage()`.
- **Remediation:**
  - Wrapped `/overview` and `/messages` in `$sharafAuthMiddleware->handle(...)`.
  - Updated Flutter `SharafApiClient::getWorkspaceMessages` to `requiresAuth: true`.
  - Added `SharafWorkspaceController::authorizeWorkspaceAccess()` requiring issue existence (`404`) and either `sharaf_collaborations.join_status = 'accepted'` or an explicit administrative/coordinator role (`workgroup_lead`, `network_secretary`, `mp_office`, `admin`, `is_coordinator`) (`403`).
  - Added UTF-8 length limit (`<= 2000` chars) and attachment type validation (`422`), and sanitized HTTP 500 error responses.

## 3. Hardcoded AI Proxy Access Token in Client & Backend (CWE-798)
- **Vulnerability:** `parlink_sec_16eb2661b4c7e3f192c92cb4e519a8efa10ed61104dfccd7` was embedded in `parlink/lib/features/sharaf/data/datasources/sharaf_api_client.dart` and `parlink_backend/api/Ai/NvidiaAiController.php`.
- **Remediation:**
  - Removed `aiEndpoint`, `aiAccessToken`, and unused `askAi()` from Flutter (`SharafApiClient`, `SharafRepository`, `SharafRepositoryImpl`).
  - Removed `DEFAULT_ACCESS_TOKEN` from `NvidiaAiController` and made `handleChat()` fail closed with HTTP `503` if no server token is configured via `PARLINK_AI_ACCESS_TOKEN`, `AI_ACCESS_TOKEN`, or `config['ai']['proxy_access_token']`.
- **Mandatory Credential Rotation Action:**
  - Because `parlink_sec_16eb2661b4c7e3f192c92cb4e519a8efa10ed61104dfccd7` was committed in prior Git revisions and distributed in earlier client builds, rotate the token in the production environment (`PARLINK_AI_ACCESS_TOKEN` / `config.local.php`) and invalidate the old token.

## 4. Verification Summary
- Automated regression suite `xampp/htdocs/parlink_backend/tests/SharafP0SecurityTest.php`: **16 passed, 0 failed**.
- `php -l` syntax checks on all 10 modified/created PHP files: **0 errors**.
- `flutter analyze --no-pub lib/features/sharaf`: **0 errors** (51 pre-existing deprecation `info` notices only).
