# Parlink — Architectural & Technical Context (`PROJECT_CONTEXT.md`)

> **Last Updated:** 2026-12-08  
> **Authoritative Source Rule:** If any detail here conflicts with source code, the source code is authoritative; update this document accordingly.

---

## 1. Project Description & Objectives

**Parlink (پارلینک)** is a multi-role Iranian civic participation and parliamentary engagement ecosystem connecting:
1. **Citizens:** Explore Majlis laws (with AI Q&A and legislative history), play the gamified Law Game, follow Majlis representatives & city council members, review votes/stances/promises, submit suggestions, engage in People Dialogue & regional Network rooms, message MP offices, schedule meetings, attend live Virtual Sessions, and apply for housing/financial support or earn civic rewards.
2. **Representatives & Office Chiefs:** Manage constituent requests/cases, office chats, meetings, public page posts, votes/stances, promises, hot topics, live broadcasts, media interviews, executive agency correspondence, Research Center feedback, office training, and AI performance/news digests.
3. **Parlink Sharaf (پارلینک شرف):** An elite/student/researcher civic policy network integrated into the main mobile app with role-based access (university students, school students, researchers, coordinators, media, etc.), strategic issues, workgroups, peer/coordinator reviews, AI policy studio, and a Parliament policy packet bridge.
4. **Operations Admins:** Moderate users, representatives, city councils, laws, media, Law Game content, virtual sessions, meetings, CMS, notifications, rewards, Sharaf workflows, and security/audit logs.

---

## 2. Technology Stack & Frameworks

| Layer | Technologies / Versions | Notes |
| :--- | :--- | :--- |
| **Mobile Frontend (`parlink/`, `representatives/`)** | Flutter / Dart SDK `^3.12.2`, `flutter_bloc ^9.1.1`, `flutter_riverpod ^3.4.1`, `easy_localization ^3.0.8` (FA, RTL), `http ^1.6.0`, `shared_preferences ^2.5.5`, `livekit_client ^2.13.1`, `firebase_core`, `firebase_messaging`, `google_sign_in ^7.2.0`, `persian_datetime_picker ^3.2.0`, `cached_network_image ^4.0.4`, `video_player ^2.10.0`, `image_picker ^1.2.3`, `file_picker ^13.4.1`, `permission_handler ^13.0.1` | Android `applicationId = app.parlinkapp.ir`, `minSdk >= 23`, `Vazirmatn` font. `parlink` embeds `representatives` as a local path dependency (`parlink_representatives`). |
| **Web Frontend (`parlink_web/`, `representatives_web/`)** | Flutter Web / Dart SDK `^3.12.2`, `http`, `livekit_client`, `shared_preferences`, `cached_network_image`, `persian_datetime_picker` | Responsive layout (desktop ≥1080, tablet 700–1080, mobile <700). `parlink_web` embeds `representatives_web`. |
| **Backend API (`parlink_backend/`)** | PHP `8.2.12` (local XAMPP) / PHP `8.3-FPM` (prod), custom OOP MVC-lite (`Router`, `Database` PDO, `Controller` → `Service` → `Model`), `strict_types=1` | Case-insensitive PSR-4-like `Parlink\` autoloader in `bootstrap.php`. JSON REST API under `/parlink_backend`. |
| **Database** | MySQL / MariaDB (`InnoDB`, `utf8mb4_unicode_ci`) | Local DB: `parlink` on `127.0.0.1:3306` (`root`, empty password). |
| **Admin Panel (`admin/`)** | Vanilla HTML5 / CSS3 / ES6+ JavaScript SPA | RTL Persian UI (`Vazirmatn`), `fetch` + `XMLHttpRequest` upload progress, `localStorage` session. |
| **Live Media SFU** | LiveKit Server (`wss://parlinkapp.ir`, port `7880`) | Backend issues room access tokens and receives `/api/livekit/webhook`. |
| **AI / LLM & Scraping** | OpenAI-compatible API (`GapGptClient` → `https://nproxy.pxforge.workers.dev/v1`, model `nvidia/nemotron-3.5-lightning-30b-a3b`), Bynara daemon (`https://router.bynara.id/v1/chat/completions`, `agnes-3-flash`), Puppeteer (`puppeteer-core ^24.15.0` in `tools/majlis-browser/`) | Scrapers pull laws, research reports, and Period 36 MPs from `https://rc.majlis.ir`. |
| **Notifications & SMS** | Firebase Cloud Messaging (FCM HTTP v1 via `firebase-service-account.json`), SMS.ir (`https://api.sms.ir/v1/send/verify`, template `752381`) | Local config defaults SMS provider to `mock`. |

