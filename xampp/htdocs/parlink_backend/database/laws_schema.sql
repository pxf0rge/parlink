USE parlink;

CREATE TABLE IF NOT EXISTS laws (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    source_id VARCHAR(32) NOT NULL,
    title VARCHAR(500) NOT NULL,
    title_raw VARCHAR(500) NULL DEFAULT NULL,
    subject VARCHAR(500) NULL DEFAULT NULL,
    approval_date_jalali CHAR(10) NULL DEFAULT NULL,
    approval_date_gregorian DATE NULL DEFAULT NULL,
    announcement_date_jalali CHAR(10) NULL DEFAULT NULL,
    announcement_number VARCHAR(120) NULL DEFAULT NULL,
    gazette_number VARCHAR(120) NULL DEFAULT NULL,
    approving_authority VARCHAR(200) NULL DEFAULT NULL,
    status VARCHAR(120) NULL DEFAULT NULL,
    summary TEXT NULL,
    body_text LONGTEXT NULL,
    body_text_raw LONGTEXT NULL,
    text_rewritten_at DATETIME NULL DEFAULT NULL,
    source_url VARCHAR(500) NOT NULL,
    print_url VARCHAR(500) NOT NULL,
    scraped_at DATETIME NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY uq_laws_source_id (source_id),
    KEY idx_laws_approval_jalali (approval_date_jalali),
    KEY idx_laws_approval_gregorian (approval_date_gregorian)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS law_sync_runs (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    started_at DATETIME NOT NULL,
    finished_at DATETIME NULL DEFAULT NULL,
    status ENUM('running', 'success', 'failed') NOT NULL DEFAULT 'running',
    pages_scanned INT NOT NULL DEFAULT 0,
    laws_found INT NOT NULL DEFAULT 0,
    laws_saved INT NOT NULL DEFAULT 0,
    error_message TEXT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
