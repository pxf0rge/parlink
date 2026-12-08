-- Migration: AI Performance Reports & News Monitoring
-- Database: parlink

CREATE TABLE IF NOT EXISTS `rep_ai_performance_reports` (
  `id` INT AUTO_INCREMENT PRIMARY KEY,
  `rep_user_id` INT NOT NULL,
  `period_type` VARCHAR(30) NOT NULL DEFAULT 'last_30_days',
  `start_date` DATE NOT NULL,
  `end_date` DATE NOT NULL,
  `kpi_metrics` JSON NULL,
  `ai_summary` LONGTEXT NOT NULL,
  `strengths` JSON NULL,
  `improvement_areas` JSON NULL,
  `actionable_recommendations` JSON NULL,
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX `idx_rep_ai_reports_user` (`rep_user_id`),
  INDEX `idx_rep_ai_reports_date` (`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `rep_news_preferences` (
  `id` INT AUTO_INCREMENT PRIMARY KEY,
  `rep_user_id` INT NOT NULL UNIQUE,
  `commission` VARCHAR(150) NULL,
  `keywords` JSON NULL,
  `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `rep_specialized_news` (
  `id` INT AUTO_INCREMENT PRIMARY KEY,
  `domain_key` VARCHAR(60) NOT NULL DEFAULT 'general',
  `title` VARCHAR(255) NOT NULL,
  `summary` TEXT NOT NULL,
  `ai_bullet_points` JSON NULL,
  `source_name` VARCHAR(100) NOT NULL DEFAULT 'خبرگزاری خانه ملت',
  `source_url` VARCHAR(500) NULL,
  `published_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX `idx_news_domain` (`domain_key`),
  INDEX `idx_news_published` (`published_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `rep_pinned_news` (
  `id` INT AUTO_INCREMENT PRIMARY KEY,
  `rep_user_id` INT NOT NULL,
  `news_id` INT NOT NULL,
  `pinned_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY `uk_rep_news` (`rep_user_id`, `news_id`),
  INDEX `idx_pinned_rep` (`rep_user_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Initial Specialized News Seed for Parliamentary Domains
INSERT INTO `rep_specialized_news` (`domain_key`, `title`, `summary`, `ai_bullet_points`, `source_name`, `published_at`)
SELECT 'economy', 'تصویب کلیات لایحه ساماندهی بازار مسکن و اجاره‌بها در صحن مجلس',
       'نمایندگان مجلس شورای اسلامی با اکثریت آرا کلیات لایحه ساماندهی بازار مسکن، تسهیلات ساخت و نظارت بر مشاوران املاک را تصویب کردند.',
       JSON_ARRAY('سقف تسهیلات ساخت مسکن شهری افزایش یافت', 'سامانه ثبت معاملات املاک برای کنترل مالیات بر خانه‌های خالی یکپارچه شد', 'اولویت اعطای زمین به خانواده‌های دارای سه فرزند و بیشتر'),
       'خبرگزاری خانه ملت', NOW() - INTERVAL 2 HOUR
WHERE NOT EXISTS (SELECT 1 FROM `rep_specialized_news` WHERE `title` LIKE '%ساماندهی بازار مسکن%');

INSERT INTO `rep_specialized_news` (`domain_key`, `title`, `summary`, `ai_bullet_points`, `source_name`, `published_at`)
SELECT 'infrastructure', 'بررسی اعتبارات طرح‌های آبرسانی و زیرساخت‌های جاده‌ای مناطق محروم در کمیسیون عمران',
       'در نشست امروز کمیسیون عمران مجلس با حضور وزیر نیرو، آخرین وضعیت پروژه‌های جهاد آبرسانی روستایی و توسعه راه‌های روستایی بررسی شد.',
       JSON_ARRAY('تخصیص اعتبار ۱۰ همتی برای آبرسانی به ۳ هزار روستای دارای تنش آبی', 'تأکید نمایندگان بر اولویت تکمیل پروژه‌های نیمه‌تمام بالای ۷۰ درصد'),
       'ایسنا', NOW() - INTERVAL 5 HOUR
WHERE NOT EXISTS (SELECT 1 FROM `rep_specialized_news` WHERE `title` LIKE '%طرح‌های آبرسانی%');

INSERT INTO `rep_specialized_news` (`domain_key`, `title`, `summary`, `ai_bullet_points`, `source_name`, `published_at`)
SELECT 'energy', 'پیگیری مطالبات کشاورزان در زمینه تأمین برق چاه‌های کشاورزی و سوخت ادوات',
       'کمیسیون کشاورزی و انرژی مجلس در مصوبه‌ای مشترک، وزارت نیرو و نفت را مکلف به تضمین سهمیه سوخت تراکتورها و رفع خاموشی چاه‌های آب در فصول کشت نمودند.',
       JSON_ARRAY('رفع قطعی برق چاه‌های کشاورزی در ساعات اوج مصرف با نصب پنل‌های خورشیدی', 'شارژ سهمیه گازوئیل ادوات کشاورزی بدون نیاز به مراجعه حضوری'),
       'تسنیم', NOW() - INTERVAL 1 DAY
WHERE NOT EXISTS (SELECT 1 FROM `rep_specialized_news` WHERE `title` LIKE '%تأمین برق چاه‌های کشاورزی%');

INSERT INTO `rep_specialized_news` (`domain_key`, `title`, `summary`, `ai_bullet_points`, `source_name`, `published_at`)
SELECT 'health', 'گزارش نظارتی اجرای قانون تعرفه‌گذاری خدمات پرستاری و تأمین داروی بیماران خاص',
       'کمیسیون بهداشت و درمان مجلس گزارش نظارتی خود پیرامون نحوه تخصیص اعتبارات بیمه‌ای و رفع کمبودهای دارویی فصلی را به هیئت رئیسه ارائه داد.',
       JSON_ARRAY('پرداخت معوقات کارانه کادر درمان تا پایان ماه', 'تخصیص ارز ترجیحی به مواد اولیه اقلام دارویی پرمصرف'),
       'خبرگزاری خانه ملت', NOW() - INTERVAL 2 DAY
WHERE NOT EXISTS (SELECT 1 FROM `rep_specialized_news` WHERE `title` LIKE '%تعرفه‌گذاری خدمات پرستاری%');
