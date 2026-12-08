-- ---------------------------------------------------------------------------
-- جلسات مجازی (یک‌به‌چند: نماینده ↔ مردم حوزه)
-- پخش تصویر/صدا روی SFU جدا (LiveKit) است؛ این جداول فقط کشف، عضویت،
-- چت متنی، پرسش‌وپاسخ و یادآوری را نگه می‌دارند. ترافیک مدیا از PHP رد نمی‌شود.
-- اعمال: php tools/migrate_virtual_sessions.php
-- نکته: users.id نوعش BIGINT UNSIGNED است؛ همه کلیدهای خارجی کاربر همان‌اند.
-- ---------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS virtual_sessions (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    rep_user_id BIGINT UNSIGNED NOT NULL,
    created_by_user_id BIGINT UNSIGNED NOT NULL,
    title VARCHAR(255) NOT NULL,
    description TEXT NULL,
    electoral_district VARCHAR(128) NULL,
    status ENUM('scheduled','live','ended','cancelled') NOT NULL DEFAULT 'scheduled',
    scheduled_at DATETIME NULL,
    started_at DATETIME NULL,
    ended_at DATETIME NULL,
    livekit_room VARCHAR(128) NULL,
    max_participants INT UNSIGNED NULL,
    peak_participants INT UNSIGNED NOT NULL DEFAULT 0,
    recording_url VARCHAR(512) NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    KEY idx_vs_rep_status (rep_user_id, status),
    KEY idx_vs_district_status (electoral_district, status),
    KEY idx_vs_livekit_room (livekit_room),
    CONSTRAINT fk_vs_rep FOREIGN KEY (rep_user_id) REFERENCES users (id) ON DELETE CASCADE,
    CONSTRAINT fk_vs_creator FOREIGN KEY (created_by_user_id) REFERENCES users (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS virtual_session_participants (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    session_id BIGINT UNSIGNED NOT NULL,
    user_id BIGINT UNSIGNED NOT NULL,
    joined_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    left_at DATETIME NULL,
    PRIMARY KEY (id),
    UNIQUE KEY uq_vs_participant (session_id, user_id),
    KEY idx_vs_part_open (session_id, left_at),
    CONSTRAINT fk_vs_part_session FOREIGN KEY (session_id) REFERENCES virtual_sessions (id) ON DELETE CASCADE,
    CONSTRAINT fk_vs_part_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS virtual_session_messages (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    session_id BIGINT UNSIGNED NOT NULL,
    user_id BIGINT UNSIGNED NOT NULL,
    body TEXT NOT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    KEY idx_vs_msg_session (session_id, id),
    CONSTRAINT fk_vs_msg_session FOREIGN KEY (session_id) REFERENCES virtual_sessions (id) ON DELETE CASCADE,
    CONSTRAINT fk_vs_msg_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS virtual_session_questions (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    session_id BIGINT UNSIGNED NOT NULL,
    user_id BIGINT UNSIGNED NOT NULL,
    body TEXT NOT NULL,
    answer_text TEXT NULL,
    is_answered TINYINT(1) NOT NULL DEFAULT 0,
    answered_at DATETIME NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    KEY idx_vs_q_session (session_id, id),
    CONSTRAINT fk_vs_q_session FOREIGN KEY (session_id) REFERENCES virtual_sessions (id) ON DELETE CASCADE,
    CONSTRAINT fk_vs_q_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS virtual_session_question_likes (
    question_id BIGINT UNSIGNED NOT NULL,
    user_id BIGINT UNSIGNED NOT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (question_id, user_id),
    CONSTRAINT fk_vs_ql_q FOREIGN KEY (question_id) REFERENCES virtual_session_questions (id) ON DELETE CASCADE,
    CONSTRAINT fk_vs_ql_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS virtual_session_reminders (
    session_id BIGINT UNSIGNED NOT NULL,
    user_id BIGINT UNSIGNED NOT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (session_id, user_id),
    CONSTRAINT fk_vs_rem_session FOREIGN KEY (session_id) REFERENCES virtual_sessions (id) ON DELETE CASCADE,
    CONSTRAINT fk_vs_rem_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
