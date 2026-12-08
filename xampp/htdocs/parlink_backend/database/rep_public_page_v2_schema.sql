CREATE TABLE IF NOT EXISTS rep_votes_stances (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    rep_user_id BIGINT UNSIGNED NOT NULL,
    entry_type ENUM('vote','stance') NOT NULL DEFAULT 'vote',
    title VARCHAR(220) NOT NULL,
    body TEXT NULL,
    vote_result ENUM('for','against','abstain','unavailable') NULL DEFAULT NULL,
    stage_label VARCHAR(160) NULL DEFAULT NULL,
    source_label VARCHAR(220) NULL DEFAULT NULL,
    source_url VARCHAR(500) NULL DEFAULT NULL,
    action_label VARCHAR(120) NULL DEFAULT NULL,
    published_at DATETIME NULL DEFAULT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    KEY idx_rep_votes_rep (rep_user_id, entry_type, id),
    CONSTRAINT fk_rep_votes_rep FOREIGN KEY (rep_user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS rep_live_reminders (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT UNSIGNED NOT NULL,
    rep_user_id BIGINT UNSIGNED NOT NULL,
    post_id BIGINT UNSIGNED NULL DEFAULT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uq_rep_live_reminder (user_id, rep_user_id, post_id),
    CONSTRAINT fk_rep_live_rem_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    CONSTRAINT fk_rep_live_rem_rep FOREIGN KEY (rep_user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