---

## 3. Overall Software Architecture

### 3.1. Unified Multi-Role App Architecture (Mobile & Web)
- **`parlink/`** is the single Android/iOS entry point (`ParlinkApp`).
  - `UnifiedHomeGate` (`parlink/lib/core/router/unified_home_gate.dart`) listens to `rep_store.MockStore.instance`: if `sessionPhone.isNotEmpty` (authenticated as `representative` or `office_chief`), it renders `parlink_representatives`'s `AppShellPage` (5-tab rep workspace); otherwise it renders `parlink`'s `AppShellPage`.
  - Inside `parlink`'s `AppShellPage` (`parlink/lib/core/router/app_shell_page.dart`), 4 tabs are shown (`SupportHubPage`, `RepresentativesPage`, Home, `ProfilePage`). If the cached user has `isSharafUser == true`, the Home tab renders `SharafHomeScreen(isStandalone: false)` instead of `HomePage`.
  - **`parlink_web/`** mirrors this pattern via its own `AuthGatePage` and `UnifiedHomeGate` switching between `parlink_representatives_web` and `parlink_web` shells.
- **Note on `representatives/`:** Although `representatives/pubspec.yaml` description still says *"interactive UI-only demo (mock data, no backend)"*, `main.dart` sets `MockStore.remoteEnabled = true` and `representatives/lib/core/api/*` implements 23 live API clients pointing to `https://parlinkapp.ir/parlink_backend` (with `MockStore` acting as reactive state/fallback cache).

### 3.2. Backend Architecture (`xampp/htdocs/parlink_backend/`)
- **Single Front Controller:** All HTTP requests rewrite to `index.php`, which strips `mount_path` (`/parlink_backend`) and dispatches via `Core\Router`.
- **Dependency Injection (`bootstrap.php`):** Manually instantiates `$db` (`PDO`), models, services, middleware, and controllers, returning an associative `$app` container array.
- **Controller → Service → Model Pattern:**
  - `api/*Controller.php` — Parses `Request::jsonBody()`, query params, or multipart uploads, calls services, returns `Response::success()` / `Response::json()` / `Response::error()`.
  - `services/*Service.php` — Business rules, validation (`ValidationException`), external API calls (`GapGptClient`, `SmsIrService`, `PushNotificationService`), and cross-service triggers (e.g., awarding `PointsService` points, dispatching `NotificationService` alerts).
  - `models/*.php` — Prepared-statement PDO queries against MySQL tables.
- **Database Auto-Migration / Audit:** `bootstrap.php` runs `$adminAuditService->ensureTable()` on boot; other schema changes are stored in `database/*.sql` and executed via `tools/migrate_*.php` or `tools/ensure_schemas.php`.

### 3.3. Admin Panel Architecture (`xampp/htdocs/admin/`)
- Served statically from `/admin` (`index.html`), communicates with `/parlink_backend/api/admin/*` and `/api/auth/admin/login` via `AdminApi` (`js/admin-api.js`).
- Dynamically resolves `DEFAULT_API` to `${protocol}//${hostname}/parlink_backend` (works seamlessly on both `127.0.0.1` and `parlinkapp.ir`).

---

## 4. Communication & External Integrations

