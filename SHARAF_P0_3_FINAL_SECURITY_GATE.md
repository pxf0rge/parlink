# SHARAF P0.3 — Final Security Gate

**Date:** 2026-12-16  
**Baseline:** Commit `e30d1ec` + Production Hardening (`2026-12-16`)

---

## Final GO / NO-GO Checklist

| Requirement | Status | Evidence |
| :--- | :--- | :--- |
| 1. Both exposed files are outside the web root | **VERIFIED** | Removed from `/var/www/parlinkapp/parlink_backend/api/Ai/`; only `NvidiaAiController.php` remains. |
| 2. Secure forensic copies are preserved | **VERIFIED** | Preserved in `/var/backups/parlinkapp/security_incident/` (`chmod 700` dir, `chmod 600` files) with verified matching `SHA-256` hashes. |
| 3. Original HTTP paths cannot expose their contents | **VERIFIED** | `HEAD` & `GET` on both paths and `.php~`, `.orig`, `.save` variants return HTTP `404` (`LEAK: False`); Nginx deny rule active. |
| 4. No other known public copy remains | **VERIFIED** | `find /var/www/parlinkapp -name "*NvidiaAiController*"` and `grep -rn "parlink_sec_" /var/www/parlinkapp` returned `0` extra copies/matches. |
| 5. Old credential has been revoked by its issuer, with evidence | **OPERATOR ACTION REQUIRED** | Endpoint fails closed (`503`), and 14-day logs show 0 external hits, but `2026-11-27`–`2026-12-01` is unlogged and formal issuer/operator revocation confirmation is not yet recorded. |
| 6. No insecure fallback credential exists | **VERIFIED** | `NvidiaAiController`, `SharafAiService`, `GapGptClient`, and Flutter repos contain 0 hardcoded fallback tokens. |
| 7. Production AI remains fail-closed unless explicitly authorized | **VERIFIED** | `POST https://parlinkapp.ir/parlink_backend/ai/` returns HTTP `503`. |

---

## Final Recommendation for Starting P1: **NO-GO**

Criteria 1–4, 6, and 7 are **VERIFIED**, and webroot exposure is fully remediated. However, per Criterion 5 (*"The old credential has been revoked by its issuer, with evidence. If any requirement remains unresolved, recommend NO-GO"*), P1 remains **NO-GO** until the authorized operator formally confirms revocation/retirement of the legacy AI proxy credential (especially given the unlogged `2026-11-27`–`2026-12-01` window).
