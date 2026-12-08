# Parlink — Development History (`CHANGES_MADE.md`)

> **Mandatory Rules:**
> 1. This file is an append-only permanent development log. Never delete or overwrite existing entries.
> 2. Every modification (code, configuration, database migration, documentation, deployment, or rollback) must be recorded in chronological order.
> 3. Git commits and production deployments are tracked explicitly and separately.

---

### Change #1

- **Date:** 2026-12-08 12:12 (+03:30)
- **Request:** Initial project analysis and creation of the four persistent project documentation files (`PROJECT_TREE.md`, `PROJECT_CONTEXT.md`, `CHANGES_MADE.md`, `DEPLOY_INFO.md`) under the Main Conversation project maintenance protocol.
- **Objective:** Inspect the entire `c:\Parlink` workspace, Git status, deployment scripts, local XAMPP configuration, and application source files without altering business logic, and establish the authoritative project documentation baseline.
- **Modified Files:** None.
- **Created Files:**
  - `c:\Parlink\PROJECT_TREE.md`
  - `c:\Parlink\PROJECT_CONTEXT.md`
  - `c:\Parlink\CHANGES_MADE.md`
  - `c:\Parlink\DEPLOY_INFO.md`
- **Deleted Files:** None.
- **Affected Modules:** Documentation only (covers `parlink`, `parlink_web`, `representatives`, `representatives_web`, `xampp/htdocs/parlink_backend`, `xampp/htdocs/admin`, `tools`, and local XAMPP configuration).
- **Technical Details:**
  - Inspected top-level directories, Flutter mobile/web packages, PHP backend routes (`index.php`), DI container (`bootstrap.php`), config/middleware/services/models, SQL schemas, Admin SPA (`admin/index.html`, `js/app.js`, `js/admin-api.js`), and deployment/ops scripts (`tools/deploy_backend.py`, `tools/configure_livekit_prod.py`, `tools/parlink-laws-rewriter/`).
  - Verified local XAMPP status: Apache (port 80) and MySQL (`127.0.0.1:3306`) are active, PHP CLI is `8.2.12`, and `http://127.0.0.1/parlink_backend/api/health` returned HTTP `200` (`{"success":true,"status":"ok","service":"parlink-api"}`).
  - Checked Git status across root `c:\Parlink` and subprojects: no `.git` repository is currently initialized in `c:\Parlink` or any subproject. Left uninitialized pending user authorization per PART 6.1.
- **Dependencies:** None.
- **Git Information:** Not committed — no Git repository initialized at `c:\Parlink` (`fatal: not a git repository`).
- **Tests:**
  - Read-only local health endpoint check (`curl.exe -sL http://127.0.0.1/parlink_backend/api/health`) — passed (`{"success":true,"status":"ok","service":"parlink-api","time":"2026-12-08T12:08:39+03:30"}`).
  - Local PHP version check (`php.exe -v`) — PHP 8.2.12 verified.
  - No code modifications were made; Flutter/PHP test suites were not executed during this read-only documentation phase.
- **Deployment:** Not Required.
- **Result:** Completed initial project analysis and created all four baseline documentation files without modifying any application source code or server state.

---

### Change #2

