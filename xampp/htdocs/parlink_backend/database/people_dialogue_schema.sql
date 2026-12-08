-- گفتگوی مردم (People Dialogue) — جایگزین UX چت کارت‌محور
-- اجرا از طریق: php tools/migrate_people_dialogue.php

CREATE TABLE IF NOT EXISTS people_topics (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    slug VARCHAR(64) NOT NULL,
    title VARCHAR(120) NOT NULL,
    icon_key VARCHAR(40) NULL,
    sort_order INT NOT NULL DEFAULT 0,
    is_active TINYINT(1) NOT NULL DEFAULT 1,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uq_people_topics_slug (slug)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS people_posts (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    author_id BIGINT UNSIGNED NOT NULL,
    topic_id INT UNSIGNED NULL,
    title VARCHAR(200) NOT NULL,
    body TEXT NOT NULL,
    district_label VARCHAR(160) NULL,
    electoral_district VARCHAR(160) NULL,
    status ENUM('draft','published','needs_edit','pending_review','hidden') NOT NULL DEFAULT 'draft',
    visibility ENUM('public','followers') NOT NULL DEFAULT 'public',
    image_path VARCHAR(500) NULL,
    linked_suggestion_id INT UNSIGNED NULL,
    linked_law_id INT UNSIGNED NULL,
    poll_id INT UNSIGNED NULL,
    reply_count INT UNSIGNED NOT NULL DEFAULT 0,
    save_count INT UNSIGNED NOT NULL DEFAULT 0,
    review_reason VARCHAR(255) NULL,
    reviewer_note TEXT NULL,
    reviewed_at DATETIME NULL,
    reviewed_by BIGINT UNSIGNED NULL,
    published_at DATETIME NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    deleted_at DATETIME NULL,
    KEY idx_people_posts_feed (status, published_at, id),
    KEY idx_people_posts_author (author_id, status),
    KEY idx_people_posts_topic (topic_id),
    CONSTRAINT fk_people_posts_author FOREIGN KEY (author_id) REFERENCES users(id),
    CONSTRAINT fk_people_posts_topic FOREIGN KEY (topic_id) REFERENCES people_topics(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS people_post_replies (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    post_id INT UNSIGNED NOT NULL,
    author_id BIGINT UNSIGNED NOT NULL,
    parent_reply_id INT UNSIGNED NULL,
    body TEXT NOT NULL,
    is_office TINYINT(1) NOT NULL DEFAULT 0,
    office_title VARCHAR(160) NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    deleted_at DATETIME NULL,
    KEY idx_people_replies_post (post_id, id),
    CONSTRAINT fk_people_replies_post FOREIGN KEY (post_id) REFERENCES people_posts(id) ON DELETE CASCADE,
    CONSTRAINT fk_people_replies_author FOREIGN KEY (author_id) REFERENCES users(id),
    CONSTRAINT fk_people_replies_parent FOREIGN KEY (parent_reply_id) REFERENCES people_post_replies(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS people_post_saves (
    post_id INT UNSIGNED NOT NULL,
    user_id BIGINT UNSIGNED NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (post_id, user_id),
    CONSTRAINT fk_people_saves_post FOREIGN KEY (post_id) REFERENCES people_posts(id) ON DELETE CASCADE,
    CONSTRAINT fk_people_saves_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS people_topic_follows (
    topic_id INT UNSIGNED NOT NULL,
    user_id BIGINT UNSIGNED NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (topic_id, user_id),
    CONSTRAINT fk_people_topic_follows_topic FOREIGN KEY (topic_id) REFERENCES people_topics(id) ON DELETE CASCADE,
    CONSTRAINT fk_people_topic_follows_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS people_post_follows (
    post_id INT UNSIGNED NOT NULL,
    user_id BIGINT UNSIGNED NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (post_id, user_id),
    CONSTRAINT fk_people_post_follows_post FOREIGN KEY (post_id) REFERENCES people_posts(id) ON DELETE CASCADE,
    CONSTRAINT fk_people_post_follows_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS people_post_reports (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    post_id INT UNSIGNED NOT NULL,
    reporter_id BIGINT UNSIGNED NOT NULL,
    reason ENUM('personal_info','harassment','spam','other') NOT NULL,
    note TEXT NULL,
    status ENUM('open','reviewed','dismissed') NOT NULL DEFAULT 'open',
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    KEY idx_people_reports_post (post_id, status),
    CONSTRAINT fk_people_reports_post FOREIGN KEY (post_id) REFERENCES people_posts(id) ON DELETE CASCADE,
    CONSTRAINT fk_people_reports_user FOREIGN KEY (reporter_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS people_post_appeals (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    post_id INT UNSIGNED NOT NULL,
    user_id BIGINT UNSIGNED NOT NULL,
    explanation TEXT NOT NULL,
    status ENUM('open','accepted','rejected') NOT NULL DEFAULT 'open',
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    KEY idx_people_appeals_post (post_id, status),
    CONSTRAINT fk_people_appeals_post FOREIGN KEY (post_id) REFERENCES people_posts(id) ON DELETE CASCADE,
    CONSTRAINT fk_people_appeals_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
