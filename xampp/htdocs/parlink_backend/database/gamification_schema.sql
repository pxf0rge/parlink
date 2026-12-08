-- Schema for Gamification, Representative Feedback, Scoreboard, and Badges

CREATE TABLE IF NOT EXISTS representative_feedbacks (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    representative_id BIGINT UNSIGNED NOT NULL,
    user_id BIGINT UNSIGNED NOT NULL,
    interaction_type ENUM('chat', 'meeting', 'office_case', 'general') NOT NULL DEFAULT 'chat',
    interaction_id VARCHAR(64) NULL DEFAULT NULL,
    rating TINYINT UNSIGNED NOT NULL,
    tags_json JSON NULL,
    comment TEXT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    KEY idx_rep_feedback_rep (representative_id),
    KEY idx_rep_feedback_user (user_id),
    KEY idx_rep_feedback_created (created_at),
    CONSTRAINT fk_rf_rep FOREIGN KEY (representative_id) REFERENCES representatives(id) ON DELETE CASCADE,
    CONSTRAINT fk_rf_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS representative_scores (
    representative_id BIGINT UNSIGNED PRIMARY KEY,
    feedback_score DECIMAL(5,2) NOT NULL DEFAULT 0.00,
    feedback_count INT UNSIGNED NOT NULL DEFAULT 0,
    feedback_avg_rating DECIMAL(3,2) NOT NULL DEFAULT 0.00,
    response_score DECIMAL(5,2) NOT NULL DEFAULT 0.00,
    activity_score DECIMAL(5,2) NOT NULL DEFAULT 0.00,
    presence_score DECIMAL(5,2) NOT NULL DEFAULT 0.00,
    total_score DECIMAL(5,2) NOT NULL DEFAULT 0.00,
    rank_national INT UNSIGNED NOT NULL DEFAULT 0,
    rank_province INT UNSIGNED NOT NULL DEFAULT 0,
    calculated_at DATETIME NOT NULL,
    KEY idx_rep_scores_total (total_score DESC),
    KEY idx_rep_scores_province (rank_province),
    CONSTRAINT fk_rs_rep FOREIGN KEY (representative_id) REFERENCES representatives(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS rep_badge_definitions (
    badge_key VARCHAR(64) PRIMARY KEY,
    title VARCHAR(120) NOT NULL,
    description VARCHAR(300) NOT NULL,
    icon VARCHAR(64) NOT NULL,
    color_hex VARCHAR(16) NOT NULL,
    category VARCHAR(64) NOT NULL DEFAULT 'performance',
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS representative_badges (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    representative_id BIGINT UNSIGNED NOT NULL,
    badge_key VARCHAR(64) NOT NULL,
    awarded_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    reason VARCHAR(250) NULL DEFAULT NULL,
    UNIQUE KEY uq_rep_badge (representative_id, badge_key),
    CONSTRAINT fk_rb_rep FOREIGN KEY (representative_id) REFERENCES representatives(id) ON DELETE CASCADE,
    CONSTRAINT fk_rb_badge FOREIGN KEY (badge_key) REFERENCES rep_badge_definitions(badge_key) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- پیش‌فرض مدال‌های سیستم
INSERT INTO rep_badge_definitions (badge_key, title, description, icon, color_hex, category)
VALUES
('responsive', 'نماینده پاسخگو', 'پاسخگویی به بیش از ۸۵٪ مطالبات و سرعت پاسخ کمتر از ۴ ساعت', 'check_circle', '#00A898', 'service'),
('peoples_choice', 'محبوب شهروندان', 'کسب حداقل ۲۰ نظر مردمی با میانگین رضایت بالای ۴.۵ ستاره', 'star', '#E8A317', 'reputation'),
('transparency_champion', 'صدای شفاف', 'انتشار منظم گزارش‌های عملکردی و بازتاب مواضع و آرا در پارلینک', 'campaign', '#0080D8', 'transparency'),
('community_leader', 'مردمی‌ترین', 'برگزاری منظم جلسات ملاقات مردمی و گفتگوهای برخط', 'groups', '#8B5CF6', 'presence'),
('policy_expert', 'پژوهش‌محور', 'استفاده مستمر و ارجاع به گزارش‌های مرکز پژوهش‌ها و قوانین مجلس', 'psychology', '#059669', 'expertise')
ON DUPLICATE KEY UPDATE title = VALUES(title), description = VALUES(description);
