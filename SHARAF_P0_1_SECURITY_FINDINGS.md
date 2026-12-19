# SHARAF P0.1 — Security Findings

**Audit Date:** 2026-12-16  
**Classification:** Read-Only Post-Deployment Security Audit

---

## Finding 1 — Prior AI Credential in Git History & Unconfigured Production Token
- **Severity:** High
- **Status:** UNVERIFIED
- **Evidence:**
  - `git log -S "aiAccessToken"` shows commits `693685d` and `f80d44b` contained the legacy token.
  - Production read-only check on `/var/www/parlinkapp/parlink_backend/config/config.local.php` and PHP env returned `config_proxy_access_token=EMPTY`, `env_PARLINK_AI_ACCESS_TOKEN=EMPTY`, `env_AI_ACCESS_TOKEN=EMPTY`.
- **Expected Behavior:** The exposed token is rotated to a new secret in server-side configuration (or the `/ai` proxy endpoint is retired) and never reused.
- **Actual Behavior:** The token was removed from `e30d1ec` and `NvidiaAiController` fails closed with HTTP `503`, but no replacement token is configured on production and prior Git history still contains the old credential.
- **Verification Method:** `git log -S` and read-only PHP config/env check on production.
- **Recommended Correction:** Provision a newly generated `PARLINK_AI_ACCESS_TOKEN` in production `config.local.php` (if `/ai` is still needed) or remove `/ai` routes if obsolete; confirm no external/client service relies on the old token.

## Finding 2 — Workspace & AI Runtime Negative Tests Rely on Static/Reflection Checks
- **Severity:** Medium
- **Status:** VERIFIED WITH LIMITATIONS
- **Evidence:** `xampp/htdocs/parlink_backend/tests/SharafP0SecurityTest.php` (Workspace route/controller tests & AI controller test).
- **Expected Behavior:** Automated tests execute `SharafWorkspaceController` and `NvidiaAiController` end-to-end (e.g., via PHP subprocesses) to assert HTTP `401`, `403`, `404`, `422`, and `503` responses.
- **Actual Behavior:** Because `Response::error()` calls `exit`, the tests inspect `index.php` / controller source strings and invoke `authorizeWorkspaceAccess` via Reflection only for positive cases.
- **Verification Method:** Code review of `SharafP0SecurityTest.php`.
- **Recommended Correction:** Add PHP CLI subprocess tests in `SharafP0SecurityTest.php` that invoke `SharafWorkspaceController` and `NvidiaAiController` and assert exact HTTP status codes and JSON error codes.

## Finding 3 — `SharafRecordsController::byIssue` Does Not Enforce Workspace Membership
- **Severity:** Low
- **Status:** VERIFIED WITH LIMITATIONS
- **Evidence:** `xampp/htdocs/parlink_backend/api/Sharaf/SharafRecordsController.php` (`byIssue`, lines 75–86) and `index.php` line 1389.
- **Expected Behavior:** Issue-scoped collaboration endpoints should restrict non-public/draft records to authorized issue members or reviewers.
- **Actual Behavior:** `byIssue` requires Sharaf authentication (`sharafAuthMiddleware`) but does not verify `sharaf_collaborations` membership (unlike `SharafWorkspaceController`).
- **Verification Method:** Read `SharafRecordsController.php` lines 75–86.
- **Recommended Correction:** Review `SharafRecordService::getRecordsByIssue` in P1 and restrict non-approved/non-public records to issue members or privileged roles.

## Finding 4 — Minor Error-Message Leakage in Non-Workspace Controllers & `progressMission` Concurrency
- **Severity:** Low
- **Status:** VERIFIED WITH LIMITATIONS
- **Evidence:**
  - `SharafGamificationController::status` (line 30) and `SharafRecordsController::byIssue` (line 84) pass `$e->getMessage()` in HTTP 500 responses.
  - `SharafEducationService::progressMission` lacks a `FOR UPDATE` lock when creating an initial mission record on concurrent requests.
- **Expected Behavior:** HTTP 500 handlers return generic messages without internal exception details; mission creation is serialized per `(user_id, issue_id)`.
- **Actual Behavior:** Internal PDO messages could surface on unexpected 500 errors in gamification/records status endpoints.
- **Recommended Correction:** Replace `$e->getMessage()` in 500 error responses with generic messages and log exceptions server-side; wrap `progressMission` insert/update in a transaction if concurrent mission creation is possible.
