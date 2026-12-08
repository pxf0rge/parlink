-- پایگاه داده شورای شهر و مدیریت شهری در پارلینک
USE parlink;

CREATE TABLE IF NOT EXISTS councils (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    city_id BIGINT UNSIGNED NOT NULL,
    city_name VARCHAR(120) NOT NULL,
    term_label VARCHAR(100) NOT NULL DEFAULT 'دوره ششم',
    term_subtitle VARCHAR(250) NULL DEFAULT 'شورای اسلامی شهر و مدیریت شهری',
    overview TEXT NULL,
    stats_cache JSON NULL,
    is_active TINYINT(1) NOT NULL DEFAULT 1,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY uq_councils_city_id (city_id),
    KEY idx_councils_city_name (city_name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS council_commissions (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    council_id BIGINT UNSIGNED NOT NULL,
    title VARCHAR(200) NOT NULL,
    description TEXT NULL,
    sort_order INT NOT NULL DEFAULT 0,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    KEY idx_commissions_council (council_id),
    CONSTRAINT fk_commissions_council FOREIGN KEY (council_id) REFERENCES councils(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS council_members (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    council_id BIGINT UNSIGNED NOT NULL,
    full_name VARCHAR(200) NOT NULL,
    role VARCHAR(100) NOT NULL DEFAULT 'عضو شورا',
    district VARCHAR(200) NOT NULL,
    commission VARCHAR(200) NOT NULL,
    party VARCHAR(100) NULL DEFAULT NULL,
    bio TEXT NULL,
    photo_url VARCHAR(500) NULL DEFAULT NULL,
    phone_hint VARCHAR(50) NULL DEFAULT NULL,
    order_index INT NOT NULL DEFAULT 0,
    is_active TINYINT(1) NOT NULL DEFAULT 1,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    KEY idx_council_members_council (council_id),
    KEY idx_council_members_role (role),
    KEY idx_council_members_commission (commission),
    KEY idx_council_members_name (full_name),
    CONSTRAINT fk_members_council FOREIGN KEY (council_id) REFERENCES councils(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS city_resolutions (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    council_id BIGINT UNSIGNED NOT NULL,
    title VARCHAR(500) NOT NULL,
    summary TEXT NOT NULL,
    body LONGTEXT NULL,
    status VARCHAR(100) NOT NULL DEFAULT 'در حال پیگیری',
    category VARCHAR(150) NOT NULL,
    date_label VARCHAR(50) NULL,
    resolved_at DATE NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    KEY idx_resolutions_council (council_id),
    KEY idx_resolutions_status (status),
    KEY idx_resolutions_category (category),
    KEY idx_resolutions_date (resolved_at),
    CONSTRAINT fk_resolutions_council FOREIGN KEY (council_id) REFERENCES councils(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS council_member_follows (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT UNSIGNED NOT NULL,
    member_id BIGINT UNSIGNED NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uq_cm_follows (user_id, member_id),
    KEY idx_cm_follows_member (member_id),
    CONSTRAINT fk_cm_follows_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    CONSTRAINT fk_cm_follows_member FOREIGN KEY (member_id) REFERENCES council_members(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS council_suggestions (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    council_id BIGINT UNSIGNED NOT NULL,
    author_id BIGINT UNSIGNED NOT NULL,
    commission_id BIGINT UNSIGNED NULL DEFAULT NULL,
    commission_title VARCHAR(200) NOT NULL DEFAULT '',
    district VARCHAR(150) NOT NULL DEFAULT '',
    title VARCHAR(300) NOT NULL,
    description TEXT NOT NULL,
    status ENUM('pending', 'under_review', 'approved', 'rejected', 'done') NOT NULL DEFAULT 'under_review',
    support_count INT UNSIGNED NOT NULL DEFAULT 0,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    KEY idx_cs_council (council_id),
    KEY idx_cs_author (author_id),
    KEY idx_cs_status (status),
    KEY idx_cs_commission (commission_title),
    CONSTRAINT fk_cs_council FOREIGN KEY (council_id) REFERENCES councils(id) ON DELETE CASCADE,
    CONSTRAINT fk_cs_author FOREIGN KEY (author_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS council_suggestion_supports (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    suggestion_id BIGINT UNSIGNED NOT NULL,
    user_id BIGINT UNSIGNED NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uq_css_user_suggestion (suggestion_id, user_id),
    KEY idx_css_user (user_id),
    CONSTRAINT fk_css_suggestion FOREIGN KEY (suggestion_id) REFERENCES council_suggestions(id) ON DELETE CASCADE,
    CONSTRAINT fk_css_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

