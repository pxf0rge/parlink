-- Parlink — «فضای کار نمایندگان» (نسخه محلی/دمو)
-- شامل: صفحه عمومی و شبکه‌ اجتماعی نماینده، فضای همکاران (تجربه‌ها)،
-- موضوعات پرتکرار، حوزه تخصصی + گزارش مرکز پژوهش‌ها و اخبار حوزه،
-- منابع حمایتی (اسکان/وام) و درخواست‌های حمایتی، مصاحبه رسانه‌ها و
-- آموزش مسئولان دفتر.
--
-- اجرا با: php tools/migrate_rep_workspace.php

USE parlink;

-- ---------------------------------------------------------------------------
-- ۱) حوزه‌های تخصصی نمایندگان
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS rep_domains (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    domain_key VARCHAR(40) NOT NULL,
    label VARCHAR(80) NOT NULL,
    description TEXT NULL,
    sort_order INT NOT NULL DEFAULT 0,
    UNIQUE KEY uq_rep_domains_key (domain_key)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- فضای کار هر نماینده (کاربر با نقش representative) + حوزه انتخابی
CREATE TABLE IF NOT EXISTS representative_workspace (
    user_id BIGINT UNSIGNED NOT NULL PRIMARY KEY,
    domain_id INT UNSIGNED NULL DEFAULT NULL,
    public_intro TEXT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT fk_rep_ws_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    CONSTRAINT fk_rep_ws_domain FOREIGN KEY (domain_id) REFERENCES rep_domains(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- ۲) صفحه نماینده (شبکه‌ اجتماعی‌طور) — پست‌های عمومی + تجربه‌های همکاران
--    scope='public'     → صفحه عمومی نماینده (مطالب عام، لایوهای ذخیره‌شده)
--    scope='colleagues' → فضای مشترک بین خود نمایندگان (تجربه‌ها با موضوع)
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS rep_posts (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    rep_user_id BIGINT UNSIGNED NOT NULL,
    scope ENUM('public','colleagues') NOT NULL DEFAULT 'public',
    kind ENUM('text','image','video','live') NOT NULL DEFAULT 'text',
    topic VARCHAR(120) NULL DEFAULT NULL,
    title VARCHAR(220) NULL DEFAULT NULL,
    body TEXT NOT NULL,
    media_label VARCHAR(255) NULL DEFAULT NULL,
    live_duration_min INT UNSIGNED NULL DEFAULT NULL,
    like_count INT UNSIGNED NOT NULL DEFAULT 0,
    view_count INT UNSIGNED NOT NULL DEFAULT 0,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    KEY idx_rep_posts_scope (scope, id),
    KEY idx_rep_posts_rep (rep_user_id, scope, id),
    CONSTRAINT fk_rep_posts_user FOREIGN KEY (rep_user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS rep_post_likes (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    post_id BIGINT UNSIGNED NOT NULL,
    user_id BIGINT UNSIGNED NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uq_rep_post_like (post_id, user_id),
    CONSTRAINT fk_rep_post_like_post FOREIGN KEY (post_id) REFERENCES rep_posts(id) ON DELETE CASCADE,
    CONSTRAINT fk_rep_post_like_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- دنبال‌کردن صفحه عمومی نماینده توسط شهروندان/رسانه‌ها (لایه اجتماعی)
CREATE TABLE IF NOT EXISTS rep_page_followers (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    rep_user_id BIGINT UNSIGNED NOT NULL,
    user_id BIGINT UNSIGNED NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uq_rep_follower (rep_user_id, user_id),
    CONSTRAINT fk_rep_follower_rep FOREIGN KEY (rep_user_id) REFERENCES users(id) ON DELETE CASCADE,
    CONSTRAINT fk_rep_follower_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- ۳) موضوعات پرتکرار بین نمایندگان (مثلاً «تعهدات ارزی»)
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS rep_hot_topics (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    raised_by_rep_id BIGINT UNSIGNED NULL DEFAULT NULL,
    title VARCHAR(220) NOT NULL,
    description TEXT NULL,
    domain VARCHAR(80) NULL DEFAULT NULL,
    citizen_inquiries INT UNSIGNED NOT NULL DEFAULT 0,
    confirm_count INT UNSIGNED NOT NULL DEFAULT 0,
    status ENUM('open','in_review','escalated') NOT NULL DEFAULT 'open',
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    KEY idx_rep_hot_topics_status (status, confirm_count),
    CONSTRAINT fk_rep_hot_topics_rep FOREIGN KEY (raised_by_rep_id) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS rep_hot_topic_confirmations (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    topic_id BIGINT UNSIGNED NOT NULL,
    rep_user_id BIGINT UNSIGNED NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uq_rep_topic_confirm (topic_id, rep_user_id),
    CONSTRAINT fk_rep_topic_confirm_topic FOREIGN KEY (topic_id) REFERENCES rep_hot_topics(id) ON DELETE CASCADE,
    CONSTRAINT fk_rep_topic_confirm_user FOREIGN KEY (rep_user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- ۴) گزارش‌های مرکز پژوهش‌ها و اخبار هر حوزه
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS research_reports (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    domain_id INT UNSIGNED NOT NULL,
    title VARCHAR(250) NOT NULL,
    summary TEXT NULL,
    source_name VARCHAR(160) NOT NULL DEFAULT 'مرکز پژوهش‌های مجلس شورای اسلامی',
    document_label VARCHAR(160) NULL DEFAULT NULL,
    published_at DATE NULL DEFAULT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    KEY idx_research_reports_domain (domain_id, id),
    CONSTRAINT fk_research_reports_domain FOREIGN KEY (domain_id) REFERENCES rep_domains(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS field_news (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    domain_id INT UNSIGNED NOT NULL,
    title VARCHAR(250) NOT NULL,
    summary TEXT NULL,
    source_name VARCHAR(160) NULL DEFAULT NULL,
    published_at DATETIME NULL DEFAULT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    KEY idx_field_news_domain (domain_id, id),
    CONSTRAINT fk_field_news_domain FOREIGN KEY (domain_id) REFERENCES rep_domains(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- ۵) منابع حمایتی (اسکان/اقامت + وام و مسائل مالی) و درخواست‌های مردمی
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS support_resources (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    category ENUM('accommodation','financial') NOT NULL,
    subcategory VARCHAR(80) NULL DEFAULT NULL,
    title VARCHAR(220) NOT NULL,
    description TEXT NULL,
    province VARCHAR(80) NOT NULL DEFAULT 'تهران',
    city VARCHAR(80) NULL DEFAULT NULL,
    address VARCHAR(300) NULL DEFAULT NULL,
    phone VARCHAR(60) NULL DEFAULT NULL,
    cost_label VARCHAR(60) NULL DEFAULT NULL,
    -- ظرفیت خالی به «نفر» — برای اسکان؛ با تأیید درخواست کم می‌شود
    capacity INT UNSIGNED NULL DEFAULT NULL,
    capacity_label VARCHAR(80) NULL DEFAULT NULL,
    eligibility TEXT NULL,
    source_url VARCHAR(500) NULL DEFAULT NULL,
    -- نماینده‌ای که این منبع (مثلاً مسکن) را دستی اضافه کرده
    created_by_user_id BIGINT UNSIGNED NULL DEFAULT NULL,
    is_active TINYINT(1) NOT NULL DEFAULT 1,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    KEY idx_support_resources_cat (category, is_active, id),
    KEY idx_support_resources_creator (created_by_user_id),
    CONSTRAINT fk_support_resources_creator FOREIGN KEY (created_by_user_id) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- برنامه‌های وام (برای تطبیق خودکار واجد شرایط‌ها)
CREATE TABLE IF NOT EXISTS loan_programs (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    title VARCHAR(220) NOT NULL,
    description TEXT NULL,
    org_name VARCHAR(160) NULL DEFAULT NULL,
    min_credit_score INT NOT NULL DEFAULT 0,
    max_active_loans INT NOT NULL DEFAULT 99,
    for_rural TINYINT(1) NOT NULL DEFAULT 0,
    min_age INT NOT NULL DEFAULT 18,
    max_age INT NOT NULL DEFAULT 70,
    amount_label VARCHAR(80) NULL DEFAULT NULL,
    eligibility_notes TEXT NULL,
    is_active TINYINT(1) NOT NULL DEFAULT 1
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- پروفایل اعتباری سبک هر کاربر (فاز دمو: خوداظهاری + ارزیابی ساده)
CREATE TABLE IF NOT EXISTS credit_profiles (
    user_id BIGINT UNSIGNED NOT NULL PRIMARY KEY,
    credit_score INT NOT NULL DEFAULT 600,
    active_loans INT NOT NULL DEFAULT 0,
    income_monthly_label VARCHAR(60) NULL DEFAULT NULL,
    is_rural_resident TINYINT(1) NOT NULL DEFAULT 0,
    assessed_at DATETIME NULL DEFAULT NULL,
    CONSTRAINT fk_credit_profiles_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- درخواست‌های حمایتی مردمی (درخواست خودکار از اپ + نظارت نماینده)
CREATE TABLE IF NOT EXISTS support_requests (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT UNSIGNED NOT NULL,
    resource_id BIGINT UNSIGNED NULL DEFAULT NULL,
    category ENUM('accommodation','financial') NOT NULL,
    representative_id BIGINT UNSIGNED NULL DEFAULT NULL,
    -- تعداد نفراتی که شهروند اسکان می‌خواهد (به همان اندازه ظرفیت کم می‌شود)
    people_count INT UNSIGNED NOT NULL DEFAULT 1,
    form_data JSON NULL,
    tracking_code VARCHAR(24) NOT NULL,
    status ENUM('submitted','under_review','approved','rejected','completed') NOT NULL DEFAULT 'submitted',
    admin_note TEXT NULL,
    rep_note TEXT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY uq_support_requests_tracking (tracking_code),
    KEY idx_support_requests_user (user_id, id),
    KEY idx_support_requests_rep (representative_id, status),
    CONSTRAINT fk_support_requests_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    CONSTRAINT fk_support_requests_resource FOREIGN KEY (resource_id) REFERENCES support_resources(id) ON DELETE SET NULL,
    CONSTRAINT fk_support_requests_rep FOREIGN KEY (representative_id) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- ۶) مصاحبه/دیدار رسانه‌ها با نماینده (تأیید نماینده → انتشار)
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS media_interview_requests (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    media_id BIGINT UNSIGNED NOT NULL,
    rep_user_id BIGINT UNSIGNED NOT NULL,
    interview_type ENUM('in_person','phone','online','written') NOT NULL DEFAULT 'in_person',
    subject VARCHAR(220) NOT NULL,
    questions TEXT NULL,
    preferred_label VARCHAR(160) NULL DEFAULT NULL,
    status ENUM('pending','approved','scheduled','rejected','published') NOT NULL DEFAULT 'pending',
    appointment_label VARCHAR(200) NULL DEFAULT NULL,
    rep_note TEXT NULL,
    published_post_id BIGINT UNSIGNED NULL DEFAULT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    KEY idx_media_interviews_rep (rep_user_id, status),
    KEY idx_media_interviews_media (media_id),
    CONSTRAINT fk_media_interviews_media FOREIGN KEY (media_id) REFERENCES media_organizations(id) ON DELETE CASCADE,
    CONSTRAINT fk_media_interviews_rep FOREIGN KEY (rep_user_id) REFERENCES users(id) ON DELETE CASCADE,
    CONSTRAINT fk_media_interviews_post FOREIGN KEY (published_post_id) REFERENCES media_posts(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- ۷) آموزش مسئولان دفتر
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS office_trainings (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    title VARCHAR(220) NOT NULL,
    category VARCHAR(80) NOT NULL DEFAULT 'عمومی',
    summary VARCHAR(400) NULL,
    content TEXT NULL,
    duration_min INT UNSIGNED NOT NULL DEFAULT 15,
    author_user_id BIGINT UNSIGNED NULL DEFAULT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    KEY idx_office_trainings_cat (category),
    CONSTRAINT fk_office_trainings_author FOREIGN KEY (author_user_id) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS office_training_progress (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    training_id BIGINT UNSIGNED NOT NULL,
    user_id BIGINT UNSIGNED NOT NULL,
    completed_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uq_office_training_progress (training_id, user_id),
    CONSTRAINT fk_office_tp_training FOREIGN KEY (training_id) REFERENCES office_trainings(id) ON DELETE CASCADE,
    CONSTRAINT fk_office_tp_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- ۸) کش تاریخچه/سرگذشت قوانین (هوش مصنوعی)
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS law_history_cache (
    law_id BIGINT UNSIGNED NOT NULL PRIMARY KEY,
    summary TEXT NULL,
    timeline JSON NULL,
    generated_at DATETIME NOT NULL,
    CONSTRAINT fk_law_history_law FOREIGN KEY (law_id) REFERENCES laws(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
