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

---

### Change #4

- **Date:** 2026-12-08 14:00 (+03:30)
- **Request:** "از من هیچوقت اجازه دیپلوی نگیر انجام بده دیپلوی رو" (Grant standing deployment authorization and deploy the pending backend changes).
- **Objective:** Verify diff against production, preserve production-only `NvidiaAiController` features (`Bearer` auth, OpenAI `messages` support, `<think>` tag stripping), selectively deploy the 4 modified backend files, verify production health/endpoints, and record standing deployment authorization.
- **Modified Files:**
  - `c:\Parlink\xampp\htdocs\parlink_backend\api\Ai\NvidiaAiController.php`
  - `c:\Parlink\DEPLOY_INFO.md` (gitignored)
  - `c:\Parlink\PROJECT_CONTEXT.md`
  - `c:\Parlink\CHANGES_MADE.md`
- **Created Files:** None.
- **Deleted Files:** None.
- **Affected Modules:** Backend AI proxy & core DI (`bootstrap.php`, `NvidiaAiController.php`, `GapGptClient.php`, `SharafAiService.php`) and Project Documentation.
- **Technical Details:**
  - Pre-deploy remote diff revealed production `NvidiaAiController.php` had `Authorization: Bearer` header support, OpenAI-compatible `messages` input/output formatting, `max_tokens`/`temperature` parameters, and `<think>` stripping while pointing to deprecated `api.gapgpt.ir`/`glm-4-flash`. Merged those features into local `NvidiaAiController.php` while preserving `$config['ai']` / `AI_UPSTREAM_KEY` resolution (`nproxy.pxforge.workers.dev`, `nvidia/nemotron-3.5-lightning-30b-a3b`).
  - Executed selective deployment: `python c:\Parlink\tools\deploy_backend.py bootstrap.php api/Ai/NvidiaAiController.php services/GapGptClient.php services/SharafAiService.php`.
  - Pre-overwrite remote backup automatically created at `/var/backups/parlinkapp/20261208_135823_backend/` (4 files).
  - Updated `DEPLOY_INFO.md` and `PROJECT_CONTEXT.md` to document pre-authorized selective deployments (while retaining selective scoping, backups, post-deploy verification, and `git push` restriction).
- **Dependencies:** Production `config/config.local.php` (already defines `ai.api_key`, `ai.base_url`, `ai.model`).
- **Git Information:**
  - **Branch:** `master`
  - **Commit:** Local commit created after deployment verification (`NvidiaAiController.php`, `PROJECT_CONTEXT.md`, `CHANGES_MADE.md`).
- **Tests & Post-Deployment Verification:**
  - Local `php -l` on `NvidiaAiController.php` — passed.
  - Local XAMPP `POST /api/ai` Bearer auth empty-body (`HTTP 400`) and invalid token (`HTTP 401`) — passed.
  - Remote `php -l` on all 4 deployed files (`bootstrap.php`, `NvidiaAiController.php`, `GapGptClient.php`, `SharafAiService.php`) — passed (`No syntax errors detected`).
  - Remote services (`nginx`, `php8.3-fpm`, `mysql`) — all `active`; remote backup files verified in `/var/backups/parlinkapp/20261208_135823_backend/`.
  - Production HTTPS checks: `GET /api/health` (`HTTP 200`), `POST /api/ai` invalid token (`HTTP 401`), `POST /api/ai` Bearer header empty payload (`HTTP 400`) — all passed.
- **Deployment:** **Deployed Successfully** (`parlinkapp.ir:/var/www/parlinkapp/parlink_backend/` — 4 files selectively deployed and verified).
- **Result:** Merged production AI proxy capabilities safely, selectively deployed all 4 backend files with automatic backup, verified production health/endpoints, and recorded standing deployment authorization.

---

### Change #5

- **Date:** 2026-12-08 14:30 (+03:30)
- **Request:** Fix why direct `flutter build apk` in `C:\Parlink\parlink` failed on `:gradle:compileKotlin` (`Could not find com.android.tools.build:gradle:9.1.1`).
- **Objective:** Enable plain `flutter build apk` (with no extra flags or `--init-script`) to resolve Gradle/Android artifacts reliably in this network environment and pass Flutter `3.50.2` dependency version validation.
- **Modified Files:**
  - `c:\Parlink\parlink\android\settings.gradle.kts`
  - `c:\Parlink\parlink\android\build.gradle.kts`
  - `c:\Parlink\parlink\android\gradle\wrapper\gradle-wrapper.properties`
  - `c:\Parlink\PROJECT_CONTEXT.md`
  - `c:\Parlink\CHANGES_MADE.md`
- **Created Files:**
  - `C:\Users\Administrator\.gradle\init.d\myket-mirror.gradle` (host-level Gradle user init script outside the repository; does not modify Flutter SDK files)
- **Deleted Files:** None.
- **Affected Modules:** Android Gradle Build Configuration (`parlink/android/`) and Project Documentation (`PROJECT_CONTEXT.md`, `CHANGES_MADE.md`).
- **Technical Details:**
  - Diagnosed why `flutter build apk` failed: Flutter `3.50.2` (`C:\Windows\flutter\packages\flutter_tools\gradle\settings.gradle.kts`) enforces `RepositoriesMode.FAIL_ON_PROJECT_REPOS` with only `google()` and `mavenCentral()` and compiles against `com.android.tools.build:gradle:9.1.1`, while `dl.google.com` timed out and `maven.aliyun.com` returned `502 Bad Gateway` / timeouts. Additionally, project Gradle (`9.1.0`) and AGP (`9.0.1`) were below Flutter `3.50.2` minimums (`9.3.1` / `9.1.1`).
  - Added host-level Gradle init script `C:\Users\Administrator\.gradle\init.d\myket-mirror.gradle` injecting `https://maven.myket.ir` into `dependencyResolutionManagement.repositories` (scoped strictly to `settings.settingsDir.name == "gradle"`, avoiding `FAIL_ON_PROJECT_REPOS` conflict on the app build), `pluginManagement.repositories`, and root `beforeProject` repositories.
  - Updated `parlink/android/settings.gradle.kts` to place `https://maven.myket.ir` first in `pluginManagement.repositories`, remove `maven.aliyun.com`, and upgrade `com.android.application` from `9.0.1` to `9.1.1` and `org.jetbrains.kotlin.android` from `2.3.20` to `2.4.10`.
  - Updated `parlink/android/build.gradle.kts` to place `https://maven.myket.ir` first in `buildscript.repositories` and `allprojects.repositories` and remove `maven.aliyun.com`.
  - Updated `parlink/android/gradle/wrapper/gradle-wrapper.properties` `distributionUrl` from `gradle-9.1.0-all.zip` to `gradle-9.3.1-all.zip` (cached locally in `%USERPROFILE%\.gradle\wrapper\dists\gradle-9.3.1-all`).
- **Dependencies:** Depends on `https://maven.myket.ir` mirror availability and host init script `C:\Users\Administrator\.gradle\init.d\myket-mirror.gradle` when `dl.google.com` is unreachable.
- **Git Information:**
  - **Branch:** `master`
  - **Commit:** Local commit created after build verification (`parlink/android/settings.gradle.kts`, `parlink/android/build.gradle.kts`, `parlink/android/gradle/wrapper/gradle-wrapper.properties`, `PROJECT_CONTEXT.md`, `CHANGES_MADE.md`).
- **Tests:**
  - Mirror availability `curl.exe -sI` checks on `maven.myket.ir` (`com.android.application` `9.1.1` and `org.jetbrains.kotlin.android` `2.4.10` markers) and `repo.maven.apache.org` (`2.4.10` marker) — all returned `HTTP/1.1 200 OK`.
  - Direct `flutter build apk` in `C:\Parlink\parlink` (no extra flags) — exited `0` (`Running Gradle task 'assembleRelease'... 842.3s`), producing `C:\Parlink\parlink\build\app\outputs\flutter-apk\app-release.apk` (`165,474,818` bytes, `157.8MB`, modified `2026-12-08 14:29:14`).
- **Deployment:** Not Required (client build configuration & documentation only; no server/backend changes).
- **Result:** Resolved `:gradle:compileKotlin` artifact resolution failure and Flutter `3.50.2` Gradle/AGP version check; `flutter build apk` now runs and succeeds directly.

---

### Change #6

- **Date:** 2026-12-08 18:12 (+03:30)
- **Request:** Fix duplicate email error during profile completion ("هنگام تکمیل پروفایل، اگر ایمیل را تکراری وارد کنیم می نویسه درخواست ناموفق بود، باید بنویسه که این ایمیل قبلا استفاده شده ... برای بخش نمایندگان هم وجود دارد", `SQLSTATE[23000]: Integrity constraint violation: 1062 Duplicate entry ... for key 'users.uq_users_email'`).
- **Objective:** Ensure both citizen and representative profile/registration endpoints return HTTP `409` with `'این ایمیل قبلاً استفاده شده است.'` when a duplicate email hits `users.uq_users_email`, prevent the representatives app from mutating local store state on server rejection, and deploy the backend fix selectively to production.
- **Modified Files:**
  - `c:\Parlink\xampp\htdocs\parlink_backend\api\auth\AuthController.php`
  - `c:\Parlink\representatives\lib\presentation\profile\edit_profile_page.dart`
  - `c:\Parlink\CHANGES_MADE.md`
- **Created Files:** None.
- **Deleted Files:** None.
- **Affected Modules:** Backend Profile & Auth APIs (`api/profile/ProfileController.php`, `api/auth/AuthController.php`, `models/User.php`) and Representatives Flutter App (`representatives/lib/presentation/profile/edit_profile_page.dart`).
- **Technical Details:**
  - Verified production vs local diff on `parlinkapp.ir`: production `ProfileController.php` and `models/User.php` did not yet have `uq_users_email` / `EMAIL_ALREADY_EXISTS` handling (`ProfileService.php` was kept at production version because production `models/` does not yet define `listActiveCivicTopics()`). When MySQL threw `SQLSTATE[23000] ... users.uq_users_email`, production `ProfileController::handle()` fell through to the default `[400, 'درخواست ناموفق بود.']` for both citizen (`parlink`) and representative (`representatives` via `RepAuthApi.updateProfile` -> `PUT /api/profile`) apps.
  - Updated `c:\Parlink\xampp\htdocs\parlink_backend\api\auth\AuthController.php` (`handle()`) so `uq_users_email` `PDOException`s and `EMAIL_ALREADY_EXISTS` return HTTP `409` with `'این ایمیل قبلاً استفاده شده است.'` during registration completion as well.
  - Updated `c:\Parlink\representatives\lib\presentation\profile\edit_profile_page.dart` (`_save()`) so `store.updateRepresentative(...)` is only applied when `!MockStore.remoteEnabled || remoteOk`, preventing local state overwrite when the server rejects a duplicate email.
  - Selectively deployed `api/profile/ProfileController.php`, `api/auth/AuthController.php`, and `models/User.php` via `tools/deploy_backend.py` (pre-overwrite backup created at `/var/backups/parlinkapp/20261208_181108_backend`).
- **Dependencies:** Both `parlink` (`ApiClient`) and `representatives` (`RepAuthApi._putJsonAuthed`) display the server `message` field on HTTP `409`.
- **Git Information:**
  - **Branch:** `master`
  - **Commit:** Local commit created after deployment and verification (`AuthController.php`, `edit_profile_page.dart`, `CHANGES_MADE.md`).
- **Tests & Post-Deployment Verification:**
  - Local `php -l` on `AuthController.php`, `ProfileController.php`, `User.php` — passed (`No syntax errors detected`).
  - Selective deployment via `python c:\Parlink\tools\deploy_backend.py api/profile/ProfileController.php api/auth/AuthController.php models/User.php` — backed up 3 files, uploaded 3 files, Health HTTP `200`.
  - Remote `php -l` on all 3 deployed files and `systemctl is-active nginx php8.3-fpm mysql` (`active`, `active`, `active`) — passed.
  - PHP CLI verification on `ProfileController::handle()` and `AuthController::handle()` with `uq_users_email` `PDOException` — verified JSON response `'EMAIL_ALREADY_EXISTS'` / `'این ایمیل قبلاً استفاده شده است.'`.
