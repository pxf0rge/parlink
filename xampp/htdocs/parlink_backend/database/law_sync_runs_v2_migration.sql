-- Upgrade law_sync_runs for incremental ID-based cron reporting
ALTER TABLE law_sync_runs
  ADD COLUMN trigger_type VARCHAR(24) NOT NULL DEFAULT 'manual' AFTER status,
  ADD COLUMN start_source_id BIGINT UNSIGNED NULL AFTER pages_scanned,
  ADD COLUMN end_source_id BIGINT UNSIGNED NULL AFTER start_source_id,
  ADD COLUMN ai_rewritten_count INT NOT NULL DEFAULT 0 AFTER laws_saved,
  ADD COLUMN details_json MEDIUMTEXT NULL AFTER error_message;
