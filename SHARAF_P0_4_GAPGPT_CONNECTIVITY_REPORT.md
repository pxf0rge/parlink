# SHARAF P0.4 — Production GapGPT Integration & Connectivity Verification Report

**Date:** 2026-12-16  
**Mode:** Read-Only Verification (No code or config modifications; no secrets printed)

---

## 1. Configuration Status
- **Source Inspected:** `xampp/htdocs/parlink_backend/services/GapGptClient.php` + production `config/config.php` & `config/config.local.php` (redacted read-only check).
- **`GapGptClient` Configuration Resolution (`GapGptClient.php:27-44`):**
  - Reads `$this->config['ai']['api_key']`, `base_url`, and `model`.
  - If `api_key` is empty or starts with `sk-`, or if `base_url` is empty or contains `gapgpt.app`, it overrides them with `AI_UPSTREAM_KEY` / `AI_UPSTREAM_URL` (default `https://nproxy.pxforge.workers.dev/v1`, model `nvidia/nemotron-3.5-lightning-30b-a3b`).
  - Fails with `RuntimeException('AI_API_KEY_NOT_CONFIGURED')` if no key is resolved.
- **Production Configuration Observed (Redacted):**
  - `cfg_enabled=true`
  - `cfg_provider=nvidia_nemotron`
  - `cfg_base_url=https://nproxy.pxforge.workers.dev/v1`
  - `cfg_model=nvidia/nemotron-3.5-lightning-30b-a3b`
  - `cfg_api_key_status=SET_LEN_70_NON_SK` (valid 70-char non-`sk-` key present in `config.local.php`)
  - `env_AI_UPSTREAM_KEY=EMPTY`, `env_AI_UPSTREAM_URL=EMPTY`
- **Status:** **VERIFIED** (configured via server-side `config.local.php`, separate from `NvidiaAiController`'s `proxy_access_token`).

## 2. Actual Application Integration & Call Chain
- **Direct `GapGptClient` Callers (`bootstrap.php`):**
  - `LawTextRewriter` (`bootstrap.php:491`)
  - `ReportTextRewriter` (`bootstrap.php:507`)
  - `AiPerformanceReportService` (`bootstrap.php:593`)
  - `RepNewsMonitorService` (`bootstrap.php:595`)
  - `LawChatService` (`bootstrap.php:785`)
  - `LawHistoryController` / `LawHistoryService` (`bootstrap.php:892`)
- **`SharafAiService` (`services/SharafAiService.php`):**
  - `SharafAiService` (used by `SharafAiController` for `POST /api/sharaf/ai/generate`) does **not** instantiate `GapGptClient`.
  - Instead, `SharafAiService::resolveAiConfig()` (lines 364–393) and `callUpstreamLlm()` (lines 231+) read the **same** `$config['ai']` settings (`api_key`, `base_url`, `model`) and call `https://nproxy.pxforge.workers.dev/v1/chat/completions` (`nvidia/nemotron-3.5-lightning-30b-a3b`) directly via cURL, falling back to `buildHeuristicFallback()` if upstream fails.
- **Note on Naming:** Although the class is named `GapGptClient`, both `GapGptClient` and `SharafAiService` are actively configured for `nvidia_nemotron` at `https://nproxy.pxforge.workers.dev/v1` (legacy `gapgpt.app` endpoints and `sk-` keys are explicitly bypassed in code).

## 3. Provider Connectivity & Runtime Test Result
- **Test Executed:** Instantiated `\Parlink\Services\GapGptClient($cfg)` directly on production via PHP CLI and invoked:
  `$client->chat([['role' => 'user', 'content' => 'Reply with OK only.']], null, 16);`
- **Confirmation of Isolation:** Test called `GapGptClient::chat()` directly and did **not** touch `NvidiaAiController` or `/ai/` (which remain fail-closed with HTTP `503`).
- **Runtime Output:**
  - `LIVE_TEST=OK`
  - `LIVE_REPLY_LEN=2`
  - `LIVE_REPLY_PREVIEW=OK`
- **Status:** **VERIFIED** (live end-to-end upstream completion succeeded).

## 4. Impact of Recent P0 Changes
- Commit `e30d1ec` modified only `NvidiaAiController.php`, Sharaf controllers/services/models, database migration/schema files, and Flutter `SharafApiClient`.
- `GapGptClient.php`, `SharafAiService.php`, `bootstrap.php`, and production `config.local.php` were untouched; `GapGptClient` remains fully operational.

## 5. Remaining Limitations
- The live test verified `GapGptClient::chat()` directly with a minimal prompt; `SharafAiService::generate()` (which uses its own cURL helper in `callUpstreamLlm()` against the same `$config['ai']` endpoint/key) was verified by code inspection rather than a separate HTTP `POST /api/sharaf/ai/generate` call to avoid creating/modifying user records in production.
- `GapGptClient` is a legacy class name pointing to `https://nproxy.pxforge.workers.dev/v1` (`nvidia_nemotron`), not `gapgpt.app`.
