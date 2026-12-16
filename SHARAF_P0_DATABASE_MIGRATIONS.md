# SHARAF P0 Database Migrations Report

**Date:** 2026-12-16  
**Scope:** Schema Reconciliation & Safe Production Migration (`sharaf_user_quests`, `sharaf_issues`)

---

## 1. Schema Reconciliation (`sharaf_schema.sql`)
- **Missing Table Added:** `sharaf_user_quests`
  - Columns: `id` (`BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY`), `user_id` (`BIGINT UNSIGNED NOT NULL`), `quest_id` (`VARCHAR(64) NOT NULL`), `points_awarded` (`INT UNSIGNED NOT NULL DEFAULT 0`), `claimed_at` (`DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP`).
  - Constraints & Indexes: `UNIQUE KEY uk_sharaf_user_quest (user_id, quest_id)`, `INDEX idx_suq_user (user_id)`, `CONSTRAINT fk_sharaf_suq_user FOREIGN KEY (user_id) REFERENCES sharaf_users (id) ON DELETE CASCADE`.
- **Missing Columns Reconciled on `sharaf_issues`:** Added the 9 enrichment columns from `database/run_sharaf_issues_migration.php` (`summary_fa`, `expected_output_fa`, `owner_name_fa`, `visibility_note_fa`, `timeframe_fa`, `skills_json`, `role_reasons_json`, `sort_order`, `updated_at`) to `database/sharaf_schema.sql` so fresh installations match production.

## 2. Idempotent Migration Script
- **File:** `xampp/htdocs/parlink_backend/database/run_sharaf_p0_migration.php`
- **Operations:**
  1. `CREATE TABLE IF NOT EXISTS sharaf_user_quests (...)`
  2. Checks `INFORMATION_SCHEMA.COLUMNS` before adding any missing column on `sharaf_issues`.
  3. Non-destructive: no `DROP`, `TRUNCATE`, or data deletion.

## 3. Production Backup & Execution
- **Pre-Migration Backup:** `/var/backups/parlinkapp/sharaf_p0_pre_migration_20261216_013242.sql` (`BACKUP_OK`)
- **Production Execution Result:**
  - `+ Verified table sharaf_user_quests (UNIQUE uk_sharaf_user_quest).`
  - `Sharaf P0 Migration completed safely. sharaf_users=32, sharaf_user_quests=0`
- **Local Dev Execution Result:**
  - Verified `sharaf_user_quests` and added the 9 missing `sharaf_issues` columns (`sharaf_users=22, sharaf_user_quests=0`).

## 4. Rollback Strategy
- `sharaf_user_quests` is an additive table; if rollback were ever required, application code can be reverted and the pre-migration backup `/var/backups/parlinkapp/sharaf_p0_pre_migration_20261216_013242.sql` is available on the server.
