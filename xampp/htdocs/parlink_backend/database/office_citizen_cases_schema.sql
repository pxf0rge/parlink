USE parlink;

-- پرونده‌های درخواست مردمی دفتر نماینده (متفاوت از «درخواست ارتباط»)
CREATE TABLE IF NOT EXISTS office_citizen_cases (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    tracking_code VARCHAR(32) NOT NULL,
    rep_user_id BIGINT UNSIGNED NOT NULL,
    citizen_user_id BIGINT UNSIGNED NULL,
    citizen_name VARCHAR(120) NOT NULL,
    citizen_phone VARCHAR(32) NULL,
    citizen_city VARCHAR(120) NULL,
    title VARCHAR(200) NOT NULL,
    description TEXT NOT NULL,
    category VARCHAR(80) NOT NULL DEFAULT 'عمومی',
    location VARCHAR(200) NULL,
    status VARCHAR(32) NOT NULL DEFAULT 'pending',
    referred_to VARCHAR(200) NULL,
    responses_json JSON NULL,
    notes_json JSON NULL,
    timeline_json JSON NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY uq_office_case_tracking (tracking_code),
    KEY idx_office_case_rep (rep_user_id, status, id),
    KEY idx_office_case_citizen (citizen_user_id, id),
    CONSTRAINT fk_office_case_rep FOREIGN KEY (rep_user_id) REFERENCES users(id) ON DELETE CASCADE,
    CONSTRAINT fk_office_case_citizen FOREIGN KEY (citizen_user_id) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
