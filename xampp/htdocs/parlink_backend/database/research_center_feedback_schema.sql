CREATE TABLE IF NOT EXISTS research_center_feedback (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT UNSIGNED NOT NULL,
    domain_key VARCHAR(40) NOT NULL DEFAULT 'general',
    kind ENUM('suggestion', 'criticism') NOT NULL DEFAULT 'suggestion',
    subject VARCHAR(200) NOT NULL,
    body TEXT NOT NULL,
    status ENUM('new', 'seen', 'archived') NOT NULL DEFAULT 'new',
    admin_note VARCHAR(500) NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NULL DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_rcf_user (user_id),
    INDEX idx_rcf_status (status),
    INDEX idx_rcf_kind (kind),
    INDEX idx_rcf_created (created_at),
    CONSTRAINT fk_rcf_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