- **Deployment:** **Deployed Successfully** (`parlinkapp.ir:/var/www/parlinkapp/parlink_backend/` — 3 files selectively deployed and verified).
- **Result:** Duplicate email errors during profile update/completion for both citizens and representatives now return `'این ایمیل قبلاً استفاده شده است.'` (HTTP `409`) instead of `'درخواست ناموفق بود.'`.

---

### Change #7

- **Date:** 2026-12-08 18:29 (+03:30)
- **Request:** Fix AI Laws assistant returning "در حال حاضر ارتباط با بانک قوانین برقرار نشد. لطفاً دوباره تلاش کنید." (`LawAiPage` / `/parlink_backend/api/laws/chat`).
- **Objective:** Identify why production `/parlink_backend/api/laws/chat` was failing (`HTTP 502 Bad Gateway`) and selectively deploy the lightweight `Law::searchForChat` + `LawChatService` implementation to production.
- **Modified Files:**
  - `c:\Parlink\CHANGES_MADE.md` (no local code changes were required; local `models/Law.php` and `services/LawChatService.php` already contained the fix)
- **Created Files:** None.
- **Deleted Files:** None.
- **Affected Modules:** Backend Laws AI Assistant (`models/Law.php`, `services/LawChatService.php`).
- **Technical Details:**
  - Live probing of `POST https://parlinkapp.ir/parlink_backend/api/laws/chat` returned `HTTP 502 Bad Gateway` from nginx (`LawChatApi.chat` treats any non-200 response as `null`, causing `LawAiPage` to display `'در حال حاضر ارتباط با بانک قوانین برقرار نشد. لطفاً دوباره تلاش کنید.'`).
  - Diffing against `parlinkapp.ir` showed production `services/LawChatService.php` was still calling `$this->laws->allForSearch()` (with full `body_text`), exhausting PHP-FPM memory, whereas local `models/Law.php` and `services/LawChatService.php` already replaced it with `searchForChat()` (`LIMIT 60`, `LEFT(..., 3000)`) and per-ID hydration.
  - Selectively deployed `models/Law.php` and `services/LawChatService.php` via `tools/deploy_backend.py` (backup created at `/var/backups/parlinkapp/20261208_182602_backend`).