1. **Client ↔ Backend:** JSON over HTTPS (`https://parlinkapp.ir/parlink_backend`) or HTTP locally (`http://127.0.0.1/parlink_backend`). `ApiClient` (both `parlink` and `parlink_web`) attaches `Authorization: Bearer <accessToken>` and transparently handles `401` via a single-flight `_tryRefresh()` lock calling `POST /api/auth/refresh` (rotating refresh tokens).
2. **Backend ↔ MySQL:** Direct PDO connection (`127.0.0.1:3306`, `utf8mb4`).
3. **Clients & Backend ↔ LiveKit SFU:**
   - Backend `VirtualSessionService` generates LiveKit JWTs using `config['livekit']` (`api_key`, `api_secret`, `wss://parlinkapp.ir`).
   - Flutter clients connect directly to LiveKit SFU via `livekit_client` for audio/video; text chat & Q&A flow through backend REST endpoints.
   - LiveKit server sends `room_finished` webhooks to `POST /api/livekit/webhook` (verified by `webhook_secret`) to mark sessions `ended`.
4. **Backend ↔ Firebase FCM:** `PushNotificationService` reads `config/firebase-service-account.json` to send FCM v1 push notifications to `user_device_tokens`.
5. **Backend ↔ SMS.ir:** `SmsIrService` sends 5-digit OTPs using template `752381` (`CODE` param) when `sms.provider === 'smsir'`; skipped when `mock`.
6. **Backend ↔ Google OAuth:** `GoogleIdTokenVerifier` validates Google Sign-In ID tokens against configured `google.client_ids` (Web + Android client IDs).
7. **Backend ↔ AI Upstream:**
   - `GapGptClient` sends chat completions to `https://nproxy.pxforge.workers.dev/v1/chat/completions` (`nvidia/nemotron-3.5-lightning-30b-a3b`) with `reasoning_effort: none` and fallback to `reasoning_content`. Used by `LawChatService`, `LawHistoryService`, `LawTextRewriter`, `ReportTextRewriter`, `AiPerformanceReportService`, `RepNewsMonitorService`, and `SharafAiService`.
   - `NvidiaAiController` exposes `POST /ai` & `/api/ai` supporting both JSON `access_token` and `Authorization: Bearer` headers, and both legacy `message` and OpenAI-compatible `messages` payloads, forwarding to the configured upstream in `config.local.php`.
   - Standalone `parlink-laws-rewriter` daemon on prod uses Bynara (`agnes-3-flash`) directly against MySQL.
8. **Backend ↔ Majlis Research Center (`rc.majlis.ir`):** `MajlisLawScraper`, `MajlisReportScraper`, and `MajlisRepresentativeScraper` fetch laws, research reports, and Period 36 MP records/photos via `HttpFetcher` or `BrowserFetcher` (`tools/majlis-browser/session.mjs` Puppeteer).

---

## 5. Authentication & Authorization Mechanisms

1. **Citizen OTP Auth:** `POST /api/auth/otp/send` → `POST /api/auth/otp/verify` → either issues JWTs directly (if `profile_completed`) or returns `needsRegistration: true` + `registrationToken` for `POST /api/auth/register/complete`.
2. **Citizen Google Auth:** `POST /api/auth/google` (ID token verification) → if new user, `POST /api/auth/google/complete`.
3. **Representative / Office Chief Auth (2FA):** `POST /api/auth/password/login` validates `username` + `password_hash`, blocks standard OTP login via `assertNotPasswordAccount()`, and triggers OTP to registered phone → `POST /api/auth/password/verify-otp` issues tokens.
4. **Admin Auth:** `POST /api/auth/admin/login` validates `username`, `password_hash`, `is_active`, and `role === 'admin'`, issuing JWTs directly without OTP. Enforced by `AdminMiddleware` (plus mutation rate limiting & `admin_audit_logs`).
5. **Parlink Sharaf Auth & Dual JWT Resolution:**
   - Dedicated OTP flow (`/api/sharaf/auth/send-otp`, `/verify-otp`, `/onboard`) issuing JWTs with `sub = sharaf_users.id`.
   - `SharafAuthMiddleware::resolveSharafUser()` seamlessly accepts **both** Sharaf tokens and main-app `type === 'access'` tokens (`sub = users.id` mapped via `SharafUser::findByMainUserId()`), enabling unified login from the main app.