- **Date:** 2026-12-08 12:35 (+03:30)
- **Request:** "Fix all remaining" (resolve the remaining items identified in Change #1: Git initialization, deployment pre-overwrite backups, remote server config verification, hardcoded keys in source, and `.gitignore` exclusion of unrelated/legacy XAMPP artifacts).
- **Objective:** Initialize local Git version control safely, add automatic remote backup protection to `tools/deploy_backend.py`, remove hardcoded upstream AI/LiveKit keys from tracked source files, verify live server Nginx/PHP/config structure read-only, and synchronize documentation.
- **Modified Files:**
  - `c:\Parlink\tools\deploy_backend.py`
  - `c:\Parlink\tools\parlink-laws-rewriter\deploy_rewriter.py`
  - `c:\Parlink\xampp\htdocs\parlink_backend\config\config.php`
  - `c:\Parlink\xampp\htdocs\parlink_backend\services\GapGptClient.php`
  - `c:\Parlink\xampp\htdocs\parlink_backend\services\SharafAiService.php`
  - `c:\Parlink\xampp\htdocs\parlink_backend\api\Ai\NvidiaAiController.php`
  - `c:\Parlink\xampp\htdocs\parlink_backend\bootstrap.php`
  - `c:\Parlink\DEPLOY_INFO.md`
  - `c:\Parlink\PROJECT_CONTEXT.md`
  - `c:\Parlink\PROJECT_TREE.md`
  - `c:\Parlink\CHANGES_MADE.md`
- **Created Files:**
  - `c:\Parlink\.gitignore`
- **Deleted Files:** None.
- **Affected Modules:** Deployment tooling (`tools/`), Backend AI & Config (`parlink_backend/config/`, `api/Ai/`, `services/`), Version Control (`.gitignore`), and Project Documentation.
- **Technical Details:**
  - **Git Initialization & `.gitignore`:** Initialized Git repository at `c:\Parlink` (`master` branch) with `.gitignore` excluding `.deploy-secrets`, `DEPLOY_INFO.md`, `GapGPT API Key.txt`, `config.local.php`, `firebase-service-account.json`, `secrets.env`, XAMPP runtime binaries/DB data, unrelated `xampp/htdocs/goaltime/` and `htdocs/.env*` files, `uploads/`, `Majlis Laws.zst`, `Parlink.fig`, `_laws_restore.sql`, and Flutter/Node/Python build caches.
  - **Remote Pre-Overwrite Backups (`tools/deploy_backend.py`):** Added `backup_remote_files()` storing copies of existing target files in `/var/backups/parlinkapp/<YYYYMMDD_HHMMSS>_<backend|admin>/` (outside web root, `umask 077`) prior to SFTP overwrite in both `deploy()` and `deploy_admin()`, with an opt-out `--no-backup` flag.
  - **Hardcoded Key Removal:** Removed hardcoded `nvapi-` and `livekit` secrets from `config/config.php`, `GapGptClient.php`, `SharafAiService.php`, and `NvidiaAiController.php` (now passed `$config` from `bootstrap.php`), falling back to `config.local.php` or environment variables (`AI_UPSTREAM_KEY`, `LIVEKIT_*`); updated `deploy_rewriter.py` to read `BYNARA_API_KEY` from env or `.deploy-secrets`. Preserved `NvidiaAiController::DEFAULT_ACCESS_TOKEN` compatibility with `parlink/lib/features/sharaf/data/datasources/sharaf_api_client.dart`.
  - **Read-Only Server Probe:** Verified Ubuntu `24.04.4 LTS`, Nginx `/etc/nginx/sites-enabled/parlinkapp`, PHP `8.3.6-FPM`, `mysql`, `livekit` (`active`), `parlink-laws-rewriter.service` (`inactive`), remote `/var/www/parlinkapp/{app,reps,admin,parlink_backend}` layout, and production `config.local.php` key structure; updated `DEPLOY_INFO.md` accordingly.
- **Dependencies:** `parlink/lib/features/sharaf/data/datasources/sharaf_api_client.dart` (uses `/api/ai` `aiAccessToken`), `config/config.local.php` (local & production provide `ai.api_key` and `livekit` secrets).
- **Git Information:**
  - **Branch:** `master`
  - **Commit Hash:** `693685df7828d24ee9b7506f7be425a104a63c69`
  - **Commit Message:** `chore(project): initialize git repository, add deploy backups, and remove hardcoded keys`
  - **Note:** `CHANGES_MADE.md` was updated post-commit with the resulting commit hash per PART 6.2 step 11.
- **Tests:**
  - `php -l` on `config.php`, `GapGptClient.php`, `SharafAiService.php`, `NvidiaAiController.php`, `bootstrap.php` — all passed (`No syntax errors detected`).
  - PHP CLI bootstrap resolution check (`ai_key_len=70`, `lk_key_len=23`, `nvidia_key_len=70`) — passed.
  - `python -m py_compile` on `tools/deploy_backend.py` and `tools/parlink-laws-rewriter/deploy_rewriter.py` — passed (`PY_COMPILE_OK`).
  - `python tools/deploy_backend.py --help` and `--probe` — passed (`health:200`).
  - Local XAMPP `GET /api/health` (`200`) and `POST /api/ai` invalid token (`401`) — passed.
  - `git grep --cached` secret scan — verified zero leaked secrets in staged commit.
- **Deployment:** Waiting for Approval — local backend changes (`config/config.php`, `bootstrap.php`, `api/Ai/NvidiaAiController.php`, `services/GapGptClient.php`, `services/SharafAiService.php`) are verified locally; production has not been modified (`config/config.php` is skipped by default in `deploy_backend.py`).
- **Result:** Resolved all actionable remaining items from Change #1 cleanly, initialized Git, added deploy backup protection, removed hardcoded upstream keys, and updated project documentation.

---

### Change #3

- **Date:** 2026-12-08 13:49 (+03:30)
- **Request:** "یک بیلد بگیر از برنامه" / "دوباره بیلد بگیر" (Build the Parlink Android application).
- **Objective:** Verify static analysis and produce a fresh Android release APK (`app-release.apk`) from `parlink/` without altering application business logic.
- **Modified Files:**
  - `c:\Parlink\PROJECT_CONTEXT.md`
  - `c:\Parlink\CHANGES_MADE.md`
- **Created Files:** None (scratch Gradle init script stored outside repo in conversation scratch directory; build output written to ignored `parlink/build/`).
- **Deleted Files:** None.
- **Affected Modules:** Mobile Android build (`parlink/`) and Project Documentation.
- **Technical Details:**
  - Ran `flutter analyze --no-pub` on `parlink/` (`Flutter 3.50.2`, `Dart 3.14.2`): 0 compile errors; 339 lint/deprecation `info`/`warning` notices (mostly `package:flutter/material.dart` deprecation in Flutter 3.50.2).
  - Direct `flutter build apk --release` failed on `:gradle:compileKotlin` because `dl.google.com` timed out and `maven.aliyun.com` returned `502 Bad Gateway` for `google-services-4.4.2.jar`, and Flutter 3.50.2 rejected project Gradle `9.1.0` (`< 9.3.1`).
  - Built via `parlink/android/gradlew.bat assembleRelease` using a temporary Gradle `--init-script` pointing to `https://maven.myket.ir` plus `-PskipDependencyChecks=true` and `-Ptarget-platform=android-arm,android-arm64,android-x64`.
  - Produced `parlink/build/app/outputs/flutter-apk/app-release.apk` (`166,240,046` bytes, built `2026-12-08 13:47:33`).
- **Dependencies:** `parlink/` and embedded `representatives/` (`parlink_representatives`).
- **Git Information:** Committed documentation updates (`PROJECT_CONTEXT.md`, `CHANGES_MADE.md`) on branch `master`.
- **Tests:**
  - `flutter analyze --no-pub` (`c:\Parlink\parlink`) — 0 errors (339 info/warning lints).
  - Gradle `assembleRelease` — `BUILD SUCCESSFUL in 21m 45s` (706 tasks: 702 executed, 4 up-to-date).
  - Verified APK output exists at `parlink/build/app/outputs/flutter-apk/app-release.apk` (`166,240,046` bytes).
- **Deployment:** Not Required (client APK build; no server changes).
- **Result:** Successfully built a fresh release APK for `parlink` (`version 1.0.1+2`) without modifying application source code.