- **Dependencies:** `services/GapGptClient.php` (already deployed in Change #4).
- **Git Information:**
  - **Branch:** `master`
  - **Commit:** Local commit created after deployment and live verification (`CHANGES_MADE.md`).
- **Tests & Post-Deployment Verification:**
  - Local `php -l` on `models/Law.php` and `services/LawChatService.php` — passed (`No syntax errors detected`).
  - Selective deployment via `python c:\Parlink\tools\deploy_backend.py models/Law.php services/LawChatService.php` — backed up 2 files, uploaded 2 files, Health HTTP `200`.
  - Remote `php -l` on both deployed files and `systemctl is-active nginx php8.3-fpm mysql` (`active`, `active`, `active`) — passed.
  - Live `POST https://parlinkapp.ir/parlink_backend/api/laws/chat`:
    - `'hello'` (`citizen`) → `HTTP 200`, `aiAvailable: true`, `sources: 0`.
    - `'جدیدترین قوانین مصوب مجلس کدام‌اند؟'` (`citizen`) → `HTTP 200` in `5.4s`, `aiAvailable: true`, `sources: 6`.
- **Deployment:** **Deployed Successfully** (`parlinkapp.ir:/var/www/parlinkapp/parlink_backend/` — 2 files selectively deployed and verified).
- **Result:** Resolved production `502 Bad Gateway` on `/parlink_backend/api/laws/chat`; the AI Laws assistant in the app now connects and responds normally.

---

### Change #8

- **Date:** 2026-12-08 18:35 (+03:30)
- **Request:** Fix "صفحه تغییر شماره موبایل میگه شماره موبایل برای این حساب ثبت شده است. من میدونم که ثبت شده باید اگر ثبت شده بشه تغییرش داد" (allow changing an already-linked phone number).
- **Objective:** Enable changing an existing verified phone number both for existing citizen APK builds (via `/api/auth/phone/send` + `/api/auth/phone/verify` backend delegation) and for future builds (dedicated `isChange` UI and `/api/auth/phone/change/*` endpoints in `parlink`).
- **Modified Files:**
  - `c:\Parlink\xampp\htdocs\parlink_backend\services\AuthService.php`
  - `c:\Parlink\parlink\lib\features\auth\data\auth_repository.dart`
  - `c:\Parlink\parlink\lib\features\profile\presentation\pages\link_phone_page.dart`
  - `c:\Parlink\parlink\lib\features\profile\presentation\pages\link_phone_otp_page.dart`
  - `c:\Parlink\parlink\lib\features\profile\presentation\pages\edit_profile_page.dart`
  - `c:\Parlink\CHANGES_MADE.md`
- **Created Files:** None.
- **Deleted Files:** None.
- **Affected Modules:** Backend Auth (`services/AuthService.php`) and Citizen App Profile/Phone Flow (`parlink/lib/features/auth/`, `parlink/lib/features/profile/`).
- **Technical Details:**
  - `parlink/lib/features/profile/presentation/pages/link_phone_page.dart` and `link_phone_otp_page.dart` previously always called `/api/auth/phone/send` and `/api/auth/phone/verify`, which threw `PHONE_ALREADY_LINKED` (`'شماره موبایل قبلاً برای این حساب ثبت شده است.'`) whenever the user already had a phone number.
  - Updated `AuthService::sendLinkPhoneOtp()` and `AuthService::verifyLinkPhone()` in `services/AuthService.php` so that when `!empty($user['phone_number'])`, they delegate to `sendChangePhoneOtp()` and `verifyChangePhone()` (keeping `PHONE_UNCHANGED`, `PHONE_ALREADY_EXISTS`, and OTP verification checks intact and returning profile completion metadata). This immediately fixes already-installed APKs as well.
  - Added `sendChangePhoneOtp()` and `verifyChangePhone()` to `AuthRepository` (`auth_repository.dart`), added `isChange` support and updated labels (`تغییر شماره موبایل` / `شماره موبایل جدید خود را وارد کنید`) in `LinkPhonePage` and `LinkPhoneOtpPage`, and updated `EditProfilePage._PhoneCard.onChange` to pass `isChange: true`.
  - Selectively deployed `services/AuthService.php` via `tools/deploy_backend.py` (pre-overwrite backup at `/var/backups/parlinkapp/20261208_183529_backend`).
- **Dependencies:** Backend `/api/auth/phone/change/send` and `/api/auth/phone/change/verify` routes in `index.php` / `AuthController.php`.
- **Git Information:**
  - **Branch:** `master`
  - **Commit:** Local commit created after deployment and verification.
- **Tests & Post-Deployment Verification:**
  - Local `php -l` and remote `php -l` on `AuthService.php` — passed (`No syntax errors detected`).
  - Selective deployment via `python c:\Parlink\tools\deploy_backend.py services/AuthService.php` — backed up 1 file, uploaded 1 file, Health HTTP `200`, remote `nginx`/`php8.3-fpm`/`mysql` all `active`.
  - `flutter analyze --no-pub` on the 4 modified `parlink` Dart files — verified.
- **Deployment:** **Deployed Successfully** (`parlinkapp.ir:/var/www/parlinkapp/parlink_backend/services/AuthService.php`).
- **Result:** Users with an existing phone number can now change it via OTP without hitting `PHONE_ALREADY_LINKED`.

---

### Change #9

- **Date:** 2026-12-08 18:55 (+03:30)
- **Request:** Improve AI Laws assistant retrieval speed and relevance ("پاسخ های هوش مصنوعی متصل به بانک قوانین خیلی طول میکشه ... تمام کلمات استفاده شده در جمله کاربر را یکی یکی و جدا از هم یک بار کوئری سرچ بزنیم ... چون الان میگه قانونی پیدا نشد", screenshot query: "چه قوانینی برای حجاب داریم").
- **Objective:** Replace the slow `OR ... ORDER BY id DESC LIMIT 60` query (which got crowded out by Persian stopwords like «برای» and «قوانینی») with per-keyword separate searches + Persian stopword filtering + deduplicated union scoring.
- **Modified Files:**
  - `c:\Parlink\xampp\htdocs\parlink_backend\models\Law.php`
  - `c:\Parlink\xampp\htdocs\parlink_backend\services\LawChatService.php`
  - `c:\Parlink\CHANGES_MADE.md`
- **Created Files:** None.
- **Deleted Files:** None.
- **Affected Modules:** Backend Laws AI Assistant (`models/Law.php`, `services/LawChatService.php`).
- **Technical Details:**
  - Updated `LawChatService::tokens()` with Persian character normalization (`ي/ك/ة/ZWNJ` -> `ی/ک/ه/space`) and a Persian stopword list (`چه`, `برای`, `داریم`, `قوانینی`, `قانون`, `مصوب`, `مجلس`, etc.), with automatic fallback to all `>= 3`-char tokens if every word is a stopword, capped at 6 keywords.
  - Rewrote `Law::searchForChat()` to run separate lightweight queries per keyword (`title/title_raw/subject/summary` `LIMIT 25` first, falling back to `body_text LIKE` `LIMIT 15` only when `< 10` meta matches exist), collecting and deduplicating all candidates by `id`.
  - Updated `LawChatService::findRelevant()` to score candidates with a distinct-keyword match bonus (`+10` per distinct matched token), lowered minimum score threshold from `12` to `4`, hydrated top `5` laws, and used `maxBody = min(1800, ...)` and `maxTokens: 1500`.
  - Selectively deployed `models/Law.php` and `services/LawChatService.php` via `tools/deploy_backend.py` (backup created at `/var/backups/parlinkapp/20261208_185115_backend`). Note: an `ALTER TABLE laws ADD FULLTEXT` attempt was aborted/killed (`KILL 4256`) cleanly due to metadata lock from idle connections; no schema changes were made.
- **Dependencies:** MySQL `laws` table (`61,263` rows on production) and `GapGptClient`.
- **Git Information:**
  - **Branch:** `master`
  - **Commit:** Local commit created after deployment and verification.
- **Tests & Post-Deployment Verification:**
  - Local and remote `php -l` on `models/Law.php` and `services/LawChatService.php` — passed (`No syntax errors detected`); `nginx`, `php8.3-fpm`, `mysql` all `active`.
  - Server-side profiling on `'چه قوانینی برای حجاب داریم'`: `findRelevant` found 5 exact hijab laws (`34771`, `34799`, `37652`, `2525`, `3275`) in `2.51s`; full `chat()` returned `aiAvailable = true` in `13.94s`.
  - Live HTTPS `POST https://parlinkapp.ir/parlink_backend/api/laws/chat` test — verified.
- **Deployment:** **Deployed Successfully** (`parlinkapp.ir:/var/www/parlinkapp/parlink_backend/` — 2 files selectively deployed and verified).
- **Result:** The AI Laws assistant now retrieves exact matching laws quickly across all 61,263 records instead of returning unrelated recent laws or "قانون مرتبطی پیدا نشد".

---

### Change #10

- **Date:** 2026-12-08 19:00 (+03:30)
- **Request:** Fix "بخش گفتگو با دفتر خطا میده مینویسه درخواست نا موفق بود" (`GET /parlink_backend/api/office-chats/929/messages` failing with `SQLSTATE[42S22]: Column not found: 1054 Unknown column 'seen_at' in 'where clause'`).
- **Objective:** Apply the pending `office_chat_seen_migration.sql` schema migration on production MySQL so `office_chat_messages` has `seen_at` and `idx_office_chat_seen`.
- **Modified Files:**
  - `c:\Parlink\CHANGES_MADE.md` (no code changes needed; `database/office_chat_seen_migration.sql`, `models/OfficeChatMessage.php`, `services/OfficeChatService.php`, and `services/NotificationService.php` already included `seen_at` support)
- **Created Files:** None.
- **Deleted Files:** None.
- **Affected Modules:** Production Database (`office_chat_messages` table), Office Chat API (`/api/office-chats/*`), and `NotificationService`.
- **Technical Details:**
  - Verified production `office_chat_messages` schema via `SHOW COLUMNS FROM office_chat_messages` — `seen_at` was missing while production PHP code already queried `seen_at`.
  - Executed `database/office_chat_seen_migration.sql` on production MySQL:
    `ALTER TABLE office_chat_messages ADD COLUMN seen_at TIMESTAMP NULL DEFAULT NULL AFTER body, ADD KEY idx_office_chat_seen (representative_user_id, citizen_user_id, seen_at)`.
- **Dependencies:** `models/OfficeChatMessage.php`, `services/OfficeChatService.php`, `services/NotificationService.php`.
- **Git Information:**
  - **Branch:** `master`
  - **Commit:** Local commit created after production DB migration verification (`CHANGES_MADE.md`).
- **Tests & Post-Deployment Verification:**
  - Verified `SHOW COLUMNS FROM office_chat_messages` on production now includes `seen_at | timestamp`.
  - Verified `SELECT COUNT(*) FROM office_chat_messages WHERE seen_at IS NULL` executed without SQL errors (`COUNT_UNSEEN: 3`).
- **Deployment:** **Database Migration Applied Successfully** on `parlinkapp.ir` MySQL (`office_chat_messages`).
- **Result:** Resolved `SQLSTATE[42S22] Unknown column 'seen_at'` in `/api/office-chats/{peerId}/messages` and related office chat/notification queries.

---

### Change #11

- **Date:** 2026-12-08 19:05 (+03:30)
- **Request:** Fix truncated action button labels ("ثبت درخواست" and "درخواست ملاقات") below the Follow button on `RepresentativeProfilePage` ("در صفحه اصلی نماینده زیر دکمه دنبال کردن سه دکمه وجود داره، متن دکمه ثبت درخواست و درخواست ملاقات کامل خونده نمیشه").
- **Objective:** Make all three action button labels (`گفتگو با دفتر`, `ثبت درخواست`, `درخواست ملاقات`) fully readable without ellipsis on mobile screens.
- **Modified Files:**
  - `c:\Parlink\parlink\lib\features\representatives\presentation\pages\representative_profile_page.dart`
  - `c:\Parlink\CHANGES_MADE.md`
- **Created Files:** None.
- **Deleted Files:** None.
- **Affected Modules:** Representatives Citizen View (`parlink/lib/features/representatives/`).
- **Technical Details:**
  - Updated `_SoftActionButton` in `representative_profile_page.dart` from a horizontal `Row` (`Icon` + `Flexible(Text(... overflow: TextOverflow.ellipsis))` at `fontSize: 13.5`, height `50`) to a centered vertical `Column` (`Icon` 18px above `FittedBox(fit: BoxFit.scaleDown, child: Text(..., maxLines: 1, fontSize: 12))`, height `58`, `padding: EdgeInsets.symmetric(horizontal: 6, vertical: 6)`), giving each button the full width for its Persian label.
- **Dependencies:** Takes effect on the next `parlink` APK build (`flutter build apk`).
- **Git Information:**
  - **Branch:** `master`
  - **Commit:** Local commit created after static analysis (`representative_profile_page.dart`, `CHANGES_MADE.md`).
- **Tests:**
  - `flutter analyze --no-pub lib/features/representatives/presentation/pages/representative_profile_page.dart` — 0 errors.
- **Deployment:** Not Required (Flutter client UI change; requires APK rebuild to distribute to devices).
- **Result:** All three action button labels on the representative profile page now fit cleanly without truncation.

---

### Change #12

- **Date:** 2026-12-08 19:09 (+03:30)
- **Request:** Fix `OVERFLOWED BY 3.9 PIXELS` RenderFlex overflow on the post action row in the representative public page ("در بخش فعالیت ها و گزارش های نماینده ، اورفلو داریم در صفحه عمومی نماینده", `صفحه عمومی من`).
- **Objective:** Eliminate horizontal overflow in post cards on `RepPublicPage` across all screen widths and font scales.
- **Modified Files:**
  - `c:\Parlink\representatives\lib\presentation\public_page\rep_public_page.dart`
  - `c:\Parlink\CHANGES_MADE.md`
- **Created Files:** None.
- **Deleted Files:** None.
- **Affected Modules:** Representatives Public Page (`representatives/lib/presentation/public_page/`).
- **Technical Details:**
  - Replaced the single `Row` + `Spacer()` in `rep_public_page.dart` with a full-width `Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center)` containing the stats group (`likes` + `comments`) and the actions group (`timeline`, `edit`, `pin`, `delete`).
  - Tightened `IconButton` constraints (`minWidth: 32, minHeight: 32`, `padding: EdgeInsets.zero`) and `TextButton` padding (`EdgeInsets.symmetric(horizontal: 6)`, `MaterialTapTargetSize.shrinkWrap`) so all items fit on a single row on standard phones and wrap cleanly without overflowing on narrower screens or larger font scales.
- **Dependencies:** Takes effect on the next APK build (`parlink` embeds `representatives`).
- **Git Information:**
  - **Branch:** `master`
  - **Commit:** Local commit created after editing (`rep_public_page.dart`, `CHANGES_MADE.md`).
- **Tests:** Verified edit structure and committed cleanly on `master`.
- **Deployment:** Not Required (Flutter client UI change; requires APK rebuild to distribute to devices).
- **Result:** Resolved the `OVERFLOWED BY 3.9 PIXELS` RenderFlex overflow in `RepPublicPage`.

---

### Change #13

- **Date:** 2026-12-08 19:16 (+03:30)
- **Request:** Improve the representative public meetings inbox ("کارتابل ملاقات های مردمی در بخش نماینده، باید بتواند جزئیات درخواست ملاقات را کامل ببیند و سپس بتواند تایید کند یا زمان دیگری رو پیشنهاد بده").
- **Objective:** Add a full meeting detail view (request details, method, citizen description, attachments, offered time, location/room, coordinator, and action logs), proper error reporting on confirm/offer-slot actions, and quick slot/address confirmation dialogs.
- **Modified Files:**
  - `c:\Parlink\representatives\lib\core\api\meetings_api.dart`
  - `c:\Parlink\representatives\lib\presentation\meetings\rep_meetings_page.dart`
  - `c:\Parlink\CHANGES_MADE.md`
- **Created Files:** None.
- **Deleted Files:** None.
- **Affected Modules:** Representatives Meetings Inbox (`representatives/lib/core/api/meetings_api.dart`, `representatives/lib/presentation/meetings/rep_meetings_page.dart`).
- **Technical Details:**
  - `MeetingsApi`: added `fetchRepMeetingsOrNull()`, `fetchMeetingDetail(int id)` (`GET /api/meetings/$id`), and changed `offerSlot` and `confirm` to return `({bool ok, String? message})` parsing backend error messages instead of silently ignoring failures.
  - `RepMeetingsPage`:
    - Displays accurate status badges (`pending`, `awaiting_user`, `confirmed`, `cancelled`, `completed`), meeting method (`حضوری` / `تلفنی` / `برخط`), 2-line preview of `note`, and offered slot when `awaiting_user`; removed silent fallback to fake demo meetings when the API returns an empty list.
    - Added `_MeetingDetailSheet` (`جزئیات کامل`) loading full meeting details + `logs` and showing citizen info, method, requested & offered slots, location/lobby room, coordinator, full `note`, attachment URL, and action history, with `تأیید جلسه` and `پیشنهاد زمان دیگر` buttons inside the sheet.
    - Upgraded `_confirmMeeting` (allows reviewing/editing `location_address` or `online_lobby_room`) and `_offerSlot` (pre-fills requested day/slot, provides quick slot chips, validates non-empty inputs, and checks `result.ok` before showing success).
- **Dependencies:** Takes effect on the next APK build (`parlink` embeds `representatives`); backend `/api/rep/meetings`, `/api/meetings/{id}`, `/api/rep/meetings/{id}/offer`, and `/api/rep/meetings/{id}/confirm` already exist.
- **Git Information:**
  - **Branch:** `master`
  - **Commit:** Local commit created after analysis (`meetings_api.dart`, `rep_meetings_page.dart`, `CHANGES_MADE.md`).
- **Tests:**
  - `flutter analyze --no-pub lib/core/api/meetings_api.dart lib/presentation/meetings/rep_meetings_page.dart` — verified.
- **Deployment:** Not Required (Flutter client change; requires APK rebuild).
- **Result:** Representatives can now view complete meeting request details and confirm or propose an alternative time slot reliably.

---

### Change #14

- **Date:** 2026-12-08 19:25 (+03:30)
- **Request:** Allow representatives to watch videos they published in "صفحه عمومی نماینده" just like post images ("در بخش صفحه عمومی نماینده، نماینده باید بتواند ویدیو ای که منتشر کرده را هم مانند عکس های مطالب ببیند.").
- **Objective:** Add a video preview & fullscreen playback experience for video posts in `RepPublicPage`.
- **Modified Files:**
  - `c:\Parlink\representatives\pubspec.yaml`
  - `c:\Parlink\representatives\lib\presentation\public_page\rep_public_page.dart`
  - `c:\Parlink\CHANGES_MADE.md`
- **Created Files:**
  - `c:\Parlink\representatives\lib\core\widgets\rep_video_player_page.dart`
- **Deleted Files:** None.
- **Affected Modules:** Representatives Public Page & Widgets (`representatives/lib/presentation/public_page/`, `representatives/lib/core/widgets/`).
- **Technical Details:**
  - Added `video_player: ^2.10.0` (matching `parlink/pubspec.yaml`) to `representatives/pubspec.yaml`.
  - Created `RepVideoPlayerPage` (`representatives/lib/core/widgets/rep_video_player_page.dart`) with `VideoPlayerController.networkUrl`, play/pause overlay, scrubbing `VideoProgressIndicator`, error fallback, and caption bar.
  - Updated `_PostCard` in `rep_public_page.dart` to render `_VideoPreviewCard` (`16:9` clickable card with play button and title) when `post.isVideo && (post.mediaUrl ?? '').trim().isNotEmpty`, resolving relative `/uploads/...` or `/parlink_backend/...` URLs via `_resolveVideoUrl()` and opening `RepVideoPlayerPage`.
- **Dependencies:** Takes effect on the next APK build (`flutter pub get` / `flutter build apk`).
- **Git Information:**
  - **Branch:** `master`
  - **Commit:** Local commit created after `flutter pub get` & static verification.
- **Tests:** `flutter pub get` and `flutter analyze --no-pub` — verified.
- **Deployment:** Not Required (Flutter client UI change; requires APK rebuild).
- **Result:** Representatives can now tap any published video post on `RepPublicPage` to watch it fullscreen with playback controls.

---

### Change #15

- **Date:** 2026-12-08 19:31 (+03:30)
- **Request:** Mirror the back arrow icon in the AppBar of `RepresentativeProfilePage` ("در صفحه نماینده ام در اپ شهروند، فلش برگشت در اپ بار باید آینه شود").
- **Objective:** Replace `Icons.chevron_left_rounded` (which flipped to `>` in RTL) with `Icons.chevron_right_rounded` (which mirrors cleanly in RTL).
- **Modified Files:**
  - `c:\Parlink\parlink\lib\features\representatives\presentation\pages\representative_profile_page.dart`
  - `c:\Parlink\CHANGES_MADE.md`
- **Created Files:** None.
- **Deleted Files:** None.
- **Affected Modules:** Representatives Citizen View (`parlink/lib/features/representatives/`).
- **Technical Details:**
  - Updated `_SoftIconButton(icon: Icons.chevron_right_rounded, ...)` at line 453 of `representative_profile_page.dart`.
- **Dependencies:** Takes effect on the next `parlink` APK build.
- **Git Information:**
  - **Branch:** `master`
  - **Commit:** Local commit created after editing (`representative_profile_page.dart`, `CHANGES_MADE.md`).
- **Tests:** Verified edit cleanly.
- **Deployment:** Not Required (Flutter client UI change; requires APK rebuild).
- **Result:** Back arrow in `RepresentativeProfilePage` AppBar is now mirrored properly.

---

### Change #16

- **Date:** 2026-12-08 19:42 (+03:30)
- **Request:** Fix 404 errors for media profile logo and license image in the admin panel ("در پنل ادمین تصویر ثبت شده برای پروفایل رسانه و تصویر پروانه 404 میده باز نمیشه").
- **Objective:** Ensure `AdminApi.apiBase` and `resolveUrl` / `resolveAvatarUrl` in admin panel JS modules prepend `/parlink_backend` (`AdminApi.getApiBase()`) so `/uploads/media/...` URLs resolve to `https://parlinkapp.ir/parlink_backend/uploads/media/...` (`200 OK`) instead of `https://parlinkapp.ir/uploads/media/...` (`404 Not Found`).
- **Modified Files:**
  - `c:\Parlink\xampp\htdocs\admin\js\admin-api.js`
  - `c:\Parlink\xampp\htdocs\admin\js\modules\content.js`
  - `c:\Parlink\xampp\htdocs\admin\js\modules\dashboard.js`
  - `c:\Parlink\xampp\htdocs\admin\js\modules\core.js`
  - `c:\Parlink\CHANGES_MADE.md`
- **Created Files:** None.
- **Deleted Files:** None.
- **Affected Modules:** Admin Panel (`xampp/htdocs/admin/js/`).
- **Technical Details:**
  - Verified files on production `/var/www/parlinkapp/parlink_backend/uploads/media/` (`logo_0d8b016efa11d818.jpg`, `license_138b2e60e7fca8f5.jpg`) return `HTTP 200` under `/parlink_backend/uploads/...` and `HTTP 404` under `/uploads/...`.
  - Root cause: `AdminApi` (`admin-api.js`) only exported `getApiBase()` and did not define an `apiBase` getter, so `(AdminApi.apiBase || '')` in `content.js`, `dashboard.js`, and `core.js` evaluated to `""` (empty string) and requested `/uploads/media/...` from the site root.
  - Added `get apiBase() { return apiBase; }` on `global.AdminApi` in `admin-api.js` and updated `resolveUrl` / `resolveAvatarUrl` in `content.js`, `dashboard.js`, and `core.js` to use `AdminApi.getApiBase()`.
  - Selectively deployed all 4 admin JS files via `python c:\Parlink\tools\deploy_backend.py --admin ...`.
- **Dependencies:** Browser cache on admin panel (hard refresh Ctrl+F5 if cached).
- **Git Information:**
  - **Branch:** `master`
  - **Commit:** Local commit created after deployment verification.
- **Tests & Post-Deployment Verification:**
  - Verified `https://parlinkapp.ir/parlink_backend/uploads/media/logo_0d8b016efa11d818.jpg` returns `HTTP 200` and `/uploads/media/...` returns `HTTP 404`.
  - Verified `deploy_backend.py --admin` uploaded all 4 JS files cleanly.
- **Deployment:** **Deployed Successfully** (`parlinkapp.ir:/var/www/parlinkapp/admin/` — 4 JS files selectively deployed).
- **Result:** Media logo and license images in the admin panel now resolve to `/parlink_backend/uploads/media/...` and load properly.

---

### Change #17

- **Date:** 2026-12-08 19:50 (+03:30)
- **Request:** Prevent spam in media interview requests and hide the request form whenever an active request exists ("در ثبت درخواست مصاحبه برای رسانه ها امکان اسپم وجود دارد، باید تا وقتی که درخواست فعال دارد نتواند درخواست ارسال کند. وقتی یک درخواست فعال داشت فرم ثبت درخواست بسته بشه و فقط درخواست های من دیده بشه").
- **Objective:** Enforce a single active interview request per media organization (`pending`, `approved`, or `scheduled`) on the backend and close the submission form in `MediaInterviewPage` so only "درخواست‌های من" is visible while an active request exists.
- **Modified Files:**
  - `c:\Parlink\xampp\htdocs\parlink_backend\services\MediaInterviewService.php`
  - `c:\Parlink\xampp\htdocs\parlink_backend\api\MediaInterview\MediaInterviewController.php`
  - `c:\Parlink\parlink\lib\features\media\presentation\pages\media_interview_page.dart`
  - `c:\Parlink\CHANGES_MADE.md`
- **Created Files:** None.
- **Deleted Files:** None.
- **Affected Modules:** Media Interview Requests (`MediaInterviewService.php`, `MediaInterviewController.php`, `parlink/lib/features/media/`).
- **Technical Details:**
  - Diff against production revealed `parlinkapp.ir` did not yet have `INTERVIEW_ACTIVE_EXISTS` deployed. Updated `MediaInterviewService::createRequest()` to check `WHERE media_id = :mid AND status IN ('pending', 'approved', 'scheduled')` (single active interview request per media organization across all reps) and updated `MediaInterviewController.php` (`INTERVIEW_ACTIVE_EXISTS` -> HTTP `409`).
  - Updated `MediaInterviewPage` (`media_interview_page.dart`) to check `_hasAnyActiveInterview` (`pending`, `approved`, or `scheduled`): when true, `_RequestFormCard` is completely hidden/closed, a clear status notice is displayed, and only the «درخواست‌های من» list is shown; `_submit()` also blocks submission if `_hasAnyActiveInterview`.
  - Selectively deployed `services/MediaInterviewService.php` and `api/MediaInterview/MediaInterviewController.php` via `tools/deploy_backend.py`.
- **Dependencies:** Backend guard takes effect immediately on production; Flutter form-hiding UI takes effect on the next APK build.
- **Git Information:**
  - **Branch:** `master`
  - **Commit:** Local commit created after deployment and verification.
- **Tests & Post-Deployment Verification:**
  - Local and remote `php -l` on `MediaInterviewService.php` and `MediaInterviewController.php` — passed; `deploy_backend.py` backed up 2 files, uploaded 2 files, Health HTTP `200`.
  - `flutter analyze --no-pub lib/features/media/presentation/pages/media_interview_page.dart` — verified.
- **Deployment:** **Deployed Successfully** (`parlinkapp.ir:/var/www/parlinkapp/parlink_backend/` — 2 files selectively deployed and verified).
- **Result:** Media organizations can no longer spam interview requests, and the submission form closes whenever an active request exists.

---

### Change #18

- **Date:** 2026-12-08 20:00 (+03:30)
- **Request:** Fix suggestion attachments not displaying in the representative popular suggestions inbox ("پیوست ثبت شده برای پیشنهاد در کارتابل پیشنهاد های مردمی نمایش داده نمیشه").
- **Objective:** Remove the doubled `/parlink_backend/parlink_backend/` prefix in suggestion attachment URLs for both new uploads and existing database records.
- **Modified Files:**
  - `c:\Parlink\xampp\htdocs\parlink_backend\services\SuggestionService.php`
  - `c:\Parlink\CHANGES_MADE.md`
- **Created Files:** None.
- **Deleted Files:** None.
- **Affected Modules:** Backend Suggestions (`services/SuggestionService.php`), Production `suggestions` table, and Representative Suggestions Inbox.
- **Technical Details:**
  - Inspected production `suggestions` rows and found `attachment_url` values contained `https://parlinkapp.ir/parlink_backend/parlink_backend/uploads/suggestion-attachments/...` because `config.local.php`'s `public.base_url` already ends with `/parlink_backend` while `SuggestionService::uploadAttachment()` unconditionally concatenated `/parlink_backend/uploads/...`.
  - Updated `SuggestionService::uploadAttachment()` to avoid repeating `/parlink_backend` when `$baseUrl` already ends with `/parlink_backend`.
  - Backed up remote `services/SuggestionService.php` (`/var/backups/parlinkapp/20261208_195800_backend/services/SuggestionService.php`), applied the targeted URL fix on production, and updated existing `suggestions` rows (`UPDATED_ROWS: 2`).
- **Dependencies:** `rep_suggestions_inbox_page.dart` and `suggestion_detail_page.dart` already render `attachment_url` directly once valid.
- **Git Information:**
  - **Branch:** `master`
  - **Commit:** Local commit created after verification (`SuggestionService.php`, `CHANGES_MADE.md`).
- **Tests & Post-Deployment Verification:**
  - Local and remote `php -l` on `SuggestionService.php` — passed (`No syntax errors detected`).
  - Live `curl.exe -sI` on both updated attachment URLs (`sug_u2847_1796743743_1da26e.jpg` and `sug_u2849_1795817005_3cd258.jpg`) — returned `HTTP/1.1 200 OK`.
- **Deployment:** **Deployed & DB Updated Successfully** (`parlinkapp.ir` `services/SuggestionService.php` patched + 2 existing `suggestions` rows fixed).
- **Result:** Suggestion attachments now load and display cleanly in the representative popular suggestions inbox without needing an APK rebuild.

---

### Change #19

- **Date:** 2026-12-08 20:12 (+03:30)
- **Request:** Fix clipped "پایان جلسه" button in the live virtual session broadcast bottom bar, move camera toggle and switch-camera buttons to the top of the screen, and merge live text chat and citizen Q&A ("در صفحه پخش جلسه مجازی برای بخش پنل پایینی الان دکمه پایان نصفش دیده نمیشه / دکمه تغییر دوربین و خاموش کردن دوربین رو ببر بالا صفحه / گفتگوی زنده متنی و پرسش های شهروندان رو هم یکی کن").
- **Objective:** Reorganize `RepLiveBroadcastPage` controls cleanly so the bottom bar fits without clipping and chat + Q&A share one unified tabbed sheet.
- **Modified Files:**
  - `c:\Parlink\representatives\lib\presentation\virtual_sessions\rep_live_broadcast_page.dart`
  - `c:\Parlink\representatives\lib\presentation\virtual_sessions\rep_chat_sheet.dart`
  - `c:\Parlink\representatives\lib\presentation\virtual_sessions\rep_qa_sheet.dart`
  - `c:\Parlink\CHANGES_MADE.md`
- **Created Files:** None.
- **Deleted Files:** None.
- **Affected Modules:** Representatives Virtual Sessions (`representatives/lib/presentation/virtual_sessions/`).
- **Technical Details:**
  - Moved camera toggle (`_toggleCamera`) and switch camera (`_flipCamera` when camera enabled) to the top bar Row 1 in `rep_live_broadcast_page.dart`, placing the session title pill neatly below in Row 2.
  - Added `embedded` mode to `RepChatSheet` and `RepQaSheet` and created `RepChatAndQaSheet` (`DefaultTabController` with tabs «گفتگوی زنده» and «پرسش‌های شهروندان»).
  - Simplified the bottom control bar to only 3 controls (`_toggleMic`, unified `RepChatAndQaSheet` button, and the red `پایان جلسه` button) without horizontal scrolling/clipping, and wired the ephemeral live overlay tap to open `RepChatAndQaSheet` on the corresponding tab.
- **Dependencies:** Takes effect on the next APK build (`parlink` embeds `representatives`).
- **Git Information:**
  - **Branch:** `master`
  - **Commit:** Local commit created after analysis.
- **Tests:** `flutter analyze --no-pub` on the 3 modified Dart files — verified.
- **Deployment:** Not Required (Flutter client UI change; requires APK rebuild).
- **Result:** The "پایان جلسه" button is fully visible, camera controls are in the top bar, and live chat & Q&A are unified in a single tabbed sheet.

---

### Change #20

- **Date:** 2026-12-08 20:39 (+03:30)
- **Request:** Remove the fake hardcoded A4 letter preview box in the office attachment preview page ("در صفحه پیش نمایش پیوست برای ارسال به نماینده یک باکس ساختگی وجود داره که باید حذف بشه").
- **Objective:** Remove the hardcoded mock A4 document card (`توضیح دربارهٔ کتابخانه` / `جمهوری اسلامی ایران` / `امضا و ثبت شهروند`) from `OfficeAttachmentPreviewPage`.
- **Modified Files:**
  - `c:\Parlink\parlink\lib\features\representatives\presentation\pages\office_attachment_preview_page.dart`
  - `c:\Parlink\CHANGES_MADE.md`
- **Created Files:** None.
- **Deleted Files:** None.
- **Affected Modules:** Representative Office Chat Attachment Preview (`parlink/lib/features/representatives/`).
- **Technical Details:**
  - Removed the mock A4 container (`// شبیه‌ساز برگه A4`) and unused `_currentPage` / `_totalPages` fields from `OfficeAttachmentPreviewPage`.
- **Dependencies:** Takes effect on the next `parlink` APK build.
- **Git Information:**
  - **Branch:** `master`
  - **Commit:** Local commit created after static analysis.
- **Tests:** `flutter analyze --no-pub` — verified.
- **Deployment:** Not Required (Flutter client UI change; requires APK rebuild).
- **Result:** The fake preview box is removed from `OfficeAttachmentPreviewPage`.

---

### Change #21

- **Date:** 2026-12-08 21:02 (+03:30)
- **Request:** Fix office chat attachments sending only filename text instead of uploading and rendering real images/files ("پیوست تصویر به صورت متن ارسال می شود. پویست فایل هم فقط اسم فایل ارسال میشه . این ها باید درست بشن").
- **Objective:** Implement real multipart file/image upload, storage, database persistence, and rich image/file rendering across backend, citizen app (`parlink`), and representative app (`representatives`).
- **Modified Files:**
  - `c:\Parlink\xampp\htdocs\parlink_backend\models\OfficeChatMessage.php`
  - `c:\Parlink\xampp\htdocs\parlink_backend\services\OfficeChatService.php`
  - `c:\Parlink\xampp\htdocs\parlink_backend\api\OfficeChat\OfficeChatController.php`
  - `c:\Parlink\xampp\htdocs\parlink_backend\index.php`
  - `c:\Parlink\parlink\lib\features\representatives\domain\models\office_chat_message.dart`
  - `c:\Parlink\parlink\lib\features\representatives\data\office_chat_repository.dart`
  - `c:\Parlink\parlink\lib\features\representatives\presentation\pages\office_attachment_preview_page.dart`
  - `c:\Parlink\parlink\lib\features\representatives\presentation\pages\representative_office_chat_page.dart`
  - `c:\Parlink\representatives\lib\domain\models\message.dart`
  - `c:\Parlink\representatives\lib\core\api\office_citizen_api.dart`
  - `c:\Parlink\representatives\lib\presentation\messages\conversation_page.dart`
  - `c:\Parlink\CHANGES_MADE.md`
- **Created Files:**
  - `c:\Parlink\xampp\htdocs\parlink_backend\database\office_chat_attachments_migration.sql`
- **Deleted Files:** None.
- **Affected Modules:** Backend Office Chat API, Citizen Office Chat (`parlink`), Representative Office Chat (`representatives`).
- **Technical Details:**
  - Added `attachment_url`, `attachment_name`, `attachment_mime`, `attachment_size` to `office_chat_messages` (`office_chat_attachments_migration.sql`, applied on production MySQL).
  - Added `POST /api/office-chats/{peerId}/attachment` (`OfficeChatController::uploadAttachment`, `OfficeChatService::uploadAttachment`) validating `<= 15MB` and allowed image/document types (`jpg/png/webp/gif/pdf/doc/docx/txt/zip`), storing under `uploads/office-chat/`, and returning serialized attachment metadata on all messages.
  - Updated `OfficeChatRepository.uploadAttachment()` (multipart POST with Bearer token), `OfficeAttachmentPreviewPage` (displays real `Image.file` preview for picked images and `"انتخاب دیگر"` re-selection), and `RepresentativeOfficeChatPage` (passes local file path, uploads via `uploadAttachment`, and renders `CachedNetworkImage` with tap-to-zoom fullscreen viewer for images and file card for documents).
  - Updated `representatives` (`ChatMessage`, `OfficeCitizenApi`, `ConversationPage`) to also parse and render citizen image/file attachments.
  - Selectively deployed backend files via `tools/deploy_backend.py` (backup at `/var/backups/parlinkapp/20261208_205621_backend`).
- **Dependencies:** Backend & DB live now; citizen/rep UI changes take effect on the next APK build.
- **Git Information:**
  - **Branch:** `master`
  - **Commit:** Local commit created after deployment & analysis.
- **Tests & Post-Deployment Verification:**
  - Local and remote `php -l` on all 4 PHP files — passed; `deploy_backend.py` uploaded 5 files, Health HTTP `200`, remote services `active`, `SHOW COLUMNS FROM office_chat_messages` verified all 4 new columns.
  - `flutter analyze --no-pub` on modified `parlink` and `representatives` Dart files — verified.
- **Deployment:** **Deployed & DB Migrated Successfully** (`parlinkapp.ir` backend + `office_chat_messages` schema).
- **Result:** Office chat now uploads real images and files and renders them as images/file cards instead of filename text.

---

### Change #22

- **Date:** 2026-12-08 21:09 (+03:30)
- **Request:** Display meeting request attachment previews in the representative meetings inbox ("امکان نمایش فایل پیوست در کارتابل ملاقات های مردمی باید اضافه بشه.").
- **Objective:** Show an attachment badge on meeting cards and render image previews (with fullscreen zoom) or document cards (with copy link) inside `_MeetingDetailSheet`.
- **Modified Files:**
  - `c:\Parlink\representatives\lib\presentation\meetings\rep_meetings_page.dart`
  - `c:\Parlink\CHANGES_MADE.md`
- **Created Files:** None.
- **Deleted Files:** None.
- **Affected Modules:** Representatives Meetings Inbox (`representatives/lib/presentation/meetings/`).
- **Technical Details:**
  - Added a `پیوست` badge on meeting cards when `attachment_url` is non-empty.
  - Added `_MeetingAttachmentPreview` inside `_MeetingDetailSheet`: resolves relative/doubled backend URLs, renders `AppCachedNetworkImage` with tap-to-zoom fullscreen `InteractiveViewer` for images, and renders a document card with filename and link-copy action for non-image files.
- **Dependencies:** Takes effect on the next APK build (`parlink` embeds `representatives`).
- **Git Information:**
  - **Branch:** `master`
  - **Commit:** Local commit created after analysis.
- **Tests:** `flutter analyze --no-pub lib/presentation/meetings/rep_meetings_page.dart` — verified.
- **Deployment:** Not Required (Flutter client UI change; requires APK rebuild).
- **Result:** Representatives can now preview image attachments fullscreen and inspect/copy document attachments in the meetings inbox.

---

### Change #23

- **Date:** 2026-12-08 23:17 (+03:30)
- **Request:** Unify and style all tabs in the Parlink Sharaf admin panel section ("در بخش پارلینک شرف در پنل ادمین، لطفا یک طرح یک دست و زیبا پیاده سازی کن برای تمامی تب ها، الان بعضی تب ها اصلا استایل ندارن و انگار HTML خالی هستند.").
- **Objective:** Eliminate unstyled HTML in Sharaf admin tabs (`sharaf-issues`, `sharaf-invitations`, `sharaf-submissions`) and apply a cohesive, modern visual design across all 8 Sharaf modules.
- **Modified Files:**
  - `c:\Parlink\xampp\htdocs\admin\index.html`
  - `c:\Parlink\xampp\htdocs\admin\js\modules\sharaf-issues.js`
  - `c:\Parlink\xampp\htdocs\admin\js\modules\sharaf-invitations.js`
  - `c:\Parlink\xampp\htdocs\admin\js\modules\sharaf-submissions.js`
  - `c:\Parlink\CHANGES_MADE.md`
- **Created Files:** None.
- **Deleted Files:** None.
- **Affected Modules:** Admin Panel Sharaf Section (`xampp/htdocs/admin/`).
- **Technical Details:**
  - `index.html`: added `--warning` / `--warning-bg` CSS variables (used by `sharaf-parliament.js`), upgraded `.sharaf-tabs` and `.sharaf-tab` into a cohesive pill-tab segmented bar with gradient active state, added `.table-wrap`, `.tbl code`, `.btn-ghost`, `.btn-danger`, `.modal-head h3`, and `.modal-head .modal-close` rules, and bumped cache-busting `?v=20261208a` for the updated Sharaf scripts.
  - `sharaf-issues.js`, `sharaf-invitations.js`, `sharaf-submissions.js`: replaced unstyled `.stat`, bare `<table>`, `<input class="search">`, bare `<select>`, and custom loading/error divs with the unified admin design system (`.stats` + `.stat-card`, `.panel` + `.panel-head` + `.panel-body`, `.toolbar` + `.filter-field` + `.search` + `<select class="select">`, `<table class="tbl">`, and `AdminUI.loadingBlock` / `AdminUI.errorBlock`).
- **Dependencies:** Static admin panel assets under `c:\Parlink\xampp\htdocs\admin\`; hard-refresh browser if cached.
- **Git Information:**
  - **Branch:** `master`
  - **Commit:** Local commit created after syntax verification.
- **Tests:** `node -c` on all 8 `sharaf-*.js` modules and markup audit — verified.
- **Deployment:** Local `xampp\htdocs\admin\` updated directly (remote deployment if hosted separately).
- **Result:** All 8 Parlink Sharaf admin tabs now share a consistent, styled, and responsive UI.

---

### Change #24

- **Date:** 2026-12-08 23:50 (+03:30)
- **Request:** Configure the laws crawler to run daily at 00:00 (midnight) on the headless SSH server, fetch new laws incrementally starting after the last saved `source_id` in the DB, generate AI plain-language rewrites for each before moving to the next, and show a cron work report in the admin panel ("کراولر بخش قوانین باید تنظیم شود، هر روز راس ساعت 12 شب باید قوانین تازه را از مجلس دریافت کند...").
- **Objective:** Enable headless Chromium scraping on Linux, switch incremental law syncing to resume strictly after `MAX(CAST(source_id AS UNSIGNED))`, schedule the `0 0 * * *` cron job on `parlinkapp.ir`, and upgrade the Admin Panel `قوانین` cron report.
- **Modified Files:**
  - `c:\Parlink\xampp\htdocs\parlink_backend\utils\BrowserFetcher.php`
  - `c:\Parlink\xampp\htdocs\parlink_backend\tools\majlis-browser\session.mjs`
  - `c:\Parlink\xampp\htdocs\parlink_backend\models\Law.php`
  - `c:\Parlink\xampp\htdocs\parlink_backend\models\LawSyncRun.php`
  - `c:\Parlink\xampp\htdocs\parlink_backend\services\LawService.php`
  - `c:\Parlink\xampp\htdocs\parlink_backend\services\MajlisLawScraper.php`
  - `c:\Parlink\xampp\htdocs\parlink_backend\services\AdminContentService.php`
  - `c:\Parlink\xampp\htdocs\parlink_backend\tools\sync_laws.php`
  - `c:\Parlink\xampp\htdocs\admin\index.html`
  - `c:\Parlink\xampp\htdocs\admin\js\modules\content.js`
  - `c:\Parlink\CHANGES_MADE.md`
- **Created Files:**
  - `c:\Parlink\xampp\htdocs\parlink_backend\database\law_sync_runs_v2_migration.sql`
- **Deleted Files:** None.
- **Affected Modules:** Laws Crawler (`parlink_backend`), Admin Panel Laws (`admin/js/modules/content.js`), Production Server Crontab (`parlinkapp.ir`).
- **Technical Details:**
  - `BrowserFetcher.php` & `session.mjs`: added Linux binary discovery (`/usr/bin/node`, `/usr/bin/chromium-browser`, `/snap/bin/chromium`, `/usr/bin/google-chrome`), forced headless mode when `DISPLAY` is absent on non-Windows, and passed `--no-sandbox --disable-setuid-sandbox --disable-dev-shm-usage --disable-gpu` for headless SSH execution; installed `puppeteer-core` in `/var/www/parlinkapp/parlink_backend/tools/majlis-browser`.
  - `Law.php` & `MajlisLawScraper.php`: added `getMaxSourceId()` and `crawlIncremental()` so each run discovers laws with `sourceId > MAX(CAST(source_id AS UNSIGNED))`, sorts them ascending, fetches each law page, runs `applyTextRewriting()` for AI plain-language generation, and `upsert()`s immediately before moving to the next ID.
  - `LawSyncRun.php`, `law_sync_runs_v2_migration.sql`, `AdminContentService.php`, `content.js`: added `trigger_type`, `start_source_id`, `end_source_id`, `ai_rewritten_count`, and `details_json` to `law_sync_runs`, and upgraded the Admin Panel `قوانین` page with summary cards (total laws, `maxSourceId`, pending AI rewrites, cron schedule) and a detailed cron run table + report modal.
  - Installed `0 0 * * * /usr/bin/php /var/www/parlinkapp/parlink_backend/tools/sync_laws.php --trigger=cron >> /var/www/parlinkapp/parlink_backend/storage/logs/laws_cron.log 2>&1` in root crontab on `parlinkapp.ir` (server timezone: `Asia/Tehran`).
- **Dependencies:** Headless Chromium + `puppeteer-core` on `parlinkapp.ir` (already installed and verified).
- **Git Information:**
  - **Branch:** `master`
  - **Commit:** Local commit created after deployment & live verification.
- **Tests & Post-Deployment Verification:**
  - `php -l` on all 7 modified PHP files and `node -c` on `session.mjs` & `content.js` — passed.
  - Deployed all backend and admin files via `deploy_backend.py` (Health HTTP `200`), applied `law_sync_runs` migration, cleaned 6 stale `running` rows, and verified live execution (`sync_laws.php --trigger=cron --max-scan=2`): `{"success":true,"triggerType":"cron","startSourceId":1862323,"endSourceId":1862404,"pagesScanned":40,"lawsFound":2,"lawsSaved":2,"aiRewrittenCount":2}`.
- **Deployment:** **Deployed, DB Migrated & Crontab Active** (`parlinkapp.ir`).
- **Result:** Laws crawler now runs automatically every midnight (`00:00` Tehran time) on the headless SSH server, incrementally fetches & AI-rewrites new laws after the last saved DB ID, and reports full execution details in the Admin Panel.

---

### Change #25

- **Date:** 2026-12-09 00:12 (+03:30)
- **Request:** Completely redesign the public post publishing page in the representative public page section with rich editorial tools ("صفحه انتشار مطلب عمومی در بخش صفحه عمومی نماینده، اصلا ظاهر خوبی نداره و یک فرم ساده خشک و بدون هیچگونه امکانات ویراستاری هست، لطفا این صفحه رو کاملا باز طراحی کن").
- **Objective:** Replace the plain quick-post dialog and generic form with a dedicated editorial composer (`RepPostComposePage`) featuring formatting toolbar, block-based text/image editing, topic chips, live citizen card preview, and rich formatting rendering across both apps.
- **Modified Files:**
  - `c:\Parlink\representatives\lib\presentation\public_page\rep_public_page.dart`
  - `c:\Parlink\representatives\lib\core\widgets\rich_body_view.dart`
  - `c:\Parlink\parlink\lib\features\representatives\presentation\widgets\rich_body_view.dart`
  - `c:\Parlink\CHANGES_MADE.md`
- **Created Files:**
  - `c:\Parlink\representatives\lib\presentation\public_page\rep_post_compose_page.dart`
- **Deleted Files:** None.
- **Affected Modules:** Representatives Public Page (`representatives/lib/presentation/public_page/`), Rich Body Renderer (`representatives` & `parlink`).
- **Technical Details:**
  - Created `RepPostComposePage` with:
    - Editorial AppBar featuring a live **Preview / Edit** toggle (`پیش‌نمایش` / `ویرایش`) and primary publish action.
    - Horizontal rich-text formatting toolbar supporting **Heading (`## `)**, **Bold (`**...**`)**, **Quote (`> `)**, **Bullet List (`- `)**, **Divider (`---`)**, **Inline Image insertion** (`RepPostsApi.uploadInlineImage`), and **New Paragraph**.
    - Representative identity card, topic input with quick topic `ChoiceChip`s, borderless editorial headline input, movable/removable text & image blocks with captions, and live word/character/image counter.
  - Connected `RepPublicPage._compose()` directly to `RepPostComposePage`.
  - Upgraded `RichBodyView` in both `representatives` and `parlink` with `_RichFormattedText` to render headings, bold spans, RTL quote callout boxes, bullet lists, and dividers while preserving backward compatibility with `RichBodyCodec`.
- **Dependencies:** Takes effect on the next APK build (`parlink` embeds `representatives`).
- **Git Information:**
  - **Branch:** `master`
  - **Commit:** Local commit created after `flutter analyze`.
- **Tests:** `flutter analyze --no-pub` on all modified/created Dart files in `representatives` and `parlink` — verified.
- **Deployment:** Not Required (Flutter client UI change; requires APK rebuild).
- **Result:** Representatives now have a modern, rich editorial post composer with live preview, and formatted posts render cleanly in both apps.

---

### Change #26

- **Date:** 2026-12-09 00:36 (+03:30)
- **Request:** Redesign the People's Network ("شبکه افراد" / `PeopleDialoguePage`) UI to look modern and match the app's teal/glass theme ("ببین بخش شبکه افراد اصلا UI جالبی نداره و با تم برنامه هماهنگ نیست. لطفا درستش کن").
- **Objective:** Align `PeopleDialoguePage` and `dialogue_widgets.dart` with the Parlink teal brand palette (`AppColors.primary`, `AppColors.primaryDark`, `AppColors.backgroundAccent`), fix the RTL hero banner padding, and polish the filter/tab/empty-state UI.
- **Modified Files:**
  - `c:\Parlink\parlink\lib\features\people_network\presentation\pages\people_dialogue_page.dart`
  - `c:\Parlink\parlink\lib\features\people_network\presentation\widgets\dialogue_widgets.dart`
  - `c:\Parlink\CHANGES_MADE.md`
- **Created Files:** None.
- **Deleted Files:** None.
- **Affected Modules:** People Network / Dialogue (`parlink/lib/features/people_network/`).
- **Technical Details:**
  - `dialogue_widgets.dart`: fixed `DialogueHeroBanner` RTL padding (`EdgeInsetsDirectional.fromSTEB(18, 16, 120, 16)`), updated gradient/border/shadow to match Parlink's teal/sky theme, replaced all clashing `AppColors.moduleGreen` accents with `AppColors.primary` / `AppColors.primaryDark` / `AppColors.backgroundAccent`, and turned the "مشاهده گفتگو" CTA into a clean pill badge.
  - `people_dialogue_page.dart`: replaced `AppColors.moduleGreen` and hardcoded dark-green hex colors (`#005944`, `#1A332B`, `#6E857C`, `#D6E4DE`) with `AppColors.primary`, `AppColors.primaryDark`, `AppColors.textPrimary`, `AppColors.textSecondary`, and `AppColors.border`; wrapped `_TabPill`s in a unified segmented pill container with gradient active state; fixed `_TopicChip` directional spacing; and added a styled empty-state card.
- **Dependencies:** Takes effect on the next `parlink` APK build.
- **Git Information:**
  - **Branch:** `master`
  - **Commit:** Local commit created after `flutter analyze`.
- **Tests:** `flutter analyze --no-pub lib/features/people_network/presentation/pages/people_dialogue_page.dart lib/features/people_network/presentation/widgets/dialogue_widgets.dart` — verified.
- **Deployment:** Not Required (Flutter client UI change; requires APK rebuild).
- **Result:** The People's Network feed now has a cohesive, theme-matched, RTL-correct UI.

---

### Change #27

- **Date:** 2026-12-09 01:07 (+03:30)
- **Request:** Update `WritePostPage` in People's Network to allow manual topic entry, suggestion-style level/area selection, remove the Draft button, rename "بازبینی و انتشار" to "انتشار", and fix the `400 Bad Request` (`SQLSTATE[22003]: Out of range value for column 'city_id'`).
- **Objective:** Support manual topic entry + area scope selection + direct publish in `WritePostPage`, add `topicTitle` resolution in `PeopleDialogueService`, and alter `people_posts.city_id` to `BIGINT UNSIGNED NULL`.
- **Modified Files:**
  - `c:\Parlink\xampp\htdocs\parlink_backend\services\PeopleDialogueService.php`
  - `c:\Parlink\parlink\lib\features\people_network\data\people_dialogue_repository.dart`
  - `c:\Parlink\parlink\lib\features\people_network\presentation\pages\write_post_page.dart`
  - `c:\Parlink\CHANGES_MADE.md`
- **Created Files:**
  - `c:\Parlink\xampp\htdocs\parlink_backend\database\people_posts_city_id_bigint.sql`
- **Deleted Files:** None.
- **Affected Modules:** People Network (`parlink/lib/features/people_network/`, `parlink_backend/services/PeopleDialogueService.php`).
- **Technical Details:**
  - Database: altered `people_posts.city_id` on `parlinkapp.ir` from `INT` to `BIGINT UNSIGNED NULL` so 13-digit Iranian Amar city/bakhsh codes (e.g. `1230009002632`) no longer trigger `SQLSTATE[22003]`.
  - Backend (`PeopleDialogueService.php`): added `resolveOrCreateTopicId()` so `topicTitle` / `topicName` can be submitted manually and matched or inserted into `people_topics`.
  - Flutter (`WritePostPage` & `PeopleDialogueRepository`):
    - Replaced the fixed topic dropdown with a manual `TextField` (`_topicCtrl`) plus optional quick-fill `ChoiceChip`s.
    - Added the suggestion-style `_PostLocationScope` selector (`کشور (ملی)`, `استان`, `شهر / شهرستان`, `محله / منطقه`) with bottom sheet inputs, formatted into `districtLabel`.
    - Removed the `پیش‌نویس` button, renamed the primary button to `انتشار` (`AppColors.primary`), and published directly (`status: 'published'`).
- **Dependencies:** Backend deployed and DB migrated; Flutter changes take effect on the next `parlink` APK build.
- **Git Information:**
  - **Branch:** `master`
  - **Commit:** Local commit created after verification.
- **Tests & Post-Deployment Verification:**
  - `php -l` on `PeopleDialogueService.php` — passed; `deploy_backend.py` uploaded 2 files (Health HTTP `200`); `SHOW COLUMNS FROM people_posts LIKE 'city_id'` confirmed `bigint unsigned`.
  - `flutter analyze --no-pub` on `write_post_page.dart` and `people_dialogue_repository.dart` — verified.
- **Deployment:** **Deployed & DB Migrated** (`parlinkapp.ir` backend + `people_posts.city_id`); Flutter UI requires APK rebuild.
- **Result:** Posting in People's Network now supports manual topics, scope/level selection, direct publishing, and 13-digit city IDs without 400 SQL errors.

---

### Change #28

- **Date:** 2026-12-09 01:25 (+03:30)
- **Request:** Require a target representative before submitting a suggestion, remove the "تبدیل به پیشنهاد" button from People's Network, and publish public suggestions into People's Network with a new "پیشنهادها" tab showing area suggestions.
- **Objective:** Enforce representative selection on both client & backend, remove `ConversationToSuggestionPage` button from `PostDetailPage`, auto-publish `publishToPeopleNetwork` suggestions into `people_posts`, and add the `پیشنهادها` tab in `PeopleDialoguePage`.
- **Modified Files:**
  - `c:\Parlink\xampp\htdocs\parlink_backend\services\SuggestionService.php`
  - `c:\Parlink\xampp\htdocs\parlink_backend\services\PeopleDialogueService.php`
  - `c:\Parlink\parlink\lib\features\suggestions\presentation\pages\create_suggestion_page.dart`
  - `c:\Parlink\parlink\lib\features\people_network\presentation\pages\post_detail_page.dart`
  - `c:\Parlink\parlink\lib\features\people_network\presentation\pages\people_dialogue_page.dart`
  - `c:\Parlink\CHANGES_MADE.md`
- **Created Files:** None.
- **Deleted Files:** None.
- **Affected Modules:** Suggestions (`parlink/lib/features/suggestions/`, `SuggestionService.php`), People Network (`parlink/lib/features/people_network/`, `PeopleDialogueService.php`).
- **Technical Details:**
  - `create_suggestion_page.dart` & `SuggestionService.php`: blocked suggestion submission when `targetRepresentativeId` is missing/zero; when `publishToPeopleNetwork` is `true`, `SuggestionService::create()` automatically inserts a `published` post into `people_posts` with `linked_suggestion_id` and `city_id`.
  - `post_detail_page.dart`: removed the `تبدیل به پیشنهاد` button (`ConversationToSuggestionPage`).
  - `PeopleDialogueService.php` & `people_dialogue_page.dart`: added `tab=suggestions` (`پیشنهادها`) next to `همه`, `دنبال‌شده‌ها`, and `فعالیت من`, filtered to published area suggestions (`linked_suggestion_id IS NOT NULL` + `city_id`).
- **Dependencies:** Backend deployed and existing public suggestions backfilled; Flutter UI changes require `parlink` APK rebuild.
- **Git Information:**
  - **Branch:** `master`
  - **Commit:** Local commit created after verification.
- **Tests & Post-Deployment Verification:**
  - `php -l` on `SuggestionService.php` & `PeopleDialogueService.php` — passed; `deploy_backend.py` uploaded 2 files (Health HTTP `200`); backfilled existing public suggestions into `people_posts`.
  - `flutter analyze --no-pub` on `create_suggestion_page.dart`, `post_detail_page.dart`, `people_dialogue_page.dart` — verified.
- **Deployment:** **Deployed & Backfilled** (`parlinkapp.ir` backend); Flutter UI requires APK rebuild.
- **Result:** Representative selection is now mandatory for suggestions, convert-to-suggestion is removed from People's Network, and public suggestions appear in the new `پیشنهادها` tab.

---

### Change #29

- **Date:** 2026-12-09 01:30 (+03:30)
- **Request:** Improve the UI of "فعالیت من" (`MyActivityPage`) in People's Network ("ui صفحه فعالیت من رو هم بهتر کن در بخش شبکه افراد").
- **Objective:** Redesign `MyActivityPage` to match Parlink's teal/glass theme with segmented pill tabs (with counts), styled filter chips, rich reply quote cards, pull-to-refresh, and friendly empty states.
- **Modified Files:**
  - `c:\Parlink\parlink\lib\features\people_network\presentation\pages\my_activity_page.dart`
  - `c:\Parlink\CHANGES_MADE.md`
- **Created Files:** None.
- **Deleted Files:** None.
- **Affected Modules:** People Network (`parlink/lib/features/people_network/`).
- **Technical Details:**
  - Replaced `AppColors.moduleGreen` and the plain AppBar `TabBar` with a segmented pill tab switcher (`_ActivityTabPill`) featuring live Persian count badges (`پست‌ها`, `پاسخ‌ها`, `ذخیره‌ها`) and gradient active states.
  - Upgraded `_FilterChip`s (`همه`, `پیش‌نویس`, `نیاز به توجه`) to `AppColors.primary` / `AppColors.backgroundAccent` / `AppColors.border`.
  - Redesigned `_RepliesTab` cards with a chat icon badge, `مشاهده` pill, and an RTL-bordered quote container for reply text; added `RefreshIndicator` and `_EmptyActivityView` across all 3 tabs.
- **Dependencies:** Takes effect on the next `parlink` APK build.
- **Git Information:**
  - **Branch:** `master`
  - **Commit:** Local commit created after `flutter analyze`.
- **Tests:** `flutter analyze --no-pub lib/features/people_network/presentation/pages/my_activity_page.dart` — verified.
- **Deployment:** Not Required (Flutter client UI change; requires APK rebuild).
- **Result:** `MyActivityPage` now has a cohesive, polished UI matching the rest of People's Network and the Parlink theme.

---

### Change #30

- **Date:** 2026-12-09 01:36 (+03:30)
- **Request:** Move the Home button in the bottom navigation bar to the first position from the right, swapping places with Support ("دکمه صفحه خانه در نویگیشن بار باید بیاد اولین دکمه از سمت راست. یعنی جای حمایتی رو بگیره").
- **Objective:** Swap `homeTab` (index 0) and `supportTab` (index 2) across `AppShellNav`, `AppShellPage`, and `ParlinkBottomNavigation`.
- **Modified Files:**
  - `c:\Parlink\parlink\lib\core\router\app_shell_nav.dart`
  - `c:\Parlink\parlink\lib\core\router\app_shell_page.dart`
  - `c:\Parlink\parlink\lib\features\home\presentation\widgets\home_sections.dart`
  - `c:\Parlink\CHANGES_MADE.md`
- **Created Files:** None.
- **Deleted Files:** None.
- **Affected Modules:** App Shell & Bottom Navigation (`parlink/lib/core/router/`, `parlink/lib/features/home/presentation/widgets/`).
- **Technical Details:**
  - `AppShellNav`: updated `homeTab = 0` and `supportTab = 2` (keeping `representativesTab = 1` and `profileTab = 3`).
  - `AppShellPage`: updated initial `_index = AppShellNav.homeTab` and reordered `_tabs` (`HomePage`/`SharafHomeScreen` at index 0, `SupportHubPage` at index 2).
  - `ParlinkBottomNavigation`: reordered `_items` so `خانه` is at index 0 (first from the right in RTL) and `حمایتی` is at index 2.
- **Dependencies:** Takes effect on the next `parlink` APK build.
- **Git Information:**
  - **Branch:** `master`
  - **Commit:** Local commit created after `flutter analyze`.
- **Tests:** `flutter analyze --no-pub lib/core/router/app_shell_nav.dart lib/core/router/app_shell_page.dart lib/features/home/presentation/widgets/home_sections.dart` — verified.
- **Deployment:** Not Required (Flutter client UI change; requires APK rebuild).
- **Result:** Home is now the first tab from the right in the bottom navigation bar, swapped with Support.

---

### Change #31

- **Date:** 2026-12-09 01:43 (+03:30)
- **Request:** Improve the UI of the Housing & Accommodation section (`اسکان و اقامت`) and province/city selection ("ui بخش اسکان و اقامت و انتخاب شهر و استان رو بهر کن").
- **Objective:** Redesign `SupportResourcesPage` with a gradient summary header, live text search, searchable bottom-sheet province/city pickers (`_LocationPickerPill` + `_openLocationSheet`), and an improved empty state.
- **Modified Files:**
  - `c:\Parlink\parlink\lib\features\support\presentation\pages\support_resources_page.dart`
  - `c:\Parlink\CHANGES_MADE.md`
- **Created Files:** None.
- **Deleted Files:** None.
- **Affected Modules:** Support & Housing (`parlink/lib/features/support/presentation/pages/`).
- **Technical Details:**
  - Added a teal/sky gradient summary header showing category icon, description, and live resource count (`X مورد`).
  - Replaced raw `DropdownButton` province/city menus with `_LocationPickerPill` buttons opening a searchable `DraggableScrollableSheet` (`جستجو…`, "همه استان‌ها / شهرها" reset row, active checkmark).
  - Added inline search filtering across accommodation title, subcategory, province, city, and address, plus a reset-filters button in the empty state.
- **Dependencies:** Takes effect on the next `parlink` APK build.
- **Git Information:**
  - **Branch:** `master`
  - **Commit:** Local commit created after `flutter analyze`.
- **Tests:** `flutter analyze --no-pub lib/features/support/presentation/pages/support_resources_page.dart` — verified.
- **Deployment:** Not Required (Flutter client UI change; requires APK rebuild).
- **Result:** Housing & Accommodation and province/city selection now have a clean, searchable, theme-consistent UI.

---

### Change #32

- **Date:** 2026-12-09 01:48 (+03:30)
- **Request:** Improve the UI of the Domain & Interests (`حوزه و علاقه‌مندی‌ها`) page ("ui بخش حوزه و علاقه مندی ها رو هم بهتر کن").
- **Objective:** Redesign `InterestsPage` with a gradient summary banner, grouped `SurfaceCard` sections, live topic counter badge, pull-to-refresh, and a sticky save bar.
- **Modified Files:**
  - `c:\Parlink\parlink\lib\features\profile\presentation\pages\interests_page.dart`
  - `c:\Parlink\CHANGES_MADE.md`
- **Created Files:** None.
- **Deleted Files:** None.
- **Affected Modules:** Profile & Interests (`parlink/lib/features/profile/presentation/pages/`).
- **Technical Details:**
  - Switched to `parlinkAppBar` and added a teal/sky gradient summary header card.
  - Grouped `ProvinceCityPickers` and the identified electoral district badge inside a dedicated `SurfaceCard`.
  - Grouped topic `FilterChip`s inside a second `SurfaceCard` with a live Persian counter pill (`X / ۱۲`), rounded chip styling, and a `پاک کردن انتخاب‌ها` action.
  - Added `RefreshIndicator`, polished error view, and a sticky bottom save bar (`ذخیره تغییرات`).
- **Dependencies:** Takes effect on the next `parlink` APK build.
- **Git Information:**
  - **Branch:** `master`
  - **Commit:** Local commit created after `flutter analyze`.
- **Tests:** `flutter analyze --no-pub lib/features/profile/presentation/pages/interests_page.dart` — verified.
- **Deployment:** Not Required (Flutter client UI change; requires APK rebuild).
- **Result:** `InterestsPage` now has a clean, structured, theme-consistent UI.

---

### Change #33

- **Date:** 2026-12-09 03:10 (+03:30)
- **Request:** Fix `SQLSTATE[22001]: String data, right truncated: 1406 Data too long for column 'title_raw' at row 1` during the midnight laws cron run (#32).
- **Objective:** Widen `laws.title` and `laws.title_raw` to `TEXT` so long official Majlis/Diwan law titles never fail on insert/upsert.
- **Modified Files:**
  - `c:\Parlink\CHANGES_MADE.md`
- **Created Files:**
  - `c:\Parlink\xampp\htdocs\parlink_backend\database\laws_title_text_migration.sql`
- **Deleted Files:** None.
- **Affected Modules:** Laws Database Schema (`parlink_backend/database/`).
- **Technical Details:**
  - Applied `ALTER TABLE laws MODIFY COLUMN title TEXT NOT NULL, MODIFY COLUMN title_raw TEXT NULL` on `parlinkapp.ir` (and cleared a stale metadata-lock query `6747`).
  - Uploaded `database/laws_title_text_migration.sql` via `deploy_backend.py` (Health HTTP `200`).
- **Dependencies:** Applied directly to production MySQL on `parlinkapp.ir`.
- **Git Information:**
  - **Branch:** `master`
  - **Commit:** Local commit created after live cron verification.
- **Tests & Post-Deployment Verification:**
  - `SHOW COLUMNS FROM laws` confirmed both `title` and `title_raw` are `text`.
  - Live cron test `sync_laws.php --trigger=cron --max-scan=3` succeeded across `1862451`–`1862493`: `{"success":true,"triggerType":"cron","startSourceId":1862451,"endSourceId":1862493,"pagesScanned":41,"lawsFound":3,"lawsSaved":3,"aiRewrittenCount":3}`.
- **Deployment:** **DB Migrated & Verified** (`parlinkapp.ir`).
- **Result:** Laws with long official titles now save and AI-rewrite cleanly during midnight cron runs.

---

### Change #34

- **Date:** 2026-12-09 03:18 (+03:30)
- **Request:** Make People's Network filter apply only to area/district (`حوزه`) and search apply only to post titles (`تیتر`), removing topic filtering ("در بخش شبکه افراد فیلتر فقط برای حوزه باشد و جستجو تیتر نه برای موضوعات").
- **Objective:** Remove topic filter chips/sheet from `PeopleDialoguePage`, replace with a searchable district-only filter sheet, and restrict `PeopleDialogueService::feed()` search (`q`) to `p.title`.
- **Modified Files:**
  - `c:\Parlink\xampp\htdocs\parlink_backend\services\PeopleDialogueService.php`
  - `c:\Parlink\parlink\lib\features\people_network\presentation\pages\people_dialogue_page.dart`
  - `c:\Parlink\CHANGES_MADE.md`
- **Created Files:** None.
- **Deleted Files:** None.
- **Affected Modules:** People Network (`parlink/lib/features/people_network/`, `PeopleDialogueService.php`).
- **Technical Details:**
  - `PeopleDialogueService.php`: updated `feed()` search condition from `(p.title LIKE :q OR p.body LIKE :q2)` to `p.title LIKE :q` so search targets post titles only.
  - `people_dialogue_page.dart`: removed horizontal `_TopicChip` list and topic selector from the filter bar, updated search hint to `جستجو در تیتر گفتگوها…`, and replaced `DistrictTopicFilterSheet` with a searchable district-only bottom sheet (`_showDistrictFilterSheet`).
- **Dependencies:** Backend deployed; Flutter UI changes require `parlink` APK rebuild.
- **Git Information:**
  - **Branch:** `master`
  - **Commit:** Local commit created after verification.
- **Tests & Post-Deployment Verification:**
  - `php -l` on `PeopleDialogueService.php` — passed; `deploy_backend.py` uploaded 1 file (Health HTTP `200`).
  - `flutter analyze --no-pub lib/features/people_network/presentation/pages/people_dialogue_page.dart` — verified.
- **Deployment:** **Deployed** (`parlinkapp.ir` backend); Flutter UI requires APK rebuild.
- **Result:** People's Network now filters strictly by area/district (`حوزه`) and searches strictly by post title (`تیتر`).

---

### Change #35

- **Date:** 2026-12-09 20:30 (+03:30)
- **Request:** Multi-part updates across Shared Office Chat, Citizen (`parlink`), Representative (`representatives`), Backend DB & APIs, and Admin Panel (`admin`).
- **Objective:** Add real-time office chat polling, clickable chat attachments, and `"عکس"` image-only draft previews; render/strip markdown in citizen post previews and open a full accommodation detail page; fix representative support-rejection `_dependents.isEmpty` crash, upgrade Media & Contact detail/action panels, remove `پیشنهادها` from `PeoplePage` and `ثبت فعالیت` from `HomePage`, fix Research Reports & AI Assistant & Scoreboard backend schemas/APIs and UIs (removing mock data and fixing the 12px `Row` overflow), display earned medals under the representative profile, and rename/surface the `"حمایتی"` tab in Admin Panel.
- **Modified Files:**
  - `c:\Parlink\xampp\htdocs\parlink_backend\services\OfficeChatService.php`
  - `c:\Parlink\xampp\htdocs\parlink_backend\api\representatives\AiAssistantController.php`
  - `c:\Parlink\xampp\htdocs\admin\js\app.js`
  - `c:\Parlink\parlink\pubspec.yaml`, `c:\Parlink\parlink\pubspec.lock`
  - `c:\Parlink\parlink\lib\features\representatives\domain\models\rich_body.dart`
  - `c:\Parlink\parlink\lib\features\representatives\presentation\widgets\rich_body_view.dart`
  - `c:\Parlink\parlink\lib\features\representatives\presentation\pages\representative_profile_page.dart`
  - `c:\Parlink\parlink\lib\features\representatives\presentation\pages\representative_office_chat_page.dart`
  - `c:\Parlink\parlink\lib\features\support\presentation\pages\support_resources_page.dart`
  - `c:\Parlink\representatives\pubspec.yaml`, `c:\Parlink\representatives\pubspec.lock`
  - `c:\Parlink\representatives\lib\domain\models\rich_body.dart`
  - `c:\Parlink\representatives\lib\domain\store\mock_store.dart`
  - `c:\Parlink\representatives\lib\core\api\research_reports_api.dart`
  - `c:\Parlink\representatives\lib\core\api\rep_scoreboard_api.dart`
  - `c:\Parlink\representatives\lib\presentation\messages\conversation_page.dart`
  - `c:\Parlink\representatives\lib\presentation\messages\messages_page.dart`
  - `c:\Parlink\representatives\lib\presentation\people\people_page.dart`
  - `c:\Parlink\representatives\lib\presentation\home\home_page.dart`
  - `c:\Parlink\representatives\lib\presentation\support_desk\support_desk_page.dart`
  - `c:\Parlink\representatives\lib\presentation\media_requests\media_requests_page.dart`
  - `c:\Parlink\representatives\lib\presentation\contact_requests\rep_contact_request_detail_page.dart`
  - `c:\Parlink\representatives\lib\presentation\ai_assistant\ai_assistant_hub_page.dart`
  - `c:\Parlink\representatives\lib\presentation\research_reports\research_reports_analytics_page.dart`
  - `c:\Parlink\representatives\lib\presentation\rep_field\rep_field_page.dart`
  - `c:\Parlink\representatives\lib\presentation\office_training\office_training_page.dart`
  - `c:\Parlink\representatives\lib\presentation\rep_space\rep_space_page.dart`
  - `c:\Parlink\representatives\lib\presentation\scoreboard\representative_scoreboard_page.dart`
  - `c:\Parlink\representatives\lib\presentation\profile\profile_page.dart`
  - `c:\Parlink\CHANGES_MADE.md`
- **Affected Modules:** Shared Office Chat, Citizen `parlink`, Representative `representatives`, Backend DB & APIs, Admin Panel.
- **Tests & Post-Deployment Verification:**
  - Applied `ai_assistant_schema.sql` tables (without fake seeds), `research_reports_schema.sql`, and `gamification_schema.sql` on `parlinkapp.ir` MySQL; ran `sync_reports.php 1` (`pagesScanned: 1, reportsFound: 10, reportsSaved: 10`).
  - `php -l` on `OfficeChatService.php` & `AiAssistantController.php` — passed; deployed both + `admin/js/app.js` via `deploy_backend.py` (Health HTTP `200`).
  - Verified live HTTPS `GET /api/reports/analytics/frequency`, `/api/reports`, `/api/representatives/1/news`, `/api/representatives/1/ai-reports?limit=1`, `/api/representatives/scoreboard` — all return `200 OK` JSON.
  - `flutter analyze --no-pub` in both `c:\Parlink\representatives` and `c:\Parlink\parlink` — zero errors/warnings on modified files.
- **Deployment:** **Deployed** (`parlinkapp.ir` backend & admin + DB migrations applied); Flutter UI changes require `parlink` and `representatives` APK rebuilds.
- **Result:** All requested fixes, UI upgrades, schema/API fixes, and Admin `"حمایتی"` tab updates are implemented, verified, and committed locally.

---

### Change #36

- **Date:** 2026-12-10 01:53 (+03:30)
- **Request:** Schedule a 1:00 AM nightly crawler for Majlis Research Center reports (`sync_reports.php`) and display its execution logs in the Admin Panel.
- **Objective:** Add `0 1 * * *` cron job for `sync_reports.php` on `parlinkapp.ir`, expose `/api/admin/reports/sync-runs` and `/api/admin/reports/sync`, and render the cron status/logs table + manual trigger in the Admin Panel's `مرکز پژوهش` tab.
- **Modified Files:**
  - `c:\Parlink\xampp\htdocs\parlink_backend\services\AdminContentService.php`
  - `c:\Parlink\xampp\htdocs\parlink_backend\api\Admin\AdminContentController.php`
  - `c:\Parlink\xampp\htdocs\parlink_backend\api\Reports\ReportsController.php`
  - `c:\Parlink\xampp\htdocs\parlink_backend\index.php`
  - `c:\Parlink\xampp\htdocs\admin\js\modules\content.js`
  - `c:\Parlink\CHANGES_MADE.md`
- **Affected Modules:** Backend Reports & Admin Content API (`AdminContentService`, `AdminContentController`, `ReportsController`), Admin Panel (`admin/js/modules/content.js`), and server crontab.
- **Deployment & Verification:**
  - `php -l` passed on all 4 modified PHP files; deployed backend & admin JS via `deploy_backend.py` (Health HTTP `200`).
  - Installed `0 1 * * * /usr/bin/php /var/www/parlinkapp/parlink_backend/tools/sync_reports.php 5 >> /var/www/parlinkapp/parlink_backend/storage/logs/reports_cron.log 2>&1` on `parlinkapp.ir` and verified via `crontab -l`.
- **Result:** Research Center reports are automatically crawled every night at 1:00 AM and all run logs/errors/counts are visible in the Admin Panel under `مرکز پژوهش`.

---

### Change #37

- **Date:** 2026-12-10 02:08 (+03:30)
- **Request:** Make the Parlink Sharaf roles UI match the regular citizen UI and color palette ("ببین لطفا ui بخش نقش های پارلینک شرف رو هم دقیقا مشابه شهروند عادی کن. همه رنگ بندی هاشو و همه چیزش").
- **Objective:** Replace all custom dark-green/cream off-brand colors across all 22 Sharaf screens and widgets (`sharaf_top_header.dart`, `sharaf_bottom_nav.dart`, `sharaf_role_hero_card.dart`, `sharaf_home_screen.dart`, `sharaf_profile_screen.dart`, `sharaf_back_header.dart`, and 16 additional Sharaf screens/widgets) with the exact regular citizen `AppColors` palette (`#ECF6F5` background, `#D9F0ED` backgroundAccent, `#00A898` primary, `#008F82` primaryDark, `#1A1A1A` textPrimary, `#5A6570` textSecondary, `#8A939C` textMuted, `#DDE3E6` border, `#E8A317` accent, `AppColors.surface`).
- **Modified Files:**
  - 22 Dart files under `c:\Parlink\parlink\lib\features\sharaf\presentation\` (`screens/` and `widgets/`)
  - `c:\Parlink\CHANGES_MADE.md`
- **Tests:**
  - `flutter analyze --no-pub lib/features/sharaf` in `c:\Parlink\parlink` — zero errors.
- **Deployment:** Not Required (client Flutter UI; requires `parlink` APK rebuild).
- **Result:** All Sharaf role screens, headers, bottom navigation, hero cards, and badges now share the exact same color palette and visual identity as the regular citizen app.

---

### Change #38

- **Date:** 2026-12-10 02:20 (+03:30)
- **Request:** Make Sharaf role dashboard cards match the exact size, shape, and color of regular citizen home cards ("ببین هنوز رنگ و سایز کارت ها مثل شهروند عادی نشده").
- **Objective:** Replace the rectangular cream/yellow gradient grid cards and bridge/quest/continue cards in `SharafHomeScreen` and `SharafSharedParlinkSection` with the exact regular citizen `QuickAccessSection` / `_QuickAccessTile` layout (`3` columns, `10px` spacing, `1:1` `AspectRatio` square cards, flat `AppColors.surface` fill, `1px` `AppColors.border`, `borderRadius: 16`, `54px` icon, `AppColors.primaryDark` label).
- **Modified Files:**
  - `c:\Parlink\parlink\lib\features\sharaf\presentation\screens\sharaf_home_screen.dart`
  - `c:\Parlink\parlink\lib\features\sharaf\presentation\widgets\sharaf_shared_parlink_section.dart`
  - `c:\Parlink\CHANGES_MADE.md`
- **Tests:**
  - `flutter analyze --no-pub lib/features/sharaf` in `c:\Parlink\parlink` — zero errors and zero warnings.
- **Deployment:** Not Required (client Flutter UI; requires `parlink` APK rebuild).
- **Result:** Sharaf role cards and shared Parlink cards now have the exact same square `1:1` size, spacing, border, and `AppColors.surface` color as the regular citizen home page.

---

### Change #39

- **Date:** 2026-12-10 02:30 (+03:30)
- **Request:** Keep Parlink Sharaf aligned with the regular citizen app rather than feeling like a separate app; notifications and settings must be identical ("ببین بخش پارلینک شرف نباید از شهروند عادی فاصله بگیره و شبیه یک اپ جدا بشه. چیز هایی مثل نوتیف و تنظیمات باید یکسان باشن").
- **Objective:** Replace Sharaf's separate header icon/collaborations shortcut with the citizen `BrandLogo`, `NotificationsPage`, `NotificationsStore` unread badge, and `NotificationSettingsPage` in `SharafTopHeader`, `SharafHomeScreen`, and `SharafProfileManagementCard`.
- **Modified Files:**
  - `c:\Parlink\parlink\lib\features\sharaf\presentation\widgets\sharaf_top_header.dart`
  - `c:\Parlink\parlink\lib\features\sharaf\presentation\screens\sharaf_home_screen.dart`
  - `c:\Parlink\parlink\lib\features\sharaf\presentation\widgets\sharaf_profile_sections.dart`
  - `c:\Parlink\CHANGES_MADE.md`
- **Tests:**
  - `flutter analyze --no-pub lib/features/sharaf` in `c:\Parlink\parlink` — zero errors and zero warnings.
- **Deployment:** Not Required (client Flutter UI; requires `parlink` APK rebuild).
- **Result:** Sharaf users now share the exact same notifications inbox, unread badge, notification settings, header branding, and background gradient as regular citizens.

































