USE parlink;

CREATE TABLE IF NOT EXISTS media_post_likes (
    post_id BIGINT UNSIGNED NOT NULL,
    user_id BIGINT UNSIGNED NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (post_id, user_id),
    KEY idx_media_post_likes_user (user_id),
    CONSTRAINT fk_media_post_likes_post FOREIGN KEY (post_id)
        REFERENCES media_posts(id) ON DELETE CASCADE,
    CONSTRAINT fk_media_post_likes_user FOREIGN KEY (user_id)
        REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
