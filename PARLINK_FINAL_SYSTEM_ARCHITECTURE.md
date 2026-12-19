# Parlink — Final System Architecture

**Release:** `1.0.1+2` — branch `worca-cc/worca-final-project-closure-handover-retirement-45f06a34`
**Date:** 2026-12-19
**Secrets:** none in this document.

---

## 1. Text component diagram

```
+---------------------------------------------------------------------+
| CLIENTS (HTTPS JSON, Bearer JWT / OTP sessions, RTL Persian UI)    |
|                                                                     |
|  [ Flutter Mobile: parlink/  ]  [ Flutter Web: parlink_web/ ]      |
|         ^                ^                    ^                    |
|         |      Dart 3.14 / Flutter 3.50.2    |                    |
|         |   flutter_bloc, flutter_riverpod, http, livekit_client   |
|         |         shared_preferences, easy_localization            |
|         v                v                    v                    |
|  [AppShell / UnifiedHomeGate] [AuthGate / UnifiedHomeGate]         |
|         | (4 tabs; SharafHome if isSharafUser) (rep workspace)     |
|  [SharafWorkgroupCubit ← SharafRepository ← SharafApiClient]       |
+---------------------------------------------------------------------+
        │  Authorization: Bearer <access token>  (401 → single-flight
        │  _tryRefresh() → POST /api/auth/refresh, rotating refresh)  │
        ▼                                                             │
+---------------------------------------------------------------------+│
|  NGINX → PHP front controller: xampp/htdocs/parlink_backend/        ││
|  index.php strips /parlink_backend, Core\Router dispatches          ││
|  bootstrap.php DI: PDO db + models + services + controllers         ││
|  Controller → Service → Model (prepared PDO, utf8mb4_unicode_ci)   ││
+---------------------------------------------------------------------+│
        │                                                             │
   +----+----+                                                    +----+----+
   | MySQL/MariaDB, 138 tables (127.0.0.1:3306)                      | | Admin SPA |
   |   database/*.sql + sharaf_schema.sql (26 Sharaf tables)         | | (HTML/JS) |
   +----+----+                                                    +----+----+
        │                                                            ▲
   +----+----+                                                       │
   | Backend services call external systems                          │
   |  • LiveKit SFU wss://parlinkapp.ir:7880 (room tokens, webhooks) │
   |  • Firebase FCM v1 push                                         │
   |  • SMS.ir OTP template 752381 (mock switchable)                 │
   |  • Google ID token verification                                 │
   |  • AI upstream: GapGpt → nproxy…/v1 (nemotron-3.5-lightning)   │
   |  • Bynara daemon router.bynara.id (agnes-3-flash)               │
   |  • rc.majlis.ir scrapers (laws, reports, MPs, Puppeteer)        │
   +---------------------------------------------------------------------+
```

## 2. Per-layer responsibilities

| Layer | Responsibility | Key files/packages |
|---|---|---|
| Client shell (Flutter) | UI, navigation, state (`flutter_bloc` cubits, `flutter_riverpod` stores), local auth token cache (`shared_preferences`) | `parlink/lib/`, `parlink_representatives/`, `parlink_web/` |
| `SharafWorkgroupCubit` | Workgroup detail/mutations; loads detail + members + applications + invitations + activity; concurrency guard `isMutating`; error fields `errorMessage`/`detailError`/`actionMessage` | `parlink/lib/features/sharaf/presentation/bloc/sharaf_workgroup_cubit.dart` |
| `SharafRepositoryImpl` | Repository interface implementation delegating to `SharafApiClient` | `.../data/repositories/sharaf_repository_impl.dart` |
| `SharafApiClient` | HTTP layer; base `https://parlinkapp.ir/parlink_backend`; throws `SharafApiException` on ≥400 or `success:false` | `.../datasources/sharaf_api_client.dart` |
| API front controller (`index.php` + `Core\Router`) | Route stripping of `/parlink_backend`, dispatch to `api/*Controller.php` | `xampp/htdocs/parlink_backend/` |
| Controllers | Parse body/query/multipart, call services, `Response::success()/json()/error()` | `parlink_backend/api/*Controller.php` |
| Services | Business rules, validation, external calls (LiveKit, FCM, SMS.ir, AI, Majlis) | `parlink_backend/services/*Service.php` |
| Models | Prepared-statement PDO queries | `parlink_backend/models/*.php` |
| Admin SPA | Static HTML/CSS/ES6; `AdminApi` (`js/admin-api.js`); dynamic API base from `window.location` | `xampp/htdocs/admin/` |
| Database | MySQL/MariaDB InnoDB, 138 tables; migrations via `tools/migrate_*.php` / `ensure_schemas.php`; bootstrap audit table ensure | `database/*.sql` |

