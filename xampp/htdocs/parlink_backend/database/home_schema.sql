USE parlink;

CREATE TABLE IF NOT EXISTS home_quick_access (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    item_key VARCHAR(40) NOT NULL,
    title VARCHAR(120) NOT NULL,
    subtitle VARCHAR(200) NOT NULL DEFAULT '',
    icon VARCHAR(40) NOT NULL DEFAULT 'apps',
    route VARCHAR(120) NOT NULL DEFAULT '',
    sort_order INT NOT NULL DEFAULT 0,
    is_active TINYINT(1) NOT NULL DEFAULT 1,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uq_home_quick_access_key (item_key)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS home_banners (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    title VARCHAR(160) NOT NULL,
    description VARCHAR(400) NOT NULL DEFAULT '',
    cta_text VARCHAR(80) NOT NULL DEFAULT 'مشاهده',
    icon VARCHAR(40) NOT NULL DEFAULT 'campaign',
    link_route VARCHAR(120) NOT NULL DEFAULT '',
    sort_order INT NOT NULL DEFAULT 0,
    is_active TINYINT(1) NOT NULL DEFAULT 1,
    starts_at DATETIME NULL DEFAULT NULL,
    ends_at DATETIME NULL DEFAULT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS civic_updates (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    update_type ENUM('session','law','rep_activity','hot_suggestion') NOT NULL,
    title VARCHAR(200) NOT NULL,
    description TEXT NOT NULL,
    action_text VARCHAR(80) NOT NULL DEFAULT 'مشاهده',
    source ENUM('manual','rss','app') NOT NULL DEFAULT 'manual',
    external_url VARCHAR(500) NULL DEFAULT NULL,
    city_id BIGINT UNSIGNED NULL DEFAULT NULL,
    electoral_district VARCHAR(160) NULL DEFAULT NULL,
    published_at DATETIME NOT NULL,
    is_active TINYINT(1) NOT NULL DEFAULT 1,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    KEY idx_civic_updates_published (published_at),
    KEY idx_civic_updates_city (city_id),
    CONSTRAINT fk_civic_updates_city FOREIGN KEY (city_id) REFERENCES cities(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS user_feed_preferences (
    user_id BIGINT UNSIGNED NOT NULL PRIMARY KEY,
    show_sessions TINYINT(1) NOT NULL DEFAULT 1,
    show_laws TINYINT(1) NOT NULL DEFAULT 1,
    show_rep_activity TINYINT(1) NOT NULL DEFAULT 1,
    show_hot_suggestions TINYINT(1) NOT NULL DEFAULT 1,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT fk_feed_prefs_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO home_quick_access (item_key, title, subtitle, icon, route, sort_order) VALUES
('my_representative', 'نماینده حوزه من', 'نماینده حوزه انتخابیه شما', 'person_search', 'my_representative', 1),
('laws', 'قوانین', 'مشاهده و بررسی قوانین', 'description', 'laws', 2),
('representatives', 'نمایندگان', 'نمایندگان مجلس را بشناسید', 'groups', 'representatives', 3),
('suggestion', 'یه پیشنهاد', 'در فرآیند قانون‌گذاری مشارکت کنید', 'draw', 'suggestions/create', 4),
('parliament', 'مجلس', 'فعالیت‌ها و جلسات مجلس', 'account_balance', 'parliament', 5),
('law_game', 'بازی قوانین', 'هر روز یک قانون جدید یاد بگیرید', 'sports_esports', 'law_game', 6),
('people_network', 'شبکه افراد', 'تعامل و گفتگو با شهروندان', 'people', 'people_network', 7),
('commissions', 'کمیسیون‌ها', 'کمیسیون‌های تخصصی مجلس', 'groups_2', 'commissions', 8),
('virtual_session', 'جلسه مجازی', 'شرکت در جلسات مجازی', 'videocam', 'virtual_session', 9)
ON DUPLICATE KEY UPDATE
    title = VALUES(title),
    subtitle = VALUES(subtitle),
    icon = VALUES(icon),
    route = VALUES(route),
    sort_order = VALUES(sort_order);

INSERT INTO home_banners (title, description, cta_text, icon, link_route, sort_order) VALUES
('پیشنهاد قانون', 'ایده‌ای برای بهبود قوانین دارید؟', 'مشاهده پیشنهادها', 'edit_document', 'suggestions/create', 1),
('قانون را بهتر بشناسید', 'قوانین و طرح‌های جدید را ساده و شفاف دنبال کنید.', 'مشاهده قوانین', 'gavel', 'laws', 2),
('نماینده خود را بشناسید', 'فعالیت‌های نمایندگان را دنبال کنید و با آن‌ها در ارتباط باشید.', 'مشاهده نمایندگان', 'account_balance', 'my_representative', 3)
ON DUPLICATE KEY UPDATE title = VALUES(title);

INSERT INTO civic_updates (update_type, title, description, action_text, source, city_id, electoral_district, published_at) VALUES
('session', 'جلسه علنی امروز', 'مجلس در حال برگزاری جلسه علنی است.', 'مشاهده', 'manual', NULL, NULL, NOW()),
('law', 'قانون جدید', 'آخرین قوانین و مصوبات را بررسی کنید.', 'مطالعه', 'manual', NULL, NULL, DATE_SUB(NOW(), INTERVAL 1 HOUR)),
('rep_activity', 'فعالیت نمایندگان', 'آخرین فعالیت‌های نمایندگان را دنبال کنید.', 'مشاهده', 'manual', NULL, NULL, DATE_SUB(NOW(), INTERVAL 3 HOUR)),
('hot_suggestion', 'پیشنهاد داغ: شفافیت بودجه', 'پیشنهاد جدیدی در حوزه شفافیت بودجه مطرح شده است.', 'مشاهده', 'app', NULL, NULL, DATE_SUB(NOW(), INTERVAL 5 HOUR)),
('session', 'جلسه کمیسیون در حوزه شما', 'جلسه کمیسیون مرتبط با حوزه انتخابیه شما برگزار می‌شود.', 'جزئیات', 'manual', NULL, 'اراک، کمیجان و فراهان', DATE_SUB(NOW(), INTERVAL 2 HOUR));
