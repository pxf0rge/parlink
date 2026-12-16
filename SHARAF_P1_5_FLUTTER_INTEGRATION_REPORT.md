# SHARAF P1.5 — Flutter Workgroup Management Integration Report

**Date:** 2026-12-16  
**Scope:** Flutter (`parlink`) integration of P1.1–P1.4 Workgroup Management backend APIs  
**Backend / DB / Admin Changes:** None (strictly Flutter-only)

---

## 1. Initial Repository & Architecture Audit (`VERIFIED`)
- **State Management:** `flutter_bloc` (`Cubit`) + `SharafRepository` / `SharafRepositoryImpl` + `SharafApiClient`.
- **Localization:** `parlink` Sharaf module uses direct Persian RTL strings (no `.arb` / `AppLocalizations` files exist in `lib/l10n`).
- **Route Discrepancy Found & Followed:**
  - The task prompt referenced `POST .../members/leave`; the actual backend route in `parlink_backend/index.php:1408` is `POST /api/sharaf/workgroups/{workgroup_id}/leave`. `SharafApiClient::leaveWorkgroup()` uses the actual backend route.
  - No read endpoint exists in `parlink_backend` for `sharaf_workgroup_activity_log`; per instructions, no fake endpoint was invented and this limitation is surfaced in the UI.

## 2. Features Integrated (`COMPLETED`)
1. **Workgroup Discovery & Details:** `GET /api/sharaf/workgroups`, `GET /api/sharaf/workgroups/{workgroup_id}` (`SharafWorkgroupsScreen`, `SharafWorkgroupDetailScreen`).
2. **Membership Applications:** `POST .../apply`, `GET .../applications/my`, `GET .../applications`, `GET .../applications/{id}`, `POST .../applications/{id}/cancel`, `POST .../applications/{id}/approve`, `POST .../applications/{id}/reject`.
3. **Targeted Invitations:** `POST .../invitations`, `GET .../invitations`, `GET .../invitations/my`, `GET .../invitations/{id}`, `POST .../invitations/{id}/accept`, `POST .../invitations/{id}/decline`, `POST .../invitations/{id}/revoke`.
4. **Member & Leadership Management:** `GET .../members`, `GET .../members/{user_id}`, `PUT .../members/{user_id}/role` (restricted to `reviewer`/`member`/`observer`, never `lead`), `POST .../suspend`, `POST .../restore`, `POST .../remove`, `POST .../leave`, `POST .../transfer-leadership`.
5. **Workgroup Lifecycle:** `PUT /api/sharaf/workgroups/{workgroup_id}`, `POST .../archive`, `POST .../reactivate`.
6. **Activity History:** `NOT IMPLEMENTED` in UI because no backend read endpoint exists for `sharaf_workgroup_activity_log`.

## 3. New & Modified Files
- `parlink/lib/features/sharaf/data/models/sharaf_workgroup_model.dart` (updated, backward-compatible)
- `parlink/lib/features/sharaf/data/models/sharaf_workgroup_management_models.dart` (new)
- `parlink/lib/features/sharaf/data/datasources/sharaf_api_client.dart` (updated)
- `parlink/lib/features/sharaf/domain/repositories/sharaf_repository.dart` (updated)
- `parlink/lib/features/sharaf/data/repositories/sharaf_repository_impl.dart` (updated)
- `parlink/lib/features/sharaf/presentation/bloc/sharaf_workgroup_cubit.dart` (new)
- `parlink/lib/features/sharaf/presentation/screens/sharaf_workgroups_screen.dart` (new)
- `parlink/lib/features/sharaf/presentation/screens/sharaf_workgroup_detail_screen.dart` (new)
- `parlink/lib/features/sharaf/presentation/screens/sharaf_collaborations_screen.dart` (navigation entry added)
- `parlink/lib/features/sharaf/sharaf_routes.dart` (`SharafRoutes.workgroups` registered)
- `parlink/test/sharaf_workgroup_management_test.dart` (new)
- `SHARAF_P1_5_FLUTTER_INTEGRATION_REPORT.md` (new)

## 4. Tests, Static Analysis & Formatting
- **`flutter test --no-pub test/sharaf_workgroup_management_test.dart`:** **`5 passed, 0 failed`** (models, `SharafApiClient` HTTP methods/paths/403, `SharafWorkgroupCubit` duplicate-mutation guard, `SharafWorkgroupsScreen` error/retry/apply, `SharafWorkgroupDetailScreen` leader controls & member menu).
- **`dart format`:** Formatted all new/modified Dart files cleanly.
- **`flutter analyze`:** `0` errors after removing duplicate import in `sharaf_repository_impl.dart`.

## 5. Manual Testing Instructions
1. Launch `parlink` with backend running and authenticated as a Sharaf user.
2. Open Collaborations -> tap **"مدیریت کارگروه‌های تخصصی و دعوت‌نامه‌ها"**.
3. Verify applying to a workgroup, cancelling from "درخواست‌ها", accepting/declining targeted invitations from "دعوت‌نامه‌ها", and (as `lead_user_id`) approving/rejecting, inviting, changing roles, suspending/restoring, transferring leadership, and archiving/reactivating.
