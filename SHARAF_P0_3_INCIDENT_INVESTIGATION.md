# SHARAF P0.3 — Incident Investigation Report

**Date:** 2026-12-16  
**Status:** **VERIFIED WITH LIMITATIONS** (14-day log window clean; earlier window unlogged)

---

## 1. Log Coverage & Retention Window
- **Log Sources Inspected:** `/var/log/nginx/access.log`, `/var/log/nginx/access.log.1`, and rotated archives `/var/log/nginx/access.log.2.gz` through `/var/log/nginx/access.log.14.gz`.
- **Observed Coverage Window:** `2026-12-02 00:00:04 +0330` (oldest entry in `access.log.14.gz`) through `2026-12-16 14:37:13 +0330` (latest entry in `access.log`).
- **Exposure Window vs. Log Retention Gap:**
  - `NvidiaAiController.php.bak` had `MTIME=2026-11-27 14:46:16 +0330`.
  - `NvidiaAiController.php.bak_20261129` had `MTIME=2026-11-29 15:06:44 +0330`.
  - **Explicit Limitation:** Access logs for **2026-11-27 through 2026-12-01** are outside the 14-day Nginx rotation window and are no longer present on the server.

## 2. Search Results (`zgrep` Across All Available Access Logs)
- **Total Matches for `NvidiaAiController`:** `10`
- **Breakdown:** All 10 entries occurred on `2026-12-16 14:37:11–14:37:13 +0330` with HTTP status `404` and User-Agent `Python-urllib/3.14` (the P0.3 post-remediation verification probes).
- **Prior External Requests (`2026-12-02` to `2026-12-16`):** `0` matches found.
- **Conclusion:** While no external downloads were recorded during the available 14-day log window (`2026-12-02`–`2026-12-16`), unauthorized access during the unlogged 5-day window (`2026-11-27`–`2026-12-01`) **cannot be ruled out** (`VERIFIED WITH LIMITATIONS`). Therefore, the legacy credential must still be treated as potentially compromised.

## 3. Credential Revocation Status
- **Severity:** High
- **Status:** **OPERATOR ACTION REQUIRED**
- **Evidence:** Live `/parlink_backend/ai/` fails closed with HTTP `503` (`EMPTY` token in production config/env), but issuer/operator revocation across all external or legacy consumers cannot be independently verified by the agent.
- **Required Action:** Authorized operator must formally confirm revocation/retirement of the legacy proxy token and keep `/ai` fail-closed (`503`) or disabled unless explicitly replaced with a newly generated server-side secret.
