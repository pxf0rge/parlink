# Parlink Sharaf — API & Client Integration Map

**Audit Date:** 2026-12-13  
**Backend Base:** `c:\Parlink\xampp\htdocs\parlink_backend\index.php`  
**Flutter Client:** `c:\Parlink\parlink\lib\features\sharaf\data\datasources\sharaf_api_client.dart`  
**Admin Client:** `c:\Parlink\xampp\htdocs\admin\js\modules\sharaf-*.js`

---

## 1. User & Coordinator Endpoints (`/api/sharaf/*`)

| Method & Endpoint | Backend Handler & Auth | Flutter Caller (`SharafApiClient` / Screen) | Status |
|---|---|---|---|
| `POST /api/sharaf/auth/send-otp` | `SharafAuthController::sendOtp` (Public) | `sendOtp` → `SharafOtpScreen` | Wired (SMS defaults to `'mock'` if unconfigured) |
| `POST /api/sharaf/auth/verify-otp` | `SharafAuthController::verifyOtp` (Public) | `verifyOtp` → `SharafOtpScreen` | Wired |
| `POST /api/sharaf/auth/onboard` | `SharafAuthController::onboard` (`SharafAuth`) | `onboard` → `SharafOnboardingScreen` | Wired |
| `GET /api/sharaf/auth/me` | `SharafAuthController::me` (`SharafAuth`) | `getMe` → `SharafAuthCubit` | Wired |
| `GET /api/sharaf/issues` | `SharafIssuesController::list` (Optional) | `getIssues` → `SharafIssuesScreen`, `SharafHomeCubit` | Wired |
| `GET /api/sharaf/issues/proposals/my` | `SharafIssuesController::myProposals` (`SharafAuth`) | `getMyIssueProposals` → `SharafIssuesScreen` | Wired |
| `GET /api/sharaf/issues/{id}` | `SharafIssuesController::detail` (Optional) | `getIssueDetail` → `SharafIssueDetailScreen` | Wired |
| `POST /api/sharaf/issues/{id}/apply` | `SharafIssuesController::apply` (`SharafAuth`) | `applyToIssue` → `SharafIssueDetailScreen` | Wired |
| `GET /api/sharaf/invitations/my` | `SharafInvitationsController::myInvitations` (`SharafAuth`) | `getMyInvitations` → `SharafCollaborationsScreen`, `getNotices` | Wired |
| `POST /api/sharaf/invitations/{id}/respond` | `SharafInvitationsController::respond` (`SharafAuth`) | `respondInvitation` → `SharafCollaborationsScreen` | Wired |
| `GET /api/sharaf/collaborations/my` | `SharafInvitationsController::myCollaborations` (`SharafAuth`) | `getMyCollaborations` → `SharafCollaborationsScreen` | Wired |
| `POST /api/sharaf/records` | `SharafRecordsController::create` (`SharafAuth`) | `createRecord` → `SharafFormScreen` | Wired |
| `PUT /api/sharaf/records/{id}` | `SharafRecordsController::update` (`SharafAuth`) | `updateRecord` → `SharafFormScreen` | Wired |
| `GET /api/sharaf/records/my` | `SharafRecordsController::myRecords` (`SharafAuth`) | `getMyRecords` → `SharafCollaborationsScreen`, `SharafHomeCubit` | Wired |
| `GET /api/sharaf/records/by-issue/{issue_id}` | `SharafRecordsController::byIssue` (`SharafAuth`) | **No Flutter caller** | Backend-only |
| `GET /api/sharaf/records/{id}` | `SharafRecordsController::detail` (`SharafAuth`) | `getRecordDetail` → `SharafCollaborationsScreen` | Wired |
| `GET /api/sharaf/workspace/{issue_id}/overview` | `SharafWorkspaceController::overview` (Optional) | `getWorkspaceOverview` → `SharafWorkspaceScreen` | Wired (Optional auth exposes member list) |
| `GET /api/sharaf/workspace/{issue_id}/messages` | `SharafWorkspaceController::getMessages` (**Public**) | `getWorkspaceMessages` (`requiresAuth: false`) → `SharafWorkspaceScreen` | **Security gap:** unauthenticated |
| `POST /api/sharaf/workspace/{issue_id}/messages` | `SharafWorkspaceController::postMessage` (`SharafAuth`) | `sendWorkspaceMessage` → `SharafWorkspaceScreen` | **Bug:** 500 FK error on invalid `issue_id` |
| `GET /api/sharaf/reviews/queue` | `SharafReviewsController::queue` (`SharafAuth` + Lead/Coord) | **No Flutter caller** | **Missing UI** |
| `POST /api/sharaf/reviews/{record_id}/action` | `SharafReviewsController::action` (`SharafAuth` + Lead/Coord) | **No Flutter caller** | **Missing UI** |
| `GET /api/sharaf/education/tasks` | `SharafEducationController::studentTasks` (`SharafAuth`) | `getStudentTasks` → `SharafStudentTaskScreen` | Wired (no `role_id` guard) |
| `POST /api/sharaf/education/tasks/claim` | `SharafEducationController::claimTask` (`SharafAuth`) | `claimStudentTask` → `SharafStudentTaskScreen` | Wired (no `role_id` guard) |
| `GET /api/sharaf/education/missions/current` | `SharafEducationController::currentMission` (`SharafAuth`) | `getCurrentMission` → `SharafSchoolMissionScreen` | **Orphaned screen** (unreachable) |
| `POST /api/sharaf/education/missions/progress` | `SharafEducationController::progressMission` (`SharafAuth`) | `progressMission` → `SharafSchoolMissionScreen` | **Orphaned screen** (unreachable) |
| `GET /api/sharaf/civic/field-board` | `SharafCivicMediaController::fieldBoard` (`SharafAuth`) | `getFieldBoard` → `SharafFieldBoardScreen` | Wired |
| `POST /api/sharaf/civic/field-report` | `SharafCivicMediaController::submitFieldReport` (`SharafAuth`) | `submitFieldReport` (**Unused in UI**) | **Disconnected:** `SharafFieldBoardScreen` uses `SharafFormScreen` |
| `GET /api/sharaf/media/presskit/{issue_id}` | `SharafCivicMediaController::presskit` (Public) | `getPresskit` → `SharafPresskitScreen` | Wired |
| `GET /api/sharaf/media/digest/{issue_id}.pdf` | `SharafCivicMediaController::downloadDigestPdf` (Public) | Used by digest URL | Fallback ASCII PDF if no TCPDF |
| `POST /api/sharaf/media/inquiry` | `SharafCivicMediaController::inquiry` (`SharafAuth`) | `submitMediaInquiry` → `SharafPresskitScreen` | **One-way:** no response/list UI |
| `POST /api/sharaf/upload` | `SharafCivicMediaController::upload` (`SharafAuth`) | `uploadFile` → `SharafFormScreen` | Wired |
| `GET /api/sharaf/profile/{id}` | `SharafProfileController::show` (Optional) | `getProfile` → `SharafProfileScreen`, `ProfilePage` | Wired |
| `PUT /api/sharaf/profile/privacy` | `SharafProfileController::updatePrivacy` (`SharafAuth`) | `updatePrivacy` → `SharafProfileSections` | Wired |
| `POST /api/sharaf/profile/works` | `SharafProfileController::createWork` (`SharafAuth`) | `addPortfolioWork` → `SharafAddWorkDialog` | Wired |
| `POST /api/sharaf/profile/posts` | `SharafProfileController::createPost` (`SharafAuth`) | `addPost` → `SharafAddPostDialog` | Wired |
| `GET /api/sharaf/admin/users` | `SharafProfileController::listUsers` (`SharafAuth` + Lead/Coord) | `searchUsers` → `SharafMemberManagementDialog` | **Unreachable dialog** |
| `POST /api/sharaf/admin/users/role` | `SharafProfileController::promoteRole` (`SharafAuth` + Lead/Coord) | `promoteUserRole` → `SharafMemberManagementDialog` | **Unreachable dialog** |
| `GET /api/sharaf/gamification/status` | `SharafGamificationController::status` (`SharafAuth`) | `getGamificationStatus` → `SharafQuestsDialog`, `SharafHomeCubit` | Wired |
| `POST /api/sharaf/gamification/claim-quest` | `SharafGamificationController::claimQuest` (`SharafAuth`) | `claimQuest` → `SharafQuestsDialog` | **Critical bug:** repeatable farming |
| `GET /api/sharaf/home/overview` | `SharafHomeController::overview` (`SharafAuth`) | `getHomeOverview` → `SharafHomeCubit` | Wired |
| `GET /api/sharaf/events` | `SharafHomeController::events` (Public) | `getEvents` → `SharafHomeCubit` | Wired |
| `POST /api/sharaf/ai/generate` | `SharafAiController::generate` (`SharafAuth`) | `generateAiPolicyDraft` → `SharafAiStudioScreen` | Wired |
| `GET /api/sharaf/ai/saved-drafts` | `SharafAiController::savedDrafts` (`SharafAuth`) | `getSavedAiDrafts` → `SharafAiStudioScreen` | Wired |
| `DELETE /api/sharaf/ai/saved-drafts/{id}` | `SharafAiController::deleteDraft` (`SharafAuth`) | `deleteSavedAiDraft` → `SharafAiStudioScreen` | Wired |
| `GET /api/sharaf/parliament/pipeline/{issue_id}` | `SharafParliamentController::pipeline` (Public) | `getParliamentPipeline` → `SharafParliamentBridgeScreen` | Single-packet only (`LIMIT 1`) |
| `GET /api/sharaf/parliament/digest/{issue_id}.pdf` | `SharafCivicMediaController::downloadDigestPdf` (Public) | `getDigestPdfUrl` → `SharafParliamentBridgeScreen` | Wired |
| `POST /api/sharaf/parliament/packet/compile` | `SharafParliamentController::compilePacket` (`SharafAuth` + Lead) | **No Flutter caller** (Admin uses `/api/admin/sharaf/parliament/packets/compile`) | Backend-only for Sharaf JWT |
| `POST /api/sharaf/parliament/packet/{id}/mp-inquiry` | `SharafParliamentController::mpInquiry` (`SharafAuth` + MP/Lead) | `submitMpInquiry` → `SharafParliamentBridgeScreen` | No `rowCount()` check; unused by `representatives` app |

