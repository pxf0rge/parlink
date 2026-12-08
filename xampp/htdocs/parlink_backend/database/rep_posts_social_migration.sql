-- Social features for rep_posts: pin, saves, comments, comment likes/reports
-- Idempotent via migrate_rep_posts_social.php

ALTER TABLE rep_posts
    ADD COLUMN is_pinned TINYINT(1) NOT NULL DEFAULT 0 AFTER view_count,
    ADD COLUMN pinned_at DATETIME NULL DEFAULT NULL AFTER is_pinned,
    ADD COLUMN author_user_id BIGINT UNSIGNED NULL DEFAULT NULL AFTER rep_user_id;

CREATE TABLE IF NOT EXISTS rep_post_saves (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    post_id BIGINT UNSIGNED NOT NULL,
    user_id BIGINT UNSIGNED NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uq_rep_post_save (post_id, user_id),
    CONSTRAINT fk_rep_post_save_post FOREIGN KEY (post_id) REFERENCES rep_posts(id) ON DELETE CASCADE,
    CONSTRAINT fk_rep_post_save_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS rep_post_comments (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    post_id BIGINT UNSIGNED NOT NULL,
    user_id BIGINT UNSIGNED NOT NULL,
    body TEXT NOT NULL,
    like_count INT UNSIGNED NOT NULL DEFAULT 0,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    KEY idx_rep_post_comments_post (post_id, id),
    CONSTRAINT fk_rep_post_comment_post FOREIGN KEY (post_id) REFERENCES rep_posts(id) ON DELETE CASCADE,
    CONSTRAINT fk_rep_post_comment_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS rep_post_comment_likes (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    comment_id BIGINT UNSIGNED NOT NULL,
    user_id BIGINT UNSIGNED NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uq_rep_comment_like (comment_id, user_id),
    CONSTRAINT fk_rep_comment_like_comment FOREIGN KEY (comment_id) REFERENCES rep_post_comments(id) ON DELETE CASCADE,
    CONSTRAINT fk_rep_comment_like_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS rep_post_comment_reports (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    comment_id BIGINT UNSIGNED NOT NULL,
    user_id BIGINT UNSIGNED NOT NULL,
    reason VARCHAR(255) NULL DEFAULT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uq_rep_comment_report (comment_id, user_id),
    CONSTRAINT fk_rep_comment_report_comment FOREIGN KEY (comment_id) REFERENCES rep_post_comments(id) ON DELETE CASCADE,
    CONSTRAINT fk_rep_comment_report_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
