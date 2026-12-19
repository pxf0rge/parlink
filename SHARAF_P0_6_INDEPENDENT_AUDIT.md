# SHARAF P0.6 — Independent Post-Migration Audit

**Audit Date:** 2026-12-16  
**Audited Commit:** `c819384c5abd0a85d988789972e8c8d0018891de` (`c819384`)  
**Mode:** Strictly Read-Only Independent Audit (No code, config, DB, or service modifications)

---

## 1. Executive Summary
An independent, read-only audit of the GapGPT-only migration across `parlink`, `representatives`, `parlink_backend`, and `admin` confirms that all active NVIDIA, Nemotron, and NProxy dependencies (`NvidiaAiController`, `/ai` routes, `nproxy.pxforge.workers.dev`, and `nvidia/nemotron-3.5-lightning-30b-a3b`) have been removed from active code and production runtime. All AI consumers route through `GapGptClient` (`https://api.gapgpt.app/v1`, model `gpt-4o-mini`) or share the centralized GapGPT configuration, and live production verification succeeded (`200` on `/v1/models`, `1.20s` Persian JSON response on `/v1/chat/completions`). One non-code gate remains `UNVERIFIED`: authoritative provider-side revocation of the legacy NVIDIA/NProxy credential (`LEGACY_NVIDIA_CREDENTIAL_REVOCATION = UNVERIFIED`).

## 2. Git Integrity (`VERIFIED`)
- **Branch:** `master`
- **Commit Verified:** `c819384c5abd0a85d988789972e8c8d0018891de` (`refactor(ai): remove nvidia/nproxy and migrate exclusively to gapgpt`) — 9 files changed, 278 insertions(+), 464 deletions(-), `NvidiaAiController.php` deleted, `GapGptMigrationTest.php` added.
- **Working Tree:** Zero modified tracked files. Untracked files consist only of prior audit/planning Markdown reports, `deploy-tooling/`, and `.docx` documents.

## 3. Deployment Integrity (`VERIFIED`)
- **Production File Hash Parity (`sha256sum`):**
  - `/var/www/parlinkapp/parlink_backend/services/GapGptClient.php`: **MATCH**
  - `/var/www/parlinkapp/parlink_backend/services/SharafAiService.php`: **MATCH**
  - `/var/www/parlinkapp/parlink_backend/config/config.php`: **MATCH**
  - `/var/www/parlinkapp/parlink_backend/bootstrap.php`: **MATCH**
  - `/var/www/parlinkapp/parlink_backend/index.php`: **MATCH**
- **Deleted Legacy Controller:** `/var/www/parlinkapp/parlink_backend/api/Ai/NvidiaAiController.php` confirmed **ABSENT** on production.
- **Production Config Structure (Redacted):** `enabled=true`, `provider=gapgpt`, `base_url=https://api.gapgpt.app/v1`, `model=gpt-4o-mini`, `key_status=SET_LEN_51_SK`.

## 4. AI Architecture Findings (`VERIFIED`)
- **4-Repo Scan (`parlink/lib`, `representatives/lib`, `parlink_backend`, `admin`):** Zero active NVIDIA, Nemotron, NProxy, OpenAI direct, or Anthropic references remain.
- **Remaining Matches Classification:**
  - `xampp/htdocs/parlink_backend/tests/SharafP0SecurityTest.php:11, 258, 259`: **Test fixture** asserting `NvidiaAiController.php` is removed.
  - `SHARAF_P0*.md` reports: **Inactive historical documentation**.
- **Centralization:** `GapGptClient` (`services/GapGptClient.php`) is the sole HTTP AI client; `SharafAiService` delegates directly to `GapGptClient`.

## 5. Complete AI Consumer Inventory