### Unused External Client Method
- `SharafApiClient::askAi` posts directly to `https://parlinkapp.ir/ai/` with a hardcoded `aiAccessToken` and has **zero callers** in `parlink`.

---

## 2. Admin Panel Endpoints (`/api/admin/sharaf/*`)

All routes use `$adminMiddleware->handle(...)` and `AdminSharafController`:
- **Student Tasks & Submissions (`sharaf-student-tasks.js`):** CRUD + toggle + review + delete on `/api/admin/sharaf/student-tasks*` and `/api/admin/sharaf/student-submissions*`.
- **School Observations & Missions (`sharaf-school-missions.js`):** CRUD + toggle + review + delete on `/api/admin/sharaf/school-observations*` and `/api/admin/sharaf/school-missions*`.
- **Issues, Workgroups, Collaborations & Proposals (`sharaf-issues.js`):** CRUD + toggle + workgroup create/delete + `collaborations/{id}/decide` + `issue-proposals/{id}/review`.
- **Invitations & Submissions (`sharaf-invitations.js`, `sharaf-submissions.js`):** CRUD + toggle on invitations; list/inspect/review/delete on `submissions` (`sharaf_records`).
- **Members, Badges & Points (`sharaf-members.js`):** List/edit/toggle members, award/revoke badges, adjust impact points.
- **Parliament Packets (`sharaf-parliament.js`):** List/candidates/compile/edit/feedback/delete on `/api/admin/sharaf/parliament/packets*`.
- **Events, Presskits & Workspace (`sharaf-content.js`):** CRUD/toggle events, view/edit/delete presskits, list/post/delete workspace messages.

---

## 3. Representatives App (`c:\Parlink\representatives\`) Gap

- **Verified:** `0` references to `sharaf` across `c:\Parlink\representatives\`.
- **Missing Integration:** No endpoints exist under `/api/representatives/*` for `sharaf_parliament_packets`, and no UI exists in `representatives` for an MP to receive, review, inquire about, or attach commission feedback to Sharaf policy packets.
