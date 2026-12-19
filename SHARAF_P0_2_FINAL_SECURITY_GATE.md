# SHARAF P0.2 — Final Security Gate

**Date:** 2026-12-16  
**Audited Baseline:** Commit `e30d1ec` + Production Read-Only Verification

---

## Security Gate Checklist

| Gate Criterion | Status | Evidence |
| :--- | :--- | :--- |
| Active source code free of hardcoded AI credentials | **VERIFIED** | `parlink`, `representatives`, `parlink_backend`, `admin` scans show 0 hardcoded AI secrets. |
| Missing AI credentials fail closed (`503`) with no fallback | **VERIFIED** | Local runtime test + live `POST https://parlinkapp.ir/parlink_backend/ai/` probe both return HTTP `503`. |
| Production logs free of exposed AI token | **VERIFIED** | Read-only grep across `/var/log/nginx`, `/var/log/apache2`, `/var/log/php*` returned 0 matches. |
| No credentials exposed in API responses | **VERIFIED** | Verified across `NvidiaAiController`, `SharafAiController`, and `SharafWorkspaceController`. |
| Production webroot free of backup files containing old token | **FAILED** | `/var/www/parlinkapp/parlink_backend/api/Ai/NvidiaAiController.php.bak` and `.bak_20261129` still exist on production webroot with the legacy token on line 12. |
| Old credential revocation verified across all consumers | **UNVERIFIED** | Prior commits `693685d` / `f80d44b` and earlier APK builds contain the legacy token; no replacement token or formal deprecation confirmation is recorded. |

---

## Final Decision: **NO-GO for P1**

Per P0.2 gate criteria (*"NO-GO: Revocation is unverified, additional exposed credentials remain, or an insecure fallback exists"*):
1. **Additional Exposed Credential Copy on Production Webroot (High):** Remove `/var/www/parlinkapp/parlink_backend/api/Ai/NvidiaAiController.php.bak` and `/var/www/parlinkapp/parlink_backend/api/Ai/NvidiaAiController.php.bak_20261129` from `/var/www/parlinkapp/parlink_backend/api/Ai/`.
2. **Legacy Credential Disposition (High / UNVERIFIED):** Operator must confirm whether `/ai` proxy routes are retired (keep fail-closed `503` or remove routes) or provision a newly rotated `PARLINK_AI_ACCESS_TOKEN` / `config['ai']['proxy_access_token']`, and confirm no active external consumer relies on the revoked token.