## 3. Database schema overview

- Core & auth (`schema.sql`): `users` (role ENUM: `citizen`, `office_chief`, `admin`, `representative`), `otp_verifications`, `refresh_tokens`, `registration_sessions`, `user_device_tokens`, `provinces`/`cities`, profiles.
- Laws/reports/Law Game: `laws`, `research_reports`, `user_game_stats`, `law_game_*`, etc.
- Representatives/workspace: `representatives`, `rep_posts`, `rep_votes_stances`, `office_chat_messages`, `virtual_sessions`, `meetings`, `contact_requests`, `rep_ai_performance_reports`, ...
- Civic/dialogue/network: `suggestions`, `network_rooms`, `people_posts`, `councils`, `city_resolutions`, `media_*`, `support_*`, `loan_programs`, `user_points`/rewards.
- Parlink Sharaf (`database/sharaf_schema.sql`, 26 tables): `sharaf_roles`, `sharaf_users`, `sharaf_issues`, `sharaf_workgroups`, `sharaf_invitations`, `sharaf_collaborations`, `sharaf_records`, `sharaf_record_versions`, `sharaf_feedbacks`, `sharaf_badges`, `sharaf_user_badges`, `sharaf_parliament_packets`, `sharaf_portfolio_works`, `sharaf_posts`, `sharaf_ai_drafts`, `sharaf_student_tasks`, `sharaf_student_task_claims`, `sharaf_school_observations`, `sharaf_workspace_messages`, `sharaf_presskit_briefs`, `sharaf_events`, plus auxiliary join/lookup tables.
- Admin audit: `admin_audit_logs`.

## 4. Integration points

| Integration | Direction | Purpose | Config location |
|---|---|---|---|
| LiveKit SFU (`wss://parlinkapp.ir:7880`) | both | virtual session media, room access tokens, `room_finished` webhook (`/api/livekit/webhook`, `webhook_secret`) | `config/local.php` `livekit.*` |
| Firebase FCM v1 | backend → devices | push notifications | `config/firebase-service-account.json` (gitignored) |
| SMS.ir | backend → phones | 5-digit OTP, template `752381`; provider `smsir` or `mock` | `config/local.php` `sms.provider` |
| Google OAuth | client → backend | ID-token verification (`GoogleIdTokenVerifier`), configured client IDs | `config/local.php` `google.client_ids` |
| AI upstream (GapGpt) | backend → `https://nproxy.pxforge.workers.dev/v1` | chat completions, model `nvidia/nemotron-3.5-lightning-30b-a3b`; `reasoning_effort: none` | `ai.api_key` / `AI_UPSTREAM_KEY` |
| Bynara daemon | backend → `https://router.bynara.id/v1` | `agnes-3-flash` completions (standalone laws rewriter) | keys in config/env (not tracked) |
| Majlis Research Center (`rc.majlis.ir`) | backend → web | laws, research reports, Period 36 MPs; `HttpFetcher` / Puppeteer `BrowserFetcher` (`tools/majlis-browser/`) | none (public site) |

## 5. Authentication flows

1. **Citizen OTP:** `POST /api/auth/otp/send` → `POST /api/auth/otp/verify` → JWTs directly if `profile_completed`, else `needsRegistration: true` + registration token for `/api/auth/register/complete`.
2. **Citizen Google:** `POST /api/auth/google` (ID token verify) → new users complete via `/api/auth/google/complete`.
3. **Representative / office chief (2FA):** `POST /api/auth/password/login` (username + `password_hash`) blocks standard OTP login, sends OTP to registered phone, then `POST /api/auth/password/verify-otp` issues tokens.
4. **Admin:** `POST /api/auth/admin/login` validates username, `password_hash`, `is_active`, `role === 'admin'` → JWT directly; `AdminMiddleware` enforces, mutations rate-limited, `admin_audit_logs` audited.
5. **Sharaf dual-token:** Sharaf OTP (`/api/sharaf/auth/send-otp`, `/verify-otp`, `/onboard`) → JWTs with `sub = sharaf_users.id`. `SharafAuthMiddleware::resolveSharafUser()` additionally accepts main-app access tokens (`sub = users.id`) resolved through `SharafUser::findByMainUserId()`, so main-app users can enter Sharaf without a separate login.

## 6. Release note on this architecture snapshot

No schema, migration, or wire-frame changes are part of this release. The only code change is in `SharafWorkgroupCubit.loadWorkgroupDetail` (error-field clearing at reload start and final success emit) plus regression tests. All diagrams above describe the shipped state at git HEAD `197b5c1` plus the release fix.
