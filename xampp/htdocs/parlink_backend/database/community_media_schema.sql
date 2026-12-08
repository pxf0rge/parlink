-- Parlink — community suggestions support + verified media
-- Prototype phase: local MySQL, applied via mysql CLI (see tools/seed_community_media.php).

USE parlink;

-- حمایت شهروندان از پیشنهادها (هر شهروند فقط یک بار)
CREATE TABLE IF NOT EXISTS suggestion_supports (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    suggestion_id BIGINT UNSIGNED NOT NULL,
    user_id BIGINT UNSIGNED NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uq_suggestion_supporter (suggestion_id, user_id),
    KEY idx_supports_user (user_id),
    CONSTRAINT fk_supports_suggestion FOREIGN KEY (suggestion_id) REFERENCES suggestions(id) ON DELETE CASCADE,
    CONSTRAINT fk_supports_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- سازمان‌های رسانه‌ای (حساب رسانه + وضعیت تأیید)
CREATE TABLE IF NOT EXISTS media_organizations (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT UNSIGNED NOT NULL,
    name VARCHAR(160) NOT NULL,
    media_type VARCHAR(32) NOT NULL DEFAULT 'other',
    responsible_name VARCHAR(160) NOT NULL DEFAULT '',
    province VARCHAR(80) NOT NULL DEFAULT '',
    city VARCHAR(80) NOT NULL DEFAULT '',
    license_number VARCHAR(80) NOT NULL DEFAULT '',
    license_issuer VARCHAR(160) NOT NULL DEFAULT '',
    license_expiry VARCHAR(20) NOT NULL DEFAULT '',
    license_path VARCHAR(255) NULL,
    logo_path VARCHAR(255) NULL,
    description TEXT NULL,
    verification_status VARCHAR(24) NOT NULL DEFAULT 'pending',
    status_note TEXT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    KEY idx_media_user (user_id),
    KEY idx_media_status (verification_status),
    CONSTRAINT fk_media_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- محتوای منتشرشده توسط رسانه‌های تأییدشده
CREATE TABLE IF NOT EXISTS media_posts (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    media_id BIGINT UNSIGNED NOT NULL,
    body TEXT NOT NULL,
    image_path VARCHAR(255) NULL,
    like_count INT UNSIGNED NOT NULL DEFAULT 0,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    KEY idx_media_posts_media (media_id, id),
    CONSTRAINT fk_media_posts_media FOREIGN KEY (media_id) REFERENCES media_organizations(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
