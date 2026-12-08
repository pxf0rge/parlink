USE parlink;

-- درخواست ارتباط شهروند با دفتر نماینده
CREATE TABLE IF NOT EXISTS contact_requests (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    tracking_code VARCHAR(32) NOT NULL,
    user_id BIGINT UNSIGNED NOT NULL,
    representative_id BIGINT UNSIGNED NOT NULL,
    subject VARCHAR(32) NOT NULL,
    description TEXT NOT NULL,
    priority VARCHAR(16) NOT NULL DEFAULT 'normal',
    city VARCHAR(120) NULL,
    district VARCHAR(200) NULL,
    attachments_json JSON NULL,
    status VARCHAR(32) NOT NULL DEFAULT 'pending_review',
    representative_response TEXT NULL,
    scheduled_label VARCHAR(200) NULL,
    timeline_json JSON NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY uq_contact_tracking (tracking_code),
    KEY idx_contact_user (user_id, id),
    KEY idx_contact_rep (representative_id, status, id),
    CONSTRAINT fk_contact_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    CONSTRAINT fk_contact_rep FOREIGN KEY (representative_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- گفتگوی شهروند ↔ دفتر نماینده
CREATE TABLE IF NOT EXISTS office_chat_messages (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    citizen_user_id BIGINT UNSIGNED NOT NULL,
    representative_user_id BIGINT UNSIGNED NOT NULL,
    sender_user_id BIGINT UNSIGNED NOT NULL,
    body TEXT NOT NULL,
    seen_at TIMESTAMP NULL DEFAULT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    KEY idx_office_chat_thread (representative_user_id, citizen_user_id, id),
    KEY idx_office_chat_citizen (citizen_user_id, representative_user_id, id),
    KEY idx_office_chat_seen (representative_user_id, citizen_user_id, seen_at),
    CONSTRAINT fk_office_chat_citizen FOREIGN KEY (citizen_user_id) REFERENCES users(id) ON DELETE CASCADE,
    CONSTRAINT fk_office_chat_rep FOREIGN KEY (representative_user_id) REFERENCES users(id) ON DELETE CASCADE,
    CONSTRAINT fk_office_chat_sender FOREIGN KEY (sender_user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