| Consumer | Entry Point | AI Client | Model | Authentication | Request | Response | Error Handling | Status |
|---|---|---|---|---|---|---|---|---|
| `LawTextRewriter` | Laws cron / rewriter (`bootstrap.php:491`) | `GapGptClient::chat` | `gpt-4o-mini` | `config['ai']['api_key']` / `GAPGPT_API_KEY` | System + law body messages | Rewritten Persian text | Throws `RuntimeException` (`AI_NOT_CONFIGURED` / `GAPGPT_*`) | **Verified** (code + client live) |
| `ReportTextRewriter` | Reports crawler (`bootstrap.php:507`) | `GapGptClient::chat` | `gpt-4o-mini` | Same | System + report body messages | Parsed summary/sections | Throws `RuntimeException`; local heading fallback if headings missing | **Verified** (code + client live) |
| `AiPerformanceReportService` | Rep performance API (`bootstrap.php:593`) | `GapGptClient::chatComplete` | `gpt-4o-mini` | Same | Prompt messages | JSON/text analysis (`?string`) | `chatComplete` logs & returns `null`; service falls back to DB stats | **Verified with limitations** |
| `RepNewsMonitorService` | Rep news monitor (`bootstrap.php:595`) | `GapGptClient::chatComplete` | `gpt-4o-mini` | Same | Prompt messages | JSON/text summary (`?string`) | `chatComplete` logs & returns `null`; service uses local RSS/DB | **Verified with limitations** |
| `LawHistoryService` | `LawHistoryController` (`bootstrap.php:775,892`) | `GapGptClient::chat` | `gpt-4o-mini` | Same | Law context + `maxTokens: 2400` | Historical analysis text | Catches `RuntimeException` & throws `AI_INVALID_HISTORY` | **Verified with limitations** |
| `LawChatService` | Law chat API (`bootstrap.php:785`) | `GapGptClient::chat` | `gpt-4o-mini` | Same | Law candidates + `maxTokens: 1500` | Persian chat answer | Catches `RuntimeException` & returns local law-search `fallbackAnswer()` | **Verified with limitations** |
| `SharafAiService` | `SharafAiController` (`/api/sharaf/ai/generate`) | `GapGptClient::chat` | `gpt-4o-mini` | Same | Policy structuring prompt + `maxTokens: 2000` | Structured JSON (`engine: gapgpt`) | Throws `RuntimeException(..., 503)` on failure (no fabricated fallback) | **Verified** (`GapGptMigrationTest`) |
| `SharafAiStudioScreen` | Flutter `parlink` Sharaf AI Studio | `SharafApiClient` -> `/api/sharaf/ai/generate` | Server-controlled | User Sharaf JWT | `{issue_id, mode, topic, text}` | Normalized draft (`engine ?? 'gapgpt'`) | Displays API error snackbar/state | **Verified** (`flutter analyze`) |

## 6. GapGPT Live Connectivity Evidence (`VERIFIED`)
Executed read-only on production using configured server credentials:
- `GET https://api.gapgpt.app/v1/models`: **HTTP `200`**, `0.07s`, `122` models returned.
- `POST https://api.gapgpt.app/v1/chat/completions` (`gpt-4o-mini`, Persian JSON prompt): **HTTP `200`**, `1.20s`, valid JSON `{ "status": "ok", "lang": "fa" }`.
- Invalid model (`invalid-audit-model-999`, `max_retries=0`): **HTTP `404`**, `0.39s`, `GAPGPT_ERROR: No available channel for model...` (no fallback).
- Invalid key (`sk-invalid-audit-probe-0000`, `max_retries=0`): **HTTP `401`**, `0.07s`, `GAPGPT_AUTH_FAILED` (no retry/fallback).

## 7. Error Handling & Retry Assessment (`VERIFIED WITH LIMITATIONS`)
- **Verified Implementation (`GapGptClient.php:57-128`):**
  - `max_retries` defaults to `2` (3 attempts total).
  - `401` / `403` and non-`429` `4xx` fail immediately without retry.
  - `429` and `5xx` retry with linear backoff (`1.0s`, `2.0s`); network/timeout/malformed JSON/empty content retry with linear backoff (`0.5s`, `1.0s`). No jitter is implemented.
- **Verified Runtime Behavior:** `401`, `404` invalid model, and `503` missing key verified live/locally.
- **Untested Behavior (`NOT TESTED`):** Synthetic `429`, `5xx`, TLS failure, DNS failure, and timeout runtime paths were inspected in code only (not triggered to avoid rate-limiting production or modifying code).
- **PHP Execution Limit Risk:** With `timeout_seconds = 60` and `max_retries = 2`, worst-case duration is `~183s`, which can exceed default web `max_execution_time` if upstream hangs repeatedly.

## 8. Fallback Behavior (`VERIFIED WITH LIMITATIONS`)
- `SharafAiService::buildHeuristicFallback()` is completely removed; failures throw `RuntimeException(..., 503)` and never fabricate AI answers.
- `LawChatService`, `AiPerformanceReportService`, and `RepNewsMonitorService` retain non-AI local database/RSS fallbacks (`fallbackAnswer()` / `null`) when GapGPT is unavailable; none call any secondary AI provider.

