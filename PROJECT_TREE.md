# Parlink — Project Directory & Module Map (`PROJECT_TREE.md`)

> **Root Directory:** `c:\Parlink`  
> **Last Updated:** 2026-12-08

---

## 1. Top-Level Workspace Overview

| Path | Category | Purpose |
| :--- | :--- | :--- |
| `parlink/` | Flutter Mobile App | Primary unified Android/iOS Flutter application for Citizens, Parlink Sharaf members, and (via embedded `parlink_representatives` package) Representatives/Office Chiefs. |
| `representatives/` | Flutter App / Package | Representatives & Office Chief workspace (`parlink_representatives`), linked as a local path dependency by `parlink/` and also runnable standalone. |
| `parlink_web/` | Flutter Web App | Responsive web client for Citizens (and embedded `parlink_representatives_web` for Representatives) targeting desktop, tablet, and mobile browsers. |
| `representatives_web/` | Flutter Web App / Package | Web-adapted Representatives & Office workspace (`parlink_representatives_web`), linked by `parlink_web/` and also runnable standalone. |
| `xampp/htdocs/parlink_backend/` | PHP Backend API | Custom PHP 8.2/8.3 REST API, MySQL schemas, migration/seeding CLI scripts, Majlis scrapers, AI proxies, and LiveKit integration. |
| `xampp/htdocs/admin/` | Admin Web Panel | Standalone RTL Persian Single-Page Application (Vanilla HTML/CSS/JS) for operational moderation, CMS, Law Game, City Councils, and Parlink Sharaf administration. |
| `tools/` | Ops & Automation Scripts | Python deployment scripts (`deploy_backend.py`), LiveKit server setup, database maintenance/verification scripts, asset generators, `parlink-laws-rewriter/` systemd worker, and `tg_manager.py`. |
| `xampp/` | Local Dev Environment | Local Windows XAMPP stack (Apache HTTP Server, PHP 8.2.12, MySQL/MariaDB, phpMyAdmin). |
| `.gemini/rules/` | Agent Rules | Project-level AI rules (`accessibility.md` for Flutter `SemanticsIds` & Maestro testability). |
| `.gitignore` | Git Exclusions | Root ignore rules excluding secrets, `DEPLOY_INFO.md`, XAMPP runtime/unrelated apps, uploads, large binaries, and build caches. |
| `xampp/htdocs/goaltime/` | Unrelated / Separate Project | Separate Django/Web project residing in shared XAMPP `htdocs` (`api/`, `dist/`, `django_app/`, `web/`). Not part of Parlink. |
| `xampp/htdocs/parlink/` | Empty Directory | Empty placeholder folder in `htdocs`. |
| Root Files | Misc / Reference / Secrets | `.deploy-secrets` (SSH credentials, **do not commit**), `GapGPT API Key.txt`, `Majlis Laws.zst` (compressed laws archive), `Parlink.fig` (Figma design binary), `تغییرات.docx` (Word changelog notes). |

### Ignored / Generated / Binary Directories (Not Recursively Enumerated)
- `*/.dart_tool/`, `*/build/`, `*/.idea/` — Dart/Flutter build caches and IDE metadata.
- `parlink/android/.gradle/`, `parlink/android/.kotlin/`, `parlink/android/build/`, `parlink/android/app/build/` — Gradle build artifacts.
- `parlink/assets/`, `parlink_web/assets/`, `representatives/assets/`, `representatives_web/assets/` — Static images, icons, onboarding illustrations, `Vazirmatn-FD-Regular.ttf`, and `fa.json` translations.
- `xampp/htdocs/parlink_backend/uploads/` — User/representative uploaded media (avatars, post media, attachments, `uploads/representatives/*.jpg` MP portraits).
- `xampp/htdocs/parlink_backend/tools/majlis-browser/node_modules/` — Node.js dependencies for Puppeteer (`puppeteer-core`).
- `xampp/apache/`, `xampp/mysql/`, `xampp/php/`, `xampp/phpMyAdmin/`, `xampp/licenses/`, etc. — XAMPP runtime binaries and server data.

---

## 2. Main Application Entry Points

- **Mobile App (Unified Citizen + Sharaf + Representative):** `parlink/lib/main.dart` → `ParlinkApp` → `/` (`SplashPage`) → `/onboarding` (`OnboardingPage`) → `/login` (`LoginPage`) → `/home` (`UnifiedHomeGate`).
- **Representatives Standalone Mobile App:** `representatives/lib/main.dart` → `ParlinkRepresentativesApp`.
- **Web App (Unified Citizen + Representative):** `parlink_web/lib/main.dart` → `ParlinkWebApp` → `/` (`AuthGatePage`) → `/home` (`UnifiedHomeGate`).
- **Representatives Standalone Web App:** `representatives_web/lib/main.dart` → `ParlinkRepresentativesApp`.
- **Backend REST API:** `xampp/htdocs/parlink_backend/index.php` (routes all requests via `xampp/htdocs/parlink_backend/.htaccess` on Apache or `parlink/nginx-parlink-backend.conf` on Nginx, bootstrapped by `xampp/htdocs/parlink_backend/bootstrap.php`).
- **Admin Panel:** `xampp/htdocs/admin/index.html` + `xampp/htdocs/admin/js/app.js`.

