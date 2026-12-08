USE parlink;

CREATE TABLE IF NOT EXISTS representatives (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    source_id VARCHAR(32) NOT NULL,
    period_no INT UNSIGNED NOT NULL DEFAULT 36,
    full_name VARCHAR(200) NOT NULL,
    first_name VARCHAR(100) NULL DEFAULT NULL,
    last_name VARCHAR(150) NULL DEFAULT NULL,
    province_name VARCHAR(120) NULL DEFAULT NULL,
    province_id INT UNSIGNED NULL DEFAULT NULL,
    electoral_district VARCHAR(250) NULL DEFAULT NULL,
    constituency_label VARCHAR(300) NULL DEFAULT NULL,
    photo_url VARCHAR(500) NULL DEFAULT NULL,
    photo_source_url VARCHAR(500) NULL DEFAULT NULL,
    source_url VARCHAR(500) NOT NULL,
    scraped_at DATETIME NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY uq_reps_source_period (source_id, period_no),
    KEY idx_reps_province_name (province_name),
    KEY idx_reps_province_id (province_id),
    KEY idx_reps_full_name (full_name),
    CONSTRAINT fk_reps_province FOREIGN KEY (province_id) REFERENCES provinces(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS representative_sync_runs (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    started_at DATETIME NOT NULL,
    finished_at DATETIME NULL DEFAULT NULL,
    status ENUM('running', 'success', 'failed') NOT NULL DEFAULT 'running',
    pages_scanned INT NOT NULL DEFAULT 0,
    reps_found INT NOT NULL DEFAULT 0,
    reps_saved INT NOT NULL DEFAULT 0,
    photos_saved INT NOT NULL DEFAULT 0,
    error_message TEXT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
