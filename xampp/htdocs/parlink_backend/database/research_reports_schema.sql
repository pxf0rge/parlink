-- Schema for Research Center Reports (گزارش‌های مرکز پژوهش‌های مجلس)

CREATE TABLE IF NOT EXISTS report_sync_runs (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    started_at DATETIME NOT NULL,
    finished_at DATETIME NULL DEFAULT NULL,
    status ENUM('running', 'success', 'failed') NOT NULL DEFAULT 'running',
    pages_scanned INT NOT NULL DEFAULT 0,
    reports_found INT NOT NULL DEFAULT 0,
    reports_saved INT NOT NULL DEFAULT 0,
    error_message TEXT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

DROP TABLE IF EXISTS research_reports;

CREATE TABLE research_reports (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    source_id VARCHAR(32) NOT NULL,
    serial_number VARCHAR(64) NULL DEFAULT NULL,
    domain_id INT UNSIGNED NULL DEFAULT NULL,
    title VARCHAR(500) NOT NULL,
    title_raw VARCHAR(500) NULL DEFAULT NULL,
    office VARCHAR(250) NULL DEFAULT NULL,
    report_type VARCHAR(120) NULL DEFAULT NULL,
    year INT NULL DEFAULT NULL,
    published_date_jalali CHAR(10) NULL DEFAULT NULL,
    published_date_gregorian DATE NULL DEFAULT NULL,
    abstract_raw MEDIUMTEXT NULL,
    summary_ai TEXT NULL,
    key_points_json JSON NULL,
    authors_json JSON NULL,
    topics_json JSON NULL,
    pdf_url VARCHAR(500) NULL DEFAULT NULL,
    source_url VARCHAR(500) NOT NULL,
    source_name VARCHAR(160) NOT NULL DEFAULT 'مرکز پژوهش‌های مجلس شورای اسلامی',
    text_rewritten_at DATETIME NULL DEFAULT NULL,
    scraped_at DATETIME NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY uq_reports_source_id (source_id),
    KEY idx_reports_published_jalali (published_date_jalali),
    KEY idx_reports_office (office),
    KEY idx_reports_report_type (report_type)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
