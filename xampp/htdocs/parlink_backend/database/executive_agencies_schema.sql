USE parlink;

CREATE TABLE IF NOT EXISTS executive_agencies (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(200) NOT NULL,
    short_name VARCHAR(80) NULL,
    category VARCHAR(80) NOT NULL DEFAULT 'ministry',
    description TEXT NULL,
    phone VARCHAR(40) NULL,
    email VARCHAR(190) NULL,
    website VARCHAR(300) NULL,
    address VARCHAR(500) NULL,
    province VARCHAR(120) NULL,
    contact_person VARCHAR(160) NULL,
    is_active TINYINT(1) NOT NULL DEFAULT 1,
    sort_order INT NOT NULL DEFAULT 0,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    KEY idx_exec_agencies_active (is_active, sort_order),
    KEY idx_exec_agencies_category (category)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS executive_agency_messages (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    agency_id BIGINT UNSIGNED NOT NULL,
    sender_user_id BIGINT UNSIGNED NOT NULL,
    body TEXT NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    KEY idx_exec_msg_agency (agency_id, created_at),
    KEY idx_exec_msg_sender (sender_user_id),
    CONSTRAINT fk_exec_msg_agency FOREIGN KEY (agency_id)
        REFERENCES executive_agencies(id) ON DELETE CASCADE,
    CONSTRAINT fk_exec_msg_sender FOREIGN KEY (sender_user_id)
        REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
