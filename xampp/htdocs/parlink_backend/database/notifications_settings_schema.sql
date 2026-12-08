USE parlink;

-- اعلان‌های کاربر (نماینده / مسئول دفتر / شهروند)
CREATE TABLE IF NOT EXISTS user_notifications (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT UNSIGNED NOT NULL,
    category VARCHAR(32) NOT NULL DEFAULT 'system',
    title VARCHAR(200) NOT NULL,
    body TEXT NOT NULL,
    ref_kind VARCHAR(40) NULL,
    ref_id VARCHAR(64) NULL,
    dedupe_key VARCHAR(120) NULL,
    is_read TINYINT(1) NOT NULL DEFAULT 0,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uq_user_notif_dedupe (user_id, dedupe_key),
    KEY idx_user_notif_inbox (user_id, is_read, id),
    CONSTRAINT fk_user_notif_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ترجیحات اعلان + حریم خصوصی دفتر نماینده
CREATE TABLE IF NOT EXISTS rep_app_settings (
    user_id BIGINT UNSIGNED NOT NULL PRIMARY KEY,
    notify_on_requests TINYINT(1) NOT NULL DEFAULT 1,
    notify_on_messages TINYINT(1) NOT NULL DEFAULT 1,
    notify_on_sessions TINYINT(1) NOT NULL DEFAULT 1,
    notify_on_digest TINYINT(1) NOT NULL DEFAULT 0,
    private_mode TINYINT(1) NOT NULL DEFAULT 0,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT fk_rep_app_settings_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
