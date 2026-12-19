# Phase P1.8.2 — Workgroup Controller Git Tracking & Deployment Integrity Report

**Date:** 2026-12-16  
**Local Commit:** `53fe88e` (`fix(sharaf): track workgroup controller for deployment`)  
**Status:** **VERIFIED** (Git tracking & Git archive deployment integrity resolved)

---

## 1. Original Tracking Problem

In P1.8.1, `git ls-files` revealed that `SharafWorkgroupsController.php` was completely untracked (`?? xampp/htdocs/parlink_backend/api/sharaf/SharafWorkgroupsController.php`) despite `index.php` and `bootstrap.php` routing all 28 `/api/sharaf/workgroups*` endpoints to it. Earlier `git add` attempts used uppercase `api/Sharaf/SharafWorkgroupsController.php`, which did not match the lowercase `api/sharaf/` directory tracked in Git's index.

---

## 2. Controller Path Investigation

- Recursive filesystem search (`Get-ChildItem -Recurse c:\Parlink -Filter "SharafWorkgroupsController.php"`) found **exactly one file**:
  `C:\Parlink\xampp\htdocs\parlink_backend\api\sharaf\SharafWorkgroupsController.php` (`16,340` bytes).
- Actual directory casing on disk (`(Get-Item ...).Name`): **`sharaf`** (lowercase).
- All 13 sibling Sharaf controllers in Git (`git ls-files xampp/htdocs/parlink_backend/api/sharaf/`) use lowercase `xampp/htdocs/parlink_backend/api/sharaf/Sharaf*.php`.
- `bootstrap.php` (lines 47–65) implements case-insensitive directory segment resolution on Linux, and instantiates `\Parlink\Api\Sharaf\SharafWorkgroupsController` at line 926.

---

## 3. Canonical Path Decision (**VERIFIED**)

- **Canonical Path:** `xampp/htdocs/parlink_backend/api/sharaf/SharafWorkgroupsController.php`
- Matches all sibling Sharaf controllers (`SharafAuthController.php`, `SharafIssuesController.php`, etc.), matches the actual directory casing on disk, and resolves cleanly via `bootstrap.php` on Linux case-sensitive filesystems.

---

## 4. Duplicate-File Comparison (**NOT APPLICABLE**)

Zero duplicate or stale copies of `SharafWorkgroupsController.php` exist anywhere in `c:\Parlink`. The single file contains all 28 public controller actions (`list`, `apply`, `myApplications`, `listApplications`, `applicationDetail`, `cancel`, `approve`, `reject`, `createInvitation`, `listWorkgroupInvitations`, `myWorkgroupInvitations`, `workgroupInvitationDetail`, `acceptWorkgroupInvitation`, `declineWorkgroupInvitation`, `revokeWorkgroupInvitation`, `detail`, `update`, `archive`, `reactivate`, `listMembers`, `memberDetail`, `changeMemberRole`, `suspendMember`, `restoreMember`, `removeMember`, `leave`, `transferLeadership`, `listActivity`).

---

## 5. Git Changes and Commit Hash (**VERIFIED**)

- Staged only `xampp/htdocs/parlink_backend/api/sharaf/SharafWorkgroupsController.php`.
- Local commit on `master`: **`53fe88e`** (`fix(sharaf): track workgroup controller for deployment`).
- `1 file changed, 398 insertions(+)` — no unrelated files included, no `git push`, no history rewrite.

---

## 6. Staged-File Verification (**VERIFIED**)

`git diff --cached --stat` before commit confirmed only `xampp/htdocs/parlink_backend/api/sharaf/SharafWorkgroupsController.php` was staged.

---

## 7. Git Archive Verification (**VERIFIED**)

Created temporary archive via `git archive --format=tar -o $env:TEMP\parlink_p1_8_2_verify.tar HEAD xampp/htdocs/parlink_backend` and verified contents via `tar -tf` (then deleted the temporary archive):
- `xampp/htdocs/parlink_backend/api/sharaf/SharafWorkgroupsController.php` (**present**, exact lowercase `api/sharaf/` casing, no duplicate `api/Sharaf/` copy)
- `xampp/htdocs/parlink_backend/bootstrap.php` & `index.php` (**present**)
- `xampp/htdocs/parlink_backend/middleware/SharafAuthMiddleware.php` (**present**)
- `xampp/htdocs/parlink_backend/services/SharafWorkgroupApplicationService.php`, `SharafWorkgroupInvitationService.php`, `SharafWorkgroupManagementService.php` (**present**)
- `xampp/htdocs/parlink_backend/database/run_sharaf_p1_1_migration.php` through `run_sharaf_p1_4_migration.php` (**present**)

---

## 8. Regression Test Results (**VERIFIED**)

- `php -l xampp/htdocs/parlink_backend/api/sharaf/SharafWorkgroupsController.php`: exit `0` (0 syntax errors).
- `SharafP11FoundationTest.php`: **11/11 passed** (exit `0`).
- `SharafP12ApplicationTest.php`: **9/9 passed** (exit `0`).
- `SharafP13InvitationTest.php`: **6/6 passed** (exit `0`).
- `SharafP14ManagementTest.php`: **6/6 passed** (exit `0`).
- `SharafP17IntegrationTest.php`: **22/22 passed** (exit `0`).
- `node --test xampp/htdocs/admin/tests/sharaf_workgroups.test.mjs`: **8/8 passed** (exit `0`).
- Local read-only HTTP smoke tests (`http://127.0.0.1/parlink_backend`):
  - `GET /api/sharaf/workgroups` -> **200**
  - `GET /api/sharaf/workgroups/999999999` -> **404**
  - `GET /api/sharaf/workgroups/1/members` (unauthenticated) -> **401**
  - `GET /api/sharaf/workgroups/1/activity` (unauthenticated) -> **401**

---

## 9. Remaining Risks

- Git tracking and Linux packaging integrity for `SharafWorkgroupsController.php` are now **VERIFIED**.
- Remaining pre-deployment operator conditions from P1.8.1 are unchanged: verify production DB version (`MariaDB >= 10.2` / `MySQL >= 5.7`), execute pre-migration `mysqldump` + data pre-checks, and verify production `config.local.php`.

---

## 10. Final Deployment Recommendation

The Git tracking blocker is **RESOLVED** (`53fe88e`). Proceed to the P1.8.1 operator pre-deployment checklist on the target production server when authorized to deploy.
