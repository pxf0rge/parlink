# Parlink Sharaf — Database & Schema Audit

**Audit Date:** 2026-12-13  
**Sources Inspected:**
- `c:\Parlink\xampp\htdocs\parlink_backend\database\sharaf_schema.sql`
- `c:\Parlink\xampp\htdocs\parlink_backend\database\run_sharaf_migration.php`
- `c:\Parlink\xampp\htdocs\parlink_backend\database\run_sharaf_issues_migration.php`
- `c:\Parlink\xampp\htdocs\parlink_backend\database\run_workspace_migration.php`
- Production MySQL `parlink` database (`SHOW TABLES LIKE 'sharaf%'`, `SHOW COLUMNS FROM sharaf_issues`, `SELECT id, title_fa FROM sharaf_roles`)

---

## 1. Existing Tables (21 Tables Confirmed in Production & `sharaf_schema.sql`)

1. `sharaf_roles` (16 rows on production; 10 seeded in `sharaf_schema.sql`)
2. `sharaf_users`
3. `sharaf_issues` (18 columns on production; 9 columns in `sharaf_schema.sql`)
4. `sharaf_workgroups`
5. `sharaf_invitations`
6. `sharaf_collaborations`
7. `sharaf_records`
8. `sharaf_record_versions`
9. `sharaf_feedbacks`
10. `sharaf_badges`
11. `sharaf_user_badges`
12. `sharaf_parliament_packets`
13. `sharaf_portfolio_works`
14. `sharaf_posts`
15. `sharaf_ai_drafts`
16. `sharaf_student_tasks`
17. `sharaf_student_task_claims`
18. `sharaf_school_observations`
19. `sharaf_workspace_messages`
20. `sharaf_presskit_briefs`
21. `sharaf_events`

---

## 2. Verified Schema & Migration Inconsistencies

### A. Missing `sharaf_user_quests` Table (Critical — Data Integrity)
- **Symptom:** `SharafGamificationService::claimQuest()` reads quest completion dynamically in `getStatus()` and immediately calls `SharafUser::addImpactPoints($userId, $points)` without recording that the quest was claimed.
- **Impact:** Any authenticated user can call `POST /api/sharaf/gamification/claim-quest` repeatedly for the same quest and farm unlimited `impact_score`.
- **Required Table:**
  `sharaf_user_quests (id, user_id, quest_id, points_awarded, claimed_at, UNIQUE KEY uq_sharaf_user_quest (user_id, quest_id))` with FK to `sharaf_users(id) ON DELETE CASCADE`.

### B. `sharaf_schema.sql` vs. Production `sharaf_issues` Drift
- **Verified:** Production `sharaf_issues` has 18 columns (`id, title_fa, subtitle_fa, summary_fa, commission_name, description_fa, expected_output_fa, owner_name_fa, visibility_note_fa, timeframe_fa, skills_json, role_reasons_json, priority_level, icon, is_active, sort_order, created_at, updated_at`).
- **Drift:** `database/sharaf_schema.sql` (lines 44–54) omits the 9 columns added by `database/run_sharaf_issues_migration.php` (`summary_fa`, `expected_output_fa`, `owner_name_fa`, `visibility_note_fa`, `timeframe_fa`, `skills_json`, `role_reasons_json`, `sort_order`, `updated_at`).
- **Risk:** A fresh install using `run_sharaf_migration.php` (`sharaf_schema.sql`) without `run_sharaf_issues_migration.php` breaks `SharafWorkspaceController::overview`, `SharafCivicMediaService`, and `models/SharafIssue.php`.

### C. Conflicting Seed Data Across Migration Scripts
- `sharaf_schema.sql` seeds `'water'` and `'energy'`.
- Both `run_workspace_migration.php` and `run_sharaf_issues_migration.php` seed `'access'` and `'innovation'` with **different** titles, descriptions, commissions, priorities, icons, and workgroup rows.
- `SharafCivicMediaService::ensurePresskitSchema()` creates `sharaf_presskit_briefs` **without** `fk_sharaf_pk_issue` (which exists in `sharaf_schema.sql`) and `INSERT IGNORE`s rows for `'water'`, `'energy'`, `'access'`, `'innovation'`.

### D. Status ENUM Mismatch in `SharafEducationService::progressMission`
- `sharaf_records.status` ENUM (`sharaf_schema.sql` line 106): `'draft' | 'submitted' | 'reviewing' | 'revise_requested' | 'approved' | 'packet_ready' | 'archived'`.
- `SharafEducationService::progressMission()` (line 249) checks `$existing['status'] === 'reviewed'`, which is not a valid `sharaf_records.status` value (`'reviewed'` only exists in `sharaf_student_task_claims.status`).

### E. Role ID Drift Between `sharaf_roles` and PHP Controllers/Services
- Production `sharaf_roles` contains 16 role IDs (`academia, civic_lead, expert, innovation, media, mp_office, mp_rep, network_secretary, ngo, press_rep, school, specialist, student, university_prof, workgroup_lead, young_innovator`).
- `SharafProfileController` checks `['workgroup_lead', 'coordinator', 'admin']` (neither `coordinator` nor `admin` is in `sharaf_roles`), and `promoteRole` validates against legacy role IDs (`academia`, `innovation`, `expert`, `ngo`, `student`, `school`, `media`, `workgroup_lead`).

### F. Runtime `CREATE TABLE IF NOT EXISTS` in Services
- `SharafWorkspaceController::ensureMessagesTable()`, `SharafCivicMediaService::ensurePresskitSchema()`, and `SharafHomeService::ensureEventsSchema()` execute DDL (`CREATE TABLE IF NOT EXISTS` / `INSERT IGNORE`) on live API requests instead of relying solely on migrations.