6. **User Roles (`users.role` ENUM):** `'citizen'`, `'office_chief'`, `'admin'`, `'representative'` (plus Sharaf internal `role_id` in `sharaf_roles` / `sharaf_users`).

---

## 6. Database Structure Overview (`database/*.sql`)

- **Core & Auth (`schema.sql`):** `provinces`, `cities`, `users`, `otp_verifications`, `refresh_tokens`, `registration_sessions` (plus `villages`, user profile columns `avatar_url`, `gender`, `birth_date`, `bio`).
- **Home & Notifications:** `home_quick_access`, `home_banners`, `civic_updates`, `user_feed_preferences`, `user_notifications`, `rep_app_settings`, `user_device_tokens` (via `migrate_device_tokens.php`).
- **Laws, Reports & Law Game:** `laws`, `law_sync_runs`, `law_history_cache`, `research_reports`, `report_sync_runs`, `user_game_stats`, `law_game_categories`, `law_game_levels`, `law_game_questions`, `law_game_question_options`, `law_game_answer_keys`, `law_game_daily_laws`, `user_law_game_progress`, `law_game_badges`, `user_law_game_badges`, `law_game_attempts`.
- **Representatives & Workspace:** `representatives`, `representative_sync_runs`, `rep_domains`, `representative_workspace`, `rep_posts`, `rep_post_likes`, `rep_post_saves`, `rep_post_comments`, `rep_post_comment_likes`, `rep_post_comment_reports`, `rep_page_followers`, `rep_hot_topics`, `rep_hot_topic_confirmations`, `rep_votes_stances`, `rep_live_reminders`, `rep_promises`, `field_news`, `office_trainings`, `office_training_progress`, `executive_agencies`, `executive_agency_messages`, `research_center_feedback`, `rep_ai_performance_reports`, `rep_news_preferences`, `rep_specialized_news`, `rep_pinned_news`.
- **Rep Gamification:** `representative_feedbacks`, `representative_scores`, `rep_badge_definitions`, `representative_badges`.
- **Civic Engagement, Dialogue & Network:** `suggestions`, `suggestion_supports`, `suggestion_comments`, `network_rooms`, `network_messages`, `network_message_reactions`, `network_polls`, `network_poll_options`, `network_poll_votes`, `people_topics`, `people_posts`, `people_post_replies`, `people_post_saves`, `people_topic_follows`, `people_post_follows`, `people_post_reports`, `people_post_appeals`.
- **Constituent Services & Sessions:** `contact_requests`, `office_chat_messages`, `office_citizen_cases`, `meetings`, `meeting_logs`, `virtual_sessions`, `virtual_session_participants`, `virtual_session_messages`, `virtual_session_questions`, `virtual_session_question_likes`, `virtual_session_reminders`.
- **City Council:** `councils`, `council_commissions`, `council_members`, `city_resolutions`, `council_member_follows`, `council_suggestions`, `council_suggestion_supports`.
- **Media, Support & Points:** `media_organizations`, `media_posts`, `media_post_likes`, `media_interview_requests`, `support_resources`, `loan_programs`, `credit_profiles`, `support_requests`, `user_points` / `reward_offers` (via `migrate_citizen_points.php`).
- **Parlink Sharaf (`sharaf_schema.sql`):** `sharaf_roles`, `sharaf_users`, `sharaf_issues`, `sharaf_workgroups`, `sharaf_invitations`, `sharaf_collaborations`, `sharaf_records`, `sharaf_record_versions`, `sharaf_feedbacks`, `sharaf_badges`, `sharaf_user_badges`, `sharaf_parliament_packets`, `sharaf_portfolio_works`, `sharaf_posts`, `sharaf_ai_drafts`, `sharaf_student_tasks`, `sharaf_student_task_claims`, `sharaf_school_observations`, `sharaf_workspace_messages`, `sharaf_presskit_briefs`, `sharaf_events`.
- **Admin Audit:** `admin_audit_logs`.

