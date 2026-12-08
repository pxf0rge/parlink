USE parlink;

CREATE TABLE IF NOT EXISTS rep_promises (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    rep_user_id BIGINT UNSIGNED NOT NULL,
    title VARCHAR(200) NOT NULL,
    description TEXT NOT NULL,
    category VARCHAR(80) NOT NULL DEFAULT 'عمومی',
    made_label VARCHAR(40) NULL,
    due_label VARCHAR(40) NULL,
    progress TINYINT UNSIGNED NOT NULL DEFAULT 0,
    status VARCHAR(32) NOT NULL DEFAULT 'planned',
    updates_json JSON NULL,
    related_json JSON NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    KEY idx_rep_promises_rep (rep_user_id, status, id),
    CONSTRAINT fk_rep_promises_rep FOREIGN KEY (rep_user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