---

## 3. Backend (`xampp/htdocs/parlink_backend/`) — Organized by Layer & Module

### 3.1. Core Infrastructure, Config & Middleware
- `xampp/htdocs/parlink_backend/index.php` — Front controller registering all REST API routes (`/api/...` and `/ai`) and dispatching via `Router`.
- `xampp/htdocs/parlink_backend/bootstrap.php` — Loads config + `config.local.php`, registers case-insensitive `Parlink\` PSR-4-like autoloader, applies CORS, initializes PDO `Database`, and wires all models, services, controllers, and middleware.
- `xampp/htdocs/parlink_backend/.htaccess` — Apache rewrite rules passing `Authorization` header and routing non-file requests to `index.php`.
- `xampp/htdocs/parlink_backend/.user.ini` — PHP upload/execution overrides (`upload_max_filesize = 80M`, `post_max_size = 85M`, `max_execution_time = 180`).
- `xampp/htdocs/parlink_backend/config/config.php` — Base configuration (DB, public mount path, JWT TTLs, CORS, OTP, Google OAuth client IDs, Majlis scraper params, AI provider, SMS, LiveKit).
- `xampp/htdocs/parlink_backend/config/config.local.php` — Local XAMPP overrides (excluded from production deployment by `tools/deploy_backend.py`).
- `xampp/htdocs/parlink_backend/config/config.local.php.example` — Template for local overrides.
- `xampp/htdocs/parlink_backend/config/config.production.example.php` — Template for production server `config.local.php`.
- `xampp/htdocs/parlink_backend/config/cors.php` — `applyCors()` helper handling CORS headers and `OPTIONS` preflight.
- `xampp/htdocs/parlink_backend/config/ai_prompts.php` — System prompts for AI features.
- `xampp/htdocs/parlink_backend/config/firebase-service-account.json` — Firebase Admin service account credentials for FCM v1 push notifications.
- `xampp/htdocs/parlink_backend/core/Database.php` — Singleton PDO MySQL connection (`utf8mb4_unicode_ci`, exceptions enabled, emulated prepares disabled).
- `xampp/htdocs/parlink_backend/core/Router.php` — Lightweight HTTP method + `{param}` path router.
- `xampp/htdocs/parlink_backend/core/Response.php` — Standard JSON response/error emitter.
- `xampp/htdocs/parlink_backend/middleware/AuthMiddleware.php` — Bearer JWT validation (`handle` and `optional`).
- `xampp/htdocs/parlink_backend/middleware/AdminMiddleware.php` — Enforces `role === 'admin'`, active account, and admin mutation rate limiting via `AdminAuditService`.
- `xampp/htdocs/parlink_backend/middleware/SharafAuthMiddleware.php` — Dual-token JWT middleware resolving either `sharaf_users.id` tokens or main-app `users.id` access tokens (`findByMainUserId`).

### 3.2. Shared Backend Utilities (`utils/`)
- `xampp/htdocs/parlink_backend/utils/BrowserFetcher.php` — Invokes `tools/majlis-browser/session.mjs` (Puppeteer) to fetch JS-protected `rc.majlis.ir` pages.
- `xampp/htdocs/parlink_backend/utils/Hash.php` — SHA-256 token/OTP hashing utilities.
- `xampp/htdocs/parlink_backend/utils/HttpFetcher.php` — cURL HTTP client for scrapers and external requests.
- `xampp/htdocs/parlink_backend/utils/Jalali.php` — Gregorian/Jalali date conversion and formatting helpers.
- `xampp/htdocs/parlink_backend/utils/Jwt.php` — HS256 JWT encode/decode implementation.
- `xampp/htdocs/parlink_backend/utils/Request.php` — Request parsing (`jsonBody`, `bearerToken`, `isMutation`, IP/UA helpers).
- `xampp/htdocs/parlink_backend/utils/Validator.php` — Input validation and username/phone normalization.

### 3.3. Backend Feature Modules (Controllers, Services, Models)

#### Authentication, Locations & Health
- `api/health/HealthController.php` — `GET /api/health` liveness endpoint.
- `api/auth/AuthController.php`, `services/AuthService.php`, `services/OtpService.php`, `services/SmsIrService.php`, `services/TokenService.php`, `services/GoogleIdTokenVerifier.php`, `services/ValidationException.php` — OTP (SMS.ir / mock), password login (admin & representative), Google OAuth, phone linking/changing, JWT issuance/refresh, and account deletion.
- `models/User.php`, `models/OtpVerification.php`, `models/RefreshToken.php`, `models/RegistrationSession.php` — User and auth token persistence.
- `api/cities/CitiesController.php`, `models/Province.php`, `models/City.php`, `models/Village.php`, `data/iran/{provinces,cities,villages}.json` — Iranian provinces, cities, villages, and electoral districts.

#### Home & User Profile
- `api/home/HomeController.php`, `services/HomeService.php`, `models/HomeBanner.php`, `models/HomeQuickAccess.php`, `models/CivicUpdate.php`, `models/UserFeedPreferences.php` — Home feed, banners, quick-access grid, civic updates, and interest preferences.
- `api/profile/ProfileController.php`, `services/ProfileService.php`, `services/ProfileCompletion.php` — Profile view/update, avatar upload, interests, and completion score.

#### Laws, Research Reports & AI Assistants
- `api/laws/LawsController.php`, `services/LawService.php`, `services/MajlisLawScraper.php`, `services/LawTextRewriter.php`, `models/Law.php`, `models/LawSyncRun.php` — Majlis laws catalog, sync/scraper from `rc.majlis.ir`, and AI plain-language rewriting.
- `api/laws/LawHistoryController.php`, `services/LawHistoryService.php`, `models/LawHistoryCache.php` — AI-generated legislative history ("سرگذشت قانون") with DB cache.
- `api/laws/LawChatController.php`, `services/LawChatService.php` — Public/citizen AI chatbot over the laws bank.
- `api/Reports/ReportsController.php`, `services/ResearchReportService.php`, `services/MajlisReportScraper.php`, `services/ReportTextRewriter.php`, `models/ResearchReport.php`, `models/ReportSyncRun.php` — Majlis Research Center reports scraper, filters, frequency analytics, and AI summary rewriter.
- `api/Ai/NvidiaAiController.php`, `services/GapGptClient.php` — Upstream OpenAI-compatible LLM client (Nvidia Nemotron via `nproxy.pxforge.workers.dev`) and `/ai` proxy endpoint.

#### Law Game (Gamified Civic Education)
- `api/lawgame/LawGameController.php`, `services/LawGameService.php`, `services/LawGameQuestionGrader.php`, `models/LawGame.php` — Categories, levels, server-side graded interactive question types, XP/streaks, and badges.
- `api/admin/lawgame/LawGameAdminController.php`, `services/LawGameAdminService.php` — Admin CRUD for Law Game tree, questions, reordering, and badges.

#### Representatives, Rep Space, Rep Gamification & Rep AI
- `api/representatives/RepresentativesController.php`, `services/RepresentativeService.php`, `services/MajlisRepresentativeScraper.php`, `models/Representative.php`, `models/RepresentativeSyncRun.php` — Majlis MP directory (Period 36 / 12th Parliament) and scraper.
- `api/representatives/RepGamificationController.php`, `services/RepGamificationService.php`, `models/RepGamification.php` — MP scoreboard, badges, and citizen feedback ratings.
- `api/representatives/AiAssistantController.php`, `services/AiPerformanceReportService.php`, `services/RepNewsMonitorService.php`, `models/AiPerformanceReport.php`, `models/RepNewsMonitor.php` — Representative periodic AI performance reports and specialized news monitoring/digests.
- `api/RepSpace/RepSpaceController.php`, `services/RepWorkspaceService.php`, `models/RepDomain.php`, `models/RepPost.php`, `models/RepHotTopic.php`, `models/FieldNews.php` — Representative public page, posts, live status, reminders, follow-up subscriptions, likes/saves/comments, colleagues feed, hot topics, and field domains.
- `api/RepVotes/RepVoteStanceController.php`, `services/RepVoteStanceService.php`, `models/RepVoteStance.php` — Representative votes & legislative stances.
- `api/RepPromises/RepPromiseController.php`, `services/RepPromiseService.php`, `models/RepPromise.php` — Representative campaign/term promises and progress tracking.
- `api/ExecutiveAgencies/ExecutiveAgencyController.php`, `services/ExecutiveAgencyService.php` — Executive agencies directory and MP messages to agencies.
- `api/ResearchFeedback/ResearchFeedbackController.php`, `services/ResearchCenterFeedbackService.php` — MP feedback/critiques to the Majlis Research Center.
- `api/OfficeTraining/OfficeTrainingController.php`, `services/OfficeTrainingService.php`, `models/OfficeTraining.php` — Training modules and progress for MP office chiefs/staff.

#### Citizen Suggestions, People Dialogue & Community Network
- `api/suggestions/SuggestionsController.php`, `services/SuggestionService.php`, `models/Suggestion.php`, `models/SuggestionSupport.php`, `models/SuggestionComment.php` — Popular/citizen suggestions, support/endorsements, saves, comments, and MP/admin review.
- `api/PeopleDialogue/PeopleDialogueController.php`, `services/PeopleDialogueService.php` — Card-based "People Dialogue" feed, topic following, replies, polls, reports/appeals, and conversion to formal suggestions.
- `api/network/NetworkController.php`, `services/NetworkService.php`, `models/NetworkRoom.php`, `models/NetworkMessage.php`, `models/NetworkPoll.php` — Citizen regional chat rooms and Representative network rooms (text, images, reactions, polls).

#### Contact Requests, Office Chat, Office Cases & Meetings
- `api/ContactRequests/ContactRequestController.php`, `services/ContactRequestService.php`, `models/ContactRequest.php` — Formal citizen contact requests to MP offices with attachments and review workflow.
- `api/OfficeChat/OfficeChatController.php`, `services/OfficeChatService.php`, `models/OfficeChatMessage.php` — Direct messaging between citizens and MP offices with read receipts.
- `api/OfficeCitizenCases/OfficeCitizenCaseController.php`, `services/OfficeCitizenCaseService.php`, `models/OfficeCitizenCase.php` — MP office case management (status, responses, internal notes, referrals).
- `api/Meetings/MeetingController.php`, `services/MeetingService.php`, `models/Meeting.php` — In-person, phone, and online citizen-MP meeting scheduling, offers, rescheduling, and confirmation.

#### Virtual Sessions (Live Broadcasts via LiveKit)
- `api/VirtualSessions/VirtualSessionController.php`, `services/VirtualSessionService.php`, `models/VirtualSession.php` — One-to-many virtual town halls: scheduling, LiveKit SFU JWT token generation, chat, Q&A upvoting/answering, reminders, and `/api/livekit/webhook` handler (`room_finished`).

#### City Council Module
- `api/CityCouncil/CityCouncilController.php`, `models/CityCouncil.php` — City councils (`councils`, `council_commissions`), council members (`council_members`, follow/unfollow), city resolutions (`city_resolutions`, timeline/reports), and citizen council suggestions.

#### Media & Media Interviews
- `api/media/MediaController.php`, `services/MediaService.php`, `models/MediaOrganization.php`, `models/MediaPost.php` — Media organization registration, verification, media posts, and likes.
- `api/MediaInterview/MediaInterviewController.php`, `services/MediaInterviewService.php`, `models/MediaInterviewRequest.php` — Media interview requests to MPs, review, and publication as media posts.

#### Support, Points, Rewards & Notifications
- `api/Support/SupportController.php`, `services/SupportService.php`, `models/SupportResource.php`, `models/SupportRequest.php`, `models/LoanProgram.php` — Housing/financial support resources, requests, loan eligibility check, and credit profiles.
- `api/points/PointsController.php`, `services/PointsService.php`, `models/UserPoints.php`, `models/RewardOffer.php` — Citizen civic points ledger, reward offers, and redemptions.
- `api/Notifications/NotificationController.php`, `services/NotificationService.php`, `services/PushNotificationService.php`, `models/UserNotification.php`, `models/UserDeviceToken.php`, `models/RepAppSettings.php` — In-app notifications, FCM device token registration, push dispatch, and notification/privacy settings.

#### Parlink Sharaf (Elite / Student / Researcher Civic Network)
- `api/sharaf/SharafAuthController.php`, `services/SharafOtpService.php`, `models/SharafUser.php`, `models/SharafRole.php` — Sharaf OTP auth, onboarding, role assignment.
- `api/sharaf/SharafHomeController.php`, `services/SharafHomeService.php` — Sharaf home overview and calendar events.
- `api/sharaf/SharafIssuesController.php`, `services/SharafIssueService.php`, `models/SharafIssue.php` — Strategic issues, workgroups, and issue applications/proposals.
- `api/sharaf/SharafInvitationsController.php`, `services/SharafInvitationService.php`, `models/SharafInvitation.php`, `models/SharafCollaboration.php` — Role-based collaboration calls and active collaborations.
- `api/sharaf/SharafRecordsController.php`, `services/SharafRecordService.php`, `models/SharafRecord.php` — Policy records, proposals, and version history.
- `api/sharaf/SharafReviewsController.php`, `services/SharafReviewService.php`, `models/SharafFeedback.php` — Coordinator review queue and feedback actions.
- `api/sharaf/SharafEducationController.php`, `services/SharafEducationService.php` — University student tasks and school student exploration missions.
- `api/sharaf/SharafCivicMediaController.php`, `services/SharafCivicMediaService.php` — Field board reports, press kits, PDF policy digests, and media inquiries.
- `api/sharaf/SharafProfileController.php`, `services/SharafProfileService.php`, `models/SharafPortfolioWork.php`, `models/SharafPost.php` — Multi-perspective Sharaf profile, portfolio works, posts, privacy, and role promotion.
- `api/sharaf/SharafGamificationController.php`, `services/SharafGamificationService.php` — Sharaf quests and badges.
- `api/sharaf/SharafAiController.php`, `services/SharafAiService.php` — AI policy structuring assistant and saved drafts.
- `api/sharaf/SharafParliamentController.php`, `services/SharafParliamentService.php`, `models/SharafParliamentPacket.php` — Parliament policy packet compilation, pipeline status, and MP inquiries.
- `api/sharaf/SharafWorkspaceController.php` — Workgroup issue overview and workspace chat messages.

#### Admin Backend Controllers & Services
- `api/admin/AdminDashboardController.php`, `services/AdminDashboardService.php` — Summary metrics and `/api/admin/me`.
- `api/admin/AdminCoreController.php`, `services/AdminCoreService.php` — Users, representative accounts, representatives, votes, suggestions, network moderation, support requests, rep posts, hot topics, home CMS, and civic topics.
- `api/admin/AdminContentController.php`, `services/AdminContentService.php` — Media orgs/posts, interviews, laws management/sync, and law game analytics.
- `api/admin/AdminOpsController.php`, `services/AdminAuditService.php` — Audit logs and security overview.
- `api/admin/AdminSharafController.php`, `services/AdminSharafService.php`, `services/AdminSharafContentService.php`, `services/AdminSharafIssuesService.php`, `services/AdminSharafMembersService.php`, `services/AdminSharafNetworkService.php`, `services/AdminSharafParliamentService.php`, `services/AdminSharafSchoolService.php` — Full admin management of Sharaf subsystem.

### 3.4. Database Schemas, Backend Tools & Tests
- `xampp/htdocs/parlink_backend/database/*.sql` — 34 SQL schema and migration files (base `schema.sql` plus module schemas for Sharaf, Law Game, City Council, Virtual Sessions, Rep Workspace, etc.) and 3 PHP migration runners (`run_sharaf_issues_migration.php`, `run_sharaf_migration.php`, `run_workspace_migration.php`).
- `xampp/htdocs/parlink_backend/tools/` — 70+ PHP/PowerShell CLI tools for schema migration (`migrate_*.php`, `ensure_schemas.php`), Majlis syncing (`sync_laws.php`, `sync_reports.php`, `sync_representatives.php`, `install_laws_cron.ps1`), seeding (`seed_*.php`), admin provisioning (`ensure_admin_user.php`, `ensure_admin_password.php`), DB resets (`wipe_mock_data.php`, `reset_db_keep_admin.php`), and smoke/integration checks (`test_*.php`, `smoke_admin_phase6.ps1`), plus `tools/majlis-browser/` (`package.json`, `session.mjs`).
- `xampp/htdocs/parlink_backend/tests/` — 20 PHP test scripts (`sharaf_api_production_test.php`, `test_admin_sharaf.php`, `test_sharaf_*.php`).

---

## 4. Admin Panel (`xampp/htdocs/admin/`)

- `xampp/htdocs/admin/index.html` — Single-file HTML/CSS shell (RTL, Vazirmatn font, login gate, sidebar, modal, toast).
- `xampp/htdocs/admin/preview.html` — Preview HTML page.
- `xampp/htdocs/admin/js/admin-api.js` — Fetch + XHR (upload progress) client targeting `/parlink_backend`, Bearer session in `localStorage`.
- `xampp/htdocs/admin/js/admin-ui.js` — Shared DOM helpers, tables, modals, chips, and toast notifications.
- `xampp/htdocs/admin/js/app.js` — Navigation tree (`NAV`), page routing (`PAGES`, `ON_SHOWN`), and admin auth initialization.
- `xampp/htdocs/admin/js/law-game-admin.js` — Law Game tree editor & analytics UI.
- `xampp/htdocs/admin/js/modules/`:
  - `dashboard.js`, `core.js`, `content.js`, `ops.js`, `settings.js` — Core moderation, users, suggestions, CMS, laws, media, audit.
  - `parliament.js`, `virtual-sessions.js`, `meetings.js`, `city-council.js`, `notifications.js`, `rewards.js` — Domain-specific operational panels.
  - `sharaf-student-tasks.js`, `sharaf-school-missions.js`, `sharaf-issues.js`, `sharaf-invitations.js`, `sharaf-submissions.js`, `sharaf-members.js`, `sharaf-parliament.js`, `sharaf-content.js` — Parlink Sharaf administration modules.

---

## 5. Flutter Mobile App (`parlink/`)

### 5.1. Core & Configuration (`parlink/lib/core/`)
- `parlink/pubspec.yaml` — Dependencies (`flutter_bloc`, `flutter_riverpod`, `easy_localization`, `livekit_client`, `firebase_core`, `firebase_messaging`, `google_sign_in`, `persian_datetime_picker`, `video_player`, `file_picker`, `parlink_representatives: path: ../representatives`).
- `parlink/android/app/build.gradle.kts` — Android `applicationId = "app.parlinkapp.ir"`, `minSdk >= 23`, Google Services plugin.
- `parlink/lib/main.dart` — App bootstrap, Firebase init, FCM background setup, `EasyLocalization` (`fa`), RTL wrapper, routes.
- `core/config/api_config.dart` — Backend URL resolution (defaults to `https://parlinkapp.ir/parlink_backend`, LAN/emulator fallback candidates).
- `core/network/` — `api_client.dart` (JWT + auto-refresh), `api_exception.dart`, `network_logger.dart`, `progress_multipart_request.dart`, `server_connectivity.dart`.
- `core/auth/` — `app_services.dart`, `auth_redirect.dart`.
- `core/router/` — `unified_home_gate.dart` (routes Representative session to `parlink_representatives` shell or Citizen/Sharaf to `AppShellPage`), `app_shell_page.dart`, `app_shell_nav.dart`, `app_mode_controller.dart`.
- `core/semantics/app_semantics.dart` — Centralized `SemanticsIds` (`screen.component.element`) per `.gemini/rules/accessibility.md`.
- `core/services/push_notification_service.dart` — FCM permission, token sync, foreground/tap handlers.
- `core/theme/` — `app_colors.dart`, `app_theme.dart`, `app_typography.dart`.
- `core/constants/` — `app_assets.dart`, `app_info.dart`, `iran_locations.dart`.
- `core/datetime/jalali_dates.dart`, `core/utils/app_initializer.dart`, `core/utils/persian_digits.dart`, `core/permissions/media_permissions.dart`.
- `core/widgets/` — `app_cached_image.dart`, `brand_logo.dart`, `feature_image.dart`, `glass_widgets.dart`, `parlink_app_bar.dart`, `parlink_icons.dart`, `surface_card.dart`, `verified_seal.dart`.

### 5.2. Feature Modules (`parlink/lib/features/`)
Each feature follows `data/` (repositories/stores), `domain/` (models), and `presentation/` (pages/widgets/bloc):
- `splash/` — `splash_cubit.dart`, `splash_state.dart`, `splash_page.dart`, widgets.
- `onboarding/` — `onboarding_repository.dart`, `onboarding_page_model.dart`, `onboarding_page.dart`, widgets.
- `auth/` — `auth_repository.dart`, `auth_session_storage.dart`, `auth_models.dart`, `login_page.dart`, `otp_page.dart`, `complete_profile_page.dart`, `google_complete_profile_page.dart`, `province_city_pickers.dart`.
- `home/` — `home_repository.dart`, `home_cache.dart`, `home_models.dart`, `home_page.dart`, `placeholder_tab_page.dart`, `home_icon_mapper.dart`, widgets (`feed_preferences_sheet.dart`, `home_interest_section.dart`, `home_profile_summary.dart`, `home_sections.dart`).
- `profile/` — `profile_repository.dart`, `user_profile.dart`, `profile_interests.dart`, `profile_page.dart`, `edit_profile_page.dart`, `interests_page.dart`, `link_phone_page.dart`, `link_phone_otp_page.dart`, `user_activities_page.dart`, `user_saved_items_page.dart`, `phone_required_banner.dart`.
- `representatives/` — `representatives_repository.dart`, `office_chat_repository.dart`, domain models (`representative.dart`, `rep_post.dart`, `rep_vote_stance.dart`, `office_chat_message.dart`, `rich_body.dart`, `district_match.dart`, `mock_district_representative.dart`), pages (`representatives_page.dart`, `my_representative_page.dart`, `representative_profile_page.dart`, `representative_activity_reports_page.dart`, `rep_activity_report_detail_page.dart`, `rep_post_detail_page.dart`, `rep_video_player_page.dart`, `representative_votes_stances_page.dart`, `representative_section_pages.dart`, `favorites_page.dart`, `representative_office_chat_page.dart`, `office_conversations_inbox_page.dart`, `office_attachment_preview_page.dart`, `review_request_draft_page.dart`), `rich_body_view.dart`.
- `city_council/` — `city_council_repository.dart`, `council_models.dart`, pages (`city_council_page.dart`, `city_resolutions_page.dart`, `city_resolution_detail_page.dart`, `council_members_page.dart`, `council_member_detail_page.dart`, `council_suggestions_page.dart`, `create_council_suggestion_page.dart`, `my_council_member_page.dart`).
- `parliament/` — `parliament_content.dart`, `parliament_page.dart`, widgets.
- `laws/` — `laws_repository.dart`, `law_chat_api.dart`, `law.dart`, `law_chat.dart`, `laws_page.dart`, `law_details_page.dart`, `law_ai_page.dart`.
- `law_game/` — `law_game_repository.dart`, domain models & local grader/shuffle (`answer_value.dart`, `interactive_question.dart`, `law_game_models.dart`, `law_game_shuffle.dart`, `local_question_grader.dart`, `question_type.dart`), `engine/` (`question_player.dart`, `question_renderer.dart`, `question_renderer_registry.dart`, `demo/`, `renderers/` for 12 question types, `widgets/option_card.dart`), `presentation/` (`pages/` hub/path/level, `shell/`, `theme/`, `widgets/`).
- `community/` — `community_repository.dart`, `community_store.dart`, `community_mock_data.dart`, `community_models.dart`, `community_suggestions_page.dart`, `community_suggestion_detail_page.dart`, `proposal_discussion_page.dart`, `community_widgets.dart`.
- `suggestions/` — `suggestions_repository.dart`, `suggestion_mock_data.dart`, `suggestion_models.dart`, `suggestion_priority.dart`, `create_suggestion_page.dart`, `complete_explanation_page.dart`, `suggestion_receipt_page.dart`, `my_suggestions_tracking_page.dart`, `suggestion_details_page.dart`, `suggestion_timeline_page.dart`, `persian_number.dart`, `people_network_suggestion_card.dart`.
- `people_network/` — `people_network_repository.dart`, `people_dialogue_repository.dart`, `network_models.dart`, `people_dialogue_models.dart`, pages (`people_network_page.dart`, `people_dialogue_page.dart`, `post_detail_page.dart`, `write_post_page.dart`, `post_review_page.dart`, `post_status_page.dart`, `attach_to_post_page.dart`, `conversation_to_suggestion_page.dart`, `my_activity_page.dart`), widgets.
- `contact_requests/` — `contact_request_repository.dart`, `contact_request_store.dart`, `contact_request.dart`, pages (`my_contact_requests_page.dart`, `request_contact_form_page.dart`, `contact_request_detail_page.dart`, `contact_request_result_page.dart`), `contact_chips.dart`.
- `meetings/` — `meetings_repository.dart`, `meeting_models.dart`, pages (`my_meetings_page.dart`, `request_meeting_wizard_page.dart`, `meeting_detail_page.dart`, `meeting_request_receipt_page.dart`, `office_proposal_page.dart`, `reschedule_meeting_page.dart`, `cancel_meeting_page.dart`).
- `virtual_session/` — `virtual_sessions_repository.dart`, `virtual_session_model.dart`, `virtual_session_interaction_models.dart`, `virtual_sessions_feed_page.dart`, `virtual_session_detail_page.dart`, `citizen_live_session_page.dart` (LiveKit viewer), `citizen_chat_sheet.dart`, `citizen_qa_sheet.dart`.
- `media/` — `media_repository.dart`, `media_store.dart`, `media_mock_data.dart`, `media_models.dart`, pages (`media_hub_page.dart`, `media_profile_page.dart`, `media_registration_page.dart`, `media_registration_status_page.dart`, `media_account_required_page.dart`, `media_compose_post_page.dart`, `media_interview_page.dart`), `media_widgets.dart`.
- `support/` — `support_repository.dart`, `support_store.dart`, `support_mock_data.dart`, `support_models.dart`, pages (`support_hub_page.dart`, `support_resources_page.dart`, `loan_check_page.dart`, `my_support_requests_page.dart`).
- `rewards/` — `points_repository.dart`, `points_store.dart`, `citizen_medal.dart`, `points_ledger_entry.dart`, `reward_models.dart`, `rewards_page.dart`, `my_path_and_badges_page.dart`, `my_badges_sheet.dart`.
- `notifications/` — `notifications_repository.dart`, `notifications_store.dart`, `app_notification_item.dart`, `notifications_page.dart`, `notification_settings_page.dart`.
- `tracking/` — `tracking_hub_page.dart` (centralized tracking hub for suggestions, contact requests, meetings, support).
- `sharaf/` — Complete clean-architecture sub-app (`sharaf_routes.dart`, `data/datasources/sharaf_api_client.dart`, `data/models/*`, `data/repositories/*`, `domain/entities/sharaf_role.dart`, `domain/repositories/*`, `presentation/bloc/` Cubits for auth/home/AI, `presentation/screens/` 17 screens including gate/onboarding/OTP/role picker/home/issues/workspace/collaborations/form/AI studio/parliament bridge/field board/presskit/school mission/student task/profile, and 29 reusable `presentation/widgets/`).

### 5.3. Flutter Tests & Build Tools (`parlink/test/`, `parlink/tool/`)
- `parlink/test/` — 25 unit & widget test files covering accessibility (`core/semantics_accessibility_test.dart`), auth, community, appointments, office chat, people network, representatives, profile, unified app integration, Law Game, and 11 Sharaf test suites.
- `parlink/tool/` — `generate_feature_icons.py`, `install_glassy_grid_icons.py`.

---

## 6. Representatives Mobile App / Embedded Package (`representatives/`)

- `representatives/pubspec.yaml` — Package `parlink_representatives`.
- `representatives/lib/main.dart`, `representatives/lib/presentation/app_shell.dart` — Standalone entry and 5-tab RTL shell (People, Activities, Home, Settings, Profile).
- `representatives/lib/core/api/` — 23 typed API clients (`api_config.dart`, `rep_auth_api.dart`, `ai_assistant_api.dart`, `executive_agencies_api.dart`, `law_chat_api.dart`, `locations_api.dart`, `media_interview_api.dart`, `meetings_api.dart`, `notifications_api.dart`, `office_cases_api.dart`, `office_citizen_api.dart`, `office_training_api.dart`, `popular_suggestions_api.dart`, `rep_field_api.dart`, `rep_network_api.dart`, `rep_posts_api.dart`, `rep_promises_api.dart`, `rep_scoreboard_api.dart`, `rep_space_api.dart`, `rep_votes_api.dart`, `research_feedback_api.dart`, `research_reports_api.dart`, `support_desk_api.dart`, `virtual_sessions_api.dart`).
- `representatives/lib/core/` — `constants/`, `prefs/app_prefs.dart`, `semantics/rep_semantics.dart`, `services/push_notification_service.dart`, `theme/`, `utils/`, `widgets/`.
- `representatives/lib/domain/` — `enums.dart`, `session_role.dart`, `suggestion_priority.dart`, `mock/`, `models/` (23 models), `store/mock_store.dart` (central state store syncing with backend APIs when `remoteEnabled = true`).
- `representatives/lib/presentation/` — Feature pages for `activities/`, `ai_assistant/`, `auth/`, `contact_requests/`, `executive_agencies/`, `experience_transfer/`, `home/`, `housing/`, `law_explorer/`, `media_requests/`, `meetings/`, `messages/`, `notifications/`, `office_training/`, `onboarding/`, `people/`, `profile/`, `promises/`, `public_page/`, `rep_field/`, `rep_network/`, `rep_space/`, `research_reports/`, `scoreboard/`, `splash/`, `suggestions/`, `support_desk/`, `virtual_sessions/` (including `rep_live_broadcast_page.dart`).
- `representatives/test/` — `feature_logic_test.dart`, `widget_test.dart`.

---

## 7. Web Clients (`parlink_web/` & `representatives_web/`)

- `parlink_web/lib/main.dart`, `parlink_web/lib/core/` (`api.dart`, `theme.dart`, `utils.dart`, `router/unified_home_gate.dart`), `parlink_web/lib/features/` — Responsive web implementation of Citizen modules (`auth`, `city_council`, `community`, `contact_requests`, `home`, `laws`, `law_game`, `media`, `meetings`, `notifications`, `parliament`, `people_network`, `profile`, `representatives`, `rewards`, `shell`, `suggestions`, `support`, `tracking`, `virtual_session`).
- `representatives_web/lib/` — Web mirror of `representatives/` (`parlink_representatives_web`) embedded by `parlink_web/pubspec.yaml` and routed via `UnifiedHomeGate`.

---

## 8. Deployment, Ops & AI Rewriter Tooling (`tools/`)

- `tools/deploy_backend.py` — Primary SSH/SFTP deployment script for `parlink_backend` and `admin` to `parlinkapp.ir`.
- `tools/_ssh_retry_deploy.py` — SSH retry deployment helper.
- `tools/configure_livekit_prod.py`, `tools/add_livekit_config_server.py`, `tools/inspect_livekit.py`, `tools/test_livekit_flow.py` — LiveKit SFU provisioning and diagnostics on production.
- `tools/check_council_prod.py`, `tools/check_tehran.py`, `tools/test_e2e_council.py`, `tools/verify_city_council_full.py`, `tools/verify_council_apis.py` — City Council verification and E2E test scripts.
- `tools/build_iran_locations.py`, `tools/restore_laws_from_prod.py`, `tools/run_db_snapshot.py`, `tools/patch_community_suggestions.py`, `tools/zero_state_step1_backup_census.py`, `tools/zero_state_step2_execute.py` — Data build, backup, snapshot, and state migration scripts.
- `tools/compress_designs.py`, `tools/generate_council_assets.py`, `tools/generate_design_assets.py`, `tools/knock_white_bg.py`, `tools/_m1_*`..`_m5_*`, `tools/inspect_m5.py` — UI image asset generation and cropping pipelines.
- `tools/tg_manager.py` — Telegram Telethon account/automation utility.
- `tools/parlink-laws-rewriter/` — Standalone Python Bynara LLM worker (`rewrite_laws_bynara.py`), systemd unit files (`parlink-laws-rewriter.service`, `parlink-laws-rewriter@.service`), `deploy_rewriter.py`, `deploy_workers.py`, `finish_deploy.py`, status scripts.