---

## 7. Coding Standards, Rules & Known Technical Constraints

1. **Flutter Accessibility & Maestro (`c:\Parlink\.gemini\rules\accessibility.md`):** Every interactive component, form field, and navigation tab must expose a stable `screen.component.element` identifier in `SemanticsIds` (`parlink/lib/core/semantics/app_semantics.dart` or `RepSemanticsIds`) with proper semantic roles (`button`, `textField`, `selected`, `checked`) without wrapping purely decorative elements.
2. **Android Dependency Overrides (`parlink/pubspec.yaml`):**
   - `permission_handler_android` pinned to `13.0.1` (local Android SDK is 36; 14.x requires SDK 37).
   - `google_sign_in_android` pinned to `7.2.16` (7.2.17 misses `ResultUtils.kt` and breaks `assembleRelease`).
   - `path_provider_foundation` pinned to `2.4.1`.
   - `build.gradle.kts` release build currently uses `signingConfigs.getByName("debug")` (needs production keystore before store release).
   - **Flutter 3.50.2 Android Build Note:** Flutter `3.50.2` checks for Gradle `>= 9.3.1` and AGP `>= 9.1.1`. `parlink/android/` is configured with Gradle `9.3.1` (`gradle-wrapper.properties`), AGP `9.1.1`, Kotlin Gradle Plugin `2.4.10` (`settings.gradle.kts`), and `https://maven.myket.ir` ahead of `google()` / `mavenCentral()` (replacing the broken `maven.aliyun.com` mirror). On hosts where `dl.google.com` times out, the user-level Gradle init script `C:\Users\Administrator\.gradle\init.d\myket-mirror.gradle` supplies `https://maven.myket.ir` to Flutter's `:gradle` included build (`flutter_tools/gradle`) so `flutter build apk` runs directly without extra flags.
3. **PHP Case-Sensitivity & Autoloading:** Directory names under `parlink_backend/api/` and `models/` have mixed casing (`RepSpace` vs `auth`, `PeopleDialogue` vs `laws`). `bootstrap.php` handles this dynamically for `Parlink\*` namespaces, so new classes must follow `Parlink\<Folder>\<ClassName>`.
4. **Secrets & Legacy Configs:**
   - AI upstream keys (`ai.api_key` / `AI_UPSTREAM_KEY`), LiveKit secrets (`livekit.*`), and Bynara keys are read from `config/config.local.php`, `.deploy-secrets`, or environment variables (no hardcoded `nvapi-` or `sk-nry-` keys remain in tracked PHP/Python source files). Note: `parlink/lib/features/sharaf/data/datasources/sharaf_api_client.dart` still embeds the public client `aiAccessToken` matching `NvidiaAiController::DEFAULT_ACCESS_TOKEN` unless overridden via `AI_ACCESS_TOKEN` / `ai.proxy_access_token`.
   - `xampp/htdocs/.env` and `.env.production` belong to an earlier `hoda` / `bahamcity.ir` configuration and are **not** loaded by `parlink_backend` (which uses `config/config.php` + `config/config.local.php`).
5. **Git Repository:** Initialized at `c:\Parlink` with `.gitignore` excluding `.deploy-secrets`, `DEPLOY_INFO.md`, `GapGPT API Key.txt`, `config.local.php`, `firebase-service-account.json`, XAMPP runtime/unrelated projects, `uploads/`, and build/generated caches.
6. **XAMPP Profile Note:** Windows PowerShell profile (`Microsoft.PowerShell_profile.ps1`) prints a non-fatal `Out-File` error looking for `C:\Users\Administrator\Desktop\Salin TV\_extract_log.txt` when starting PowerShell sessions; commands still execute with their true exit codes.
7. **Deployment Policy Override:** Per user instruction (2026-12-08), selective production deployments via `tools/deploy_backend.py` are pre-authorized after local testing without pausing for approval (`git push` remains strictly prohibited unless explicitly requested).
