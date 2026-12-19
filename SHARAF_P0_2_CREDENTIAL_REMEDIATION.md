# SHARAF P0.2 — AI Credential Remediation Report

**Date:** 2026-12-16  
**Scope:** AI Credential Revocation, Production AI Configuration, Secret Exposure Audit, and Regression Verification  
**Rule Compliance:** Zero secret values printed; no automatic credential creation; no Git history rewrite.

---

## 1. Credential Revocation & Nature of the Exposed Token
- **Type:** The credential previously embedded in `SharafApiClient::aiAccessToken` and `NvidiaAiController::DEFAULT_ACCESS_TOKEN` was a **Parlink AI proxy access token** authenticating callers to `/ai`, `/ai/`, `/api/ai`, and `/api/ai/` (separate from the upstream `AI_UPSTREAM_KEY` used to call `nproxy.pxforge.workers.dev/v1/chat/completions`).
- **Revocation Status:** **UNVERIFIED** (with active endpoint fail-closed).
  - Live production probe (`POST https://parlinkapp.ir/parlink_backend/ai/` with an invalid probe token) returned **HTTP `503`**: `{"status":"error","message":"Service Unavailable: AI access token is not configured"}`.
  - Because `NvidiaAiController` has no fallback constant and production `config.local.php` / PHP env have no proxy token configured, the old token is **rejected (`503`)** on the live endpoint.
  - However, external revocation across any other potential consumers, prior distributed APK builds, or historical Git commits (`693685d`, `f80d44b`) cannot be independently verified as purged/revoked.

## 2. Production AI Configuration & Routes Audit
- **AI Routes in `parlink_backend/index.php`:**
  1. `POST /ai`, `/ai/`, `/api/ai`, `/api/ai/` -> `NvidiaAiController::handleChat()` — **Fail-Closed (`503`)**, `proxy_access_token` is `EMPTY`.
  2. `POST /api/sharaf/ai/generate`, `GET /api/sharaf/ai/saved-drafts`, `DELETE /api/sharaf/ai/saved-drafts/{id}` -> `SharafAiController` -> `SharafAiService` — Protected by `$sharafAuthMiddleware->handle(...)` (`401`), uses server-side `AI_UPSTREAM_KEY` / `config['ai']['api_key']` only, no hardcoded keys.
  3. `GapGptClient::chat()` — Reads `AI_UPSTREAM_KEY` / `config['ai']['api_key']` only; throws `AI_API_KEY_NOT_CONFIGURED` if empty; no hardcoded keys.
- **Operator Procedure (If `/ai` Proxy Is Needed Later):**
  1. An authorized operator generates a new cryptographically random token out-of-band.
  2. Set `$config['ai']['proxy_access_token']` in `/var/www/parlinkapp/parlink_backend/config/config.local.php` (never in tracked Git files, Flutter, JS, or API responses).
  3. If `/ai` proxy routes are no longer needed, keep `proxy_access_token` unset (fail-closed `503`) or remove those 4 route registrations in `index.php`.

## 3. Secret Exposure Audit (Local, Git History, Production Webroot & Logs)
- **Active Source Code (`parlink/lib`, `representatives/lib`, `parlink_backend`, `admin`):** **VERIFIED CLEAN** — 0 hardcoded `parlink_sec_` / `DEFAULT_ACCESS_TOKEN` / `aiAccessToken` matches.
- **Git History:** `693685d` and `f80d44b` contain the legacy token (retained per rule against rewriting Git history; resolved by endpoint fail-closed state and operator rotation).
- **Production Logs (`/var/log/nginx`, `/var/log/apache2`, `/var/log/php*`):** **VERIFIED CLEAN** — 0 matches.
- **Production Webroot Backup Files (`HIGH` Finding):**
  - **Evidence:** Two backup files on production still contain the legacy token on line 12:
    - `/var/www/parlinkapp/parlink_backend/api/Ai/NvidiaAiController.php.bak`
    - `/var/www/parlinkapp/parlink_backend/api/Ai/NvidiaAiController.php.bak_20261129`
  - **Required Operator Action:** Delete or move both `.bak*` files outside the webroot (`/var/backups/parlinkapp/`).

## 4. Regression Verification Results
- **Local Runtime Subprocess Tests (`NvidiaAiController::handleChat()`):**
  - Unconfigured token (`PARLINK_AI_ACCESS_TOKEN=""`, `AI_ACCESS_TOKEN=""`) -> `{"status":"error","message":"Service Unavailable: AI access token is not configured"}` (HTTP `503`, no default token used, no secret in output).
  - Configured dummy token + wrong Bearer token -> `{"status":"error","message":"Unauthorized: Invalid access token"}` (HTTP `401`, no secret in output).
- **Production Endpoint Probe (`POST https://parlinkapp.ir/parlink_backend/ai/`):**
  - Returned HTTP `503` `Service Unavailable: AI access token is not configured` with zero secret leakage.
- **Automated Suite (`SharafP0SecurityTest.php`):** `16 passed, 0 failed`.
