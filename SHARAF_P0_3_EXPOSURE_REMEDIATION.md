# SHARAF P0.3 — Production Backup Exposure Remediation

**Date:** 2026-12-16  
**Host:** `srv5856293126` (`parlinkapp.ir`)  
**Status:** **VERIFIED** (webroot exposure removed, forensic copies preserved, defense-in-depth active)

---

## 1. Exposed Backup Files — Forensic Preservation & Removal
- **Severity:** High
- **Exact Affected Paths:**
  1. `/var/www/parlinkapp/parlink_backend/api/Ai/NvidiaAiController.php.bak`
  2. `/var/www/parlinkapp/parlink_backend/api/Ai/NvidiaAiController.php.bak_20261129`
- **Pre-Remediation Evidence:**
  - `NvidiaAiController.php.bak`: `SIZE=4767`, `MODE=644`, `OWNER=www-data:www-data`, `MTIME=2026-11-27 14:46:16 +0330`, `SHA-256=fe7f215a35a67b9fb512ae3e9324e785fa162690b2486ca8a951c6e22aa7326f`
  - `NvidiaAiController.php.bak_20261129`: `SIZE=5758`, `MODE=644`, `OWNER=www-data:www-data`, `MTIME=2026-11-29 15:06:44 +0330`, `SHA-256=2339ac490d89ecd8242bb0f7a14583c74b8c930a0386ffebdbd58284aaa3812d`
  - Disk availability before move: `32G` free on `/` (`/var/backups`).
- **Remediation Performed:**
  - Created restricted directory `/var/backups/parlinkapp/security_incident/` (`chmod 700`, `root:root`).
  - Copied both files preserving timestamps (`cp -p`), restricted permissions (`chmod 600`), verified identical `SHA-256` hashes, and removed the original webroot files.
- **Verification Method:**
  - `ls -la /var/www/parlinkapp/parlink_backend/api/Ai/` confirmed only `NvidiaAiController.php` remains.
  - `HEAD` and `GET` requests against both original URLs plus `.php~`, `.php.orig`, and `.php.save` variants all returned **HTTP `404`** (`LEN: 0` on HEAD, `LEN: 77` on GET, `LEAK: False`).
- **Remaining Limitations:** None for webroot file removal.

## 2. Defense-in-Depth Web Server Hardening
- **Severity:** Medium
- **Exact Affected Component:** `/etc/nginx/sites-enabled/parlinkapp`
- **Evidence:** Previous config blocked dotfiles (`location ~ /\.`) but did not block `.bak`, `.bak_*`, `.orig`, `.save`, `.swp`, `.tmp`, `.sql`, `.log`, `.ini`, `.conf`, or `~` suffixes.
- **Remediation Performed:**
  - Saved pre-change backup to `/var/backups/parlinkapp/nginx_parlinkapp.conf.pre_p03`.
  - Added narrowly scoped deny rule:
    `location ~* (\.(bak|bak_[0-9a-z_-]+|orig|save|swp|swo|tmp|sql|log|ini|conf)|~)$ { deny all; return 404; }`
  - Validated with `nginx -t` and reloaded Nginx (`systemctl reload nginx`).
- **Verification Method:**
  - `GET https://parlinkapp.ir/parlink_backend/api/sharaf/issues` -> HTTP `200` (legitimate API unaffected).
  - `POST https://parlinkapp.ir/parlink_backend/ai/` -> HTTP `503` (fail-closed preserved).
  - `HEAD`/`GET` on all 5 backup/temp URL patterns -> HTTP `404`.
- **Remaining Limitations:** None.

## 3. Additional Webroot & Repository Secret Scan
- **Severity:** Info
- **Evidence:**
  - `find /var/www/parlinkapp -name "*NvidiaAiController*"` returned only `/var/www/parlinkapp/parlink_backend/api/Ai/NvidiaAiController.php`.
  - `grep -rn "parlink_sec_" /var/www/parlinkapp` returned `0` matches (`WEBROOT_SECRET_MATCHES=0`).
  - Active repositories (`parlink/lib`, `representatives/lib`, `parlink_backend`, `admin`) remain clean (`0` hardcoded matches).
- **Remaining Limitations:** Pre-migration DB dump `/var/backups/parlinkapp/sharaf_p0_pre_migration_20261216_013242.sql` and forensic copies in `/var/backups/parlinkapp/security_incident/` are stored outside webroot under `root`-restricted `/var/backups/parlinkapp/`.
