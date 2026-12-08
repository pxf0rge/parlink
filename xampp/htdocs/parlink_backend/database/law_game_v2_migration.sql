-- Law Game v2 — multi-type questions, badges, attempts
-- Run via: php tools/migrate_law_game_v2.php

USE parlink;

-- Question extensions (safe re-run via migration PHP column checks)
ALTER TABLE law_game_questions
    ADD COLUMN question_type VARCHAR(40) NOT NULL DEFAULT 'multiple_choice' AFTER sort_order,
    ADD COLUMN payload_json JSON NULL AFTER explanation,
    ADD COLUMN difficulty TINYINT UNSIGNED NOT NULL DEFAULT 1 AFTER payload_json,
    ADD COLUMN base_xp INT UNSIGNED NOT NULL DEFAULT 10 AFTER difficulty,
    ADD COLUMN hint VARCHAR(400) NULL AFTER base_xp,
    ADD COLUMN media_url VARCHAR(500) NULL AFTER hint,
    ADD COLUMN law_name VARCHAR(300) NULL AFTER media_url,
    ADD COLUMN law_article VARCHAR(120) NULL AFTER law_name,
    ADD COLUMN source_note TEXT NULL AFTER law_article,
    ADD COLUMN source_url VARCHAR(500) NULL AFTER source_note,
    ADD COLUMN tags_json JSON NULL AFTER source_url,
    ADD COLUMN is_active TINYINT(1) NOT NULL DEFAULT 1 AFTER tags_json,
    ADD COLUMN updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP AFTER is_active;

CREATE TABLE IF NOT EXISTS law_game_answer_keys (
    question_id INT UNSIGNED NOT NULL PRIMARY KEY,
    correct_payload_json JSON NOT NULL,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT fk_law_game_answer_keys_question
        FOREIGN KEY (question_id) REFERENCES law_game_questions(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS law_game_badges (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    slug VARCHAR(64) NOT NULL,
    title VARCHAR(160) NOT NULL,
    description VARCHAR(400) NOT NULL DEFAULT '',
    icon VARCHAR(40) NOT NULL DEFAULT 'emoji_events',
    rule_json JSON NOT NULL,
    xp_bonus INT UNSIGNED NOT NULL DEFAULT 0,
    is_active TINYINT(1) NOT NULL DEFAULT 1,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uq_law_game_badges_slug (slug)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS user_law_game_badges (
    user_id BIGINT UNSIGNED NOT NULL,
    badge_id INT UNSIGNED NOT NULL,
    earned_at DATETIME NOT NULL,
    PRIMARY KEY (user_id, badge_id),
    CONSTRAINT fk_user_law_game_badges_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    CONSTRAINT fk_user_law_game_badges_badge FOREIGN KEY (badge_id) REFERENCES law_game_badges(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS law_game_attempts (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT UNSIGNED NOT NULL,
    level_id INT UNSIGNED NOT NULL,
    started_at DATETIME NOT NULL,
    finished_at DATETIME NULL,
    status ENUM('started','needs_review','completed','abandoned') NOT NULL DEFAULT 'started',
    correct_count INT UNSIGNED NOT NULL DEFAULT 0,
    wrong_count INT UNSIGNED NOT NULL DEFAULT 0,
    combo_max INT UNSIGNED NOT NULL DEFAULT 0,
    xp_earned INT UNSIGNED NOT NULL DEFAULT 0,
    duration_ms INT UNSIGNED NULL,
    meta_json JSON NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    KEY idx_law_game_attempts_user (user_id),
    KEY idx_law_game_attempts_level (level_id),
    CONSTRAINT fk_law_game_attempts_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    CONSTRAINT fk_law_game_attempts_level FOREIGN KEY (level_id) REFERENCES law_game_levels(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