## 9. Credential Security (`VERIFIED` for GapGPT / `UNVERIFIED` for Legacy NVIDIA)
- **GapGPT Credential:** Stored in gitignored `config.local.php` (local & production) and `GAPGPT_API_KEY` env lookup; 0 matches in tracked Git files, Flutter assets, or logs.
- **Legacy NVIDIA Credential Incident:** `LEGACY_NVIDIA_CREDENTIAL_REVOCATION = UNVERIFIED`. Deleting `NvidiaAiController.php` and `/ai` routes prevents use via `parlinkapp.ir`, but authoritative issuer-side revocation of the legacy credential from Git history (`693685d`, `f80d44b`) is not evidenced.

## 10. Production Health (`VERIFIED`)
- `nginx`: `active`; `php8.3-fpm`: `active`.
- `php -l` on production `index.php`, `bootstrap.php`, `GapGptClient.php`, `SharafAiService.php`: `No syntax errors detected`.
- Live HTTP route checks:
  - `POST https://parlinkapp.ir/parlink_backend/ai/` -> `404 NOT_FOUND`
  - `POST https://parlinkapp.ir/parlink_backend/api/ai/` -> `404 NOT_FOUND`
  - `POST https://parlinkapp.ir/parlink_backend/api/sharaf/ai/generate` -> `401 UNAUTHORIZED`
  - `GET https://parlinkapp.ir/parlink_backend/api/sharaf/issues` -> `200 OK`
- Nginx error log tail shows zero Parlink 5xx errors after deployment.

## 11. Test Quality & Coverage (`VERIFIED WITH LIMITATIONS`)
- **`GapGptMigrationTest.php`:** `7 passed, 0 failed` (live GapGPT auth, Persian JSON, `401`, `503`, `404` invalid model, `chatComplete()`, `SharafAiService::generate()`).
- **`SharafP0SecurityTest.php`:** `16 passed, 0 failed`.
- **`flutter analyze` (`sharaf_ai_studio_screen.dart`):** `0` errors/warnings (1 deprecation `info`).
- **Gaps:** `429`, `5xx`, and timeout retries in `GapGptClient` are `NOT TESTED` at runtime; `LawTextRewriter`, `ReportTextRewriter`, `LawChatService`, and `LawHistoryService` were verified via `GapGptClient` integration and code inspection rather than individual end-to-end HTTP calls.

## 12. Discrepancies Found
1. **`SharafAiController::generate()` HTTP Status Mapping (`Minor`):** `SharafAiService` throws `RuntimeException(..., 503)` on GapGPT failure, but `SharafAiController.php:39` catches `Throwable` and always returns HTTP `500 AI_GENERATION_FAILED` instead of `503`.
2. **`LawTextRewriter` / `ReportTextRewriter` Key Check (`Minor`):** Lines 59/61 check `$this->config['ai']['api_key']` directly; if a deployment sets `GAPGPT_API_KEY` only in `$_ENV` without `config.php` picking it up, those two classes would throw `AI_NOT_CONFIGURED` before reaching `GapGptClient`.

## 13. Unverified Requirements & Remaining Risks
- `LEGACY_NVIDIA_CREDENTIAL_REVOCATION = UNVERIFIED` (operator/issuer confirmation required).
- Synthetic `429` / timeout / malformed-JSON retry paths (`NOT TESTED`).
- Linear retry backoff without jitter and potential `> 60s` cumulative request duration under repeated timeouts.

---

## Independent Gate Evaluation (G1–G8)

| Gate | Requirement | Status |
|---|---|---|
| **G1** | No active NVIDIA/Nemotron/NProxy dependency | **VERIFIED** |
| **G2** | All AI consumers use centralized GapGPT | **VERIFIED** |
| **G3** | Production GapGPT authentication works | **VERIFIED** |
| **G4** | Production deployment matches expected source | **VERIFIED** |
| **G5** | No credential exposure | **VERIFIED** |
| **G6** | AI failures are handled honestly and safely | **VERIFIED WITH LIMITATIONS** |
| **G7** | No critical regression | **VERIFIED** |
| **G8** | Previous NVIDIA credential revocation is verified | **UNVERIFIED** |

## Final Decision: **CONDITIONAL GO**
Core GapGPT architecture, deployment parity, live production authentication (`200` on `/v1/models` and `1.20s` on `/v1/chat/completions`), and security isolation (G1–G7) are **VERIFIED**. P1 can begin **conditionally** once the operator records confirmation that the legacy NVIDIA/NProxy credential from historical commits (`693685d`, `f80d44b`) has been revoked/retired (G8).
