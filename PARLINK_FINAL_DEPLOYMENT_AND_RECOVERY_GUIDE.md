# Parlink — Final Deployment and Recovery Guide

**Release:** `1.0.1+2` — branch `worca-cc/worca-final-project-closure-handover-retirement-45f06a34`
**Date:** 2026-12-19
**Secrets:** none in this document.

---

## 1. Safe deployment (production deployments are out of scope for this release)

No production deployment, data write, or config change is performed as part of this release. When the owner deploys, follow this procedure:

1. **Test locally first.** Run the Flutter suite (`flutter test` from `parlink/`), the Sharaf management test file, `flutter analyze --no-pub` on any changed Dart file, and the Admin Node suite (`node --test xampp/htdocs/admin/tests/sharaf_workgroups.test.mjs`).
2. **Back up before overwriting.** Back up the production application directory and the MySQL database (`mysqldump` or XAMPP backup) before any file is overwritten.
3. **Use the deployment tool.** Run `tools/deploy_backend.py` for selective file deploy. It:
   - deploys only selected files (not a blind tree overwrite),
   - creates pre-overwrite backups under `/var/backups/parlinkapp`,
   - **never overwrites `config.local.php`** (production secrets stay intact),
   - skips gitignored/runtime artifacts (`uploads/`, caches, `.env*`).
4. **No `git push`.** This repository must not be pushed or force-pushed unless explicitly requested. History is never rewritten.
5. **Post-deploy smoke.** Hit `http://<host>/parlink_backend/api/health` → expect `{"success":true,"status":"ok","service":"parlink-api"}`. Run Admin auth-boundary tests. Verify Flutter build still assembles (`flutter build apk --release` / `flutter build web --release`).

**Migration gate:** back up the database before every migration. Run migrations against a fresh isolated database first and confirm the expected table count (138 total; 26 Sharaf tables in `database/sharaf_schema.sql`) before touching production.

## 2. Back up / restore Production

### Backup verification (already scripted + cron-installed)

- File backups: verify with `sha256sum -c <checksum-file>`.
- Archives: verify integrity with `gzip -t <archive.gz>`.
- Database dumps: verify table count — expect **138 tables** (`SHOW TABLES;`), including the 26 Sharaf tables from `database/sharaf_schema.sql`.
- Rotation: same-disk only, 14-day cleanup (cleanup inspected, first scheduled run not yet observed here).
- **Off-site backup: none configured.** Same-disk backups only — owner action to add off-site/off-host copies.

### Restore procedure

1. Restore application files from the latest verified backup.
2. Restore the database into a **fresh isolated database first** (never directly into production on the first attempt).
3. Verify: table count == 138; `curl http://<host>/parlink_backend/api/health` → HTTP 200 `{"success":true,"status":"ok",...}`; Admin login smoke test.
4. Only after isolated verification, promote to production. Rollback = restore the pre-change backup (files + database).

## 3. Rollback

- File-level rollback: restore files from the `/var/backups/parlinkapp` pre-overwrite backup created by `tools/deploy_backend.py`.
- Schema migration rollback: restore the pre-migration database backup; there are no forward-only destructive migrations in this release (no schema/wire changes at all).
- Config: `config.local.php` is never touched by deployment, so it remains valid across rollbacks.

## 4. Environment notes

- Local backend: PHP 8.2.12 (XAMPP), MySQL `127.0.0.1:3306`, database `parlink`.
- Production backend: PHP 8.3-FPM behind NGINX at `parlinkapp.ir/parlink_backend`.
- Flutter: 3.50.2 / Dart 3.14.2; Gradle 9.3.1, AGP 9.1.1, `maven.mycket.ir` mirror; hosts where `dl.google.com` times out need `~/.gradle/init.d/myket-mirror.gradle`.
- Release APK signing currently uses `signingConfigs.getByName("debug")`; a production keystore is required before any store release (owner action, TODO in `android/app/build.gradle`).
