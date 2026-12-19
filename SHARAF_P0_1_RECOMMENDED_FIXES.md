# SHARAF P0.1 — Recommended Fixes Before P1

**Date:** 2026-12-16  
**Gate Decision:** **NO-GO** until High item (#1) is resolved.

---

## 1. [High] Provision Rotated AI Token or Retire Legacy `/ai` Endpoint
- **Target:** Production `/var/www/parlinkapp/parlink_backend/config/config.local.php` and `index.php` lines 1441–1444.
- **Action:**
  1. Confirm whether any active client still calls `POST /ai`, `POST /ai/`, `POST /api/ai`, or `POST /api/ai/`.
  2. If yes, generate a fresh cryptographically random secret and set `$config['ai']['proxy_access_token']` in production `config.local.php` (never in tracked Git files).
  3. If no, disable/remove the `/ai` proxy routes in `index.php` so the endpoint is not exposed.
  4. Never reuse the legacy token committed in `693685d` / `f80d44b`.

## 2. [Medium] Upgrade `SharafP0SecurityTest.php` to Execute Runtime HTTP/Subprocess Negative Cases
- **Target:** `xampp/htdocs/parlink_backend/tests/SharafP0SecurityTest.php`
- **Action:**
  - Add subprocess-based tests invoking `SharafWorkspaceController::getMessages` / `postMessage` / `overview` for:
    - Non-member user -> HTTP `403 FORBIDDEN`
    - Missing `issue_id` -> HTTP `404 ISSUE_NOT_FOUND`
    - Oversized message (`> 2000` chars) -> HTTP `422 VALIDATION_ERROR`
  - Add subprocess-based test invoking `NvidiaAiController::handleChat` with empty config -> HTTP `503` and invalid token -> HTTP `401`.
  - Add a simulated transaction failure test for `SharafGamificationService::claimQuest` verifying `impact_score` and `sharaf_user_quests` roll back cleanly.

## 3. [Low] Harden `SharafRecordsController::byIssue` & HTTP 500 Error Sanitization
- **Target:** `xampp/htdocs/parlink_backend/api/Sharaf/SharafRecordsController.php`, `SharafGamificationController.php`
- **Action:**
  - In P1, scope `byIssue` so non-public records are only visible to accepted issue collaborators or reviewer/admin roles.
  - Replace `$e->getMessage()` in HTTP 500 responses with generic Persian error messages.
