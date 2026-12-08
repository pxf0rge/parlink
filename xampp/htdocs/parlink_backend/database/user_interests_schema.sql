-- علاقه‌مندی‌های مدنی شهروند + حوزه انتخابیه از روی شهر پروفایل

ALTER TABLE user_feed_preferences
    ADD COLUMN IF NOT EXISTS interest_topics_json JSON NULL AFTER show_hot_suggestions;

-- MySQL قدیمی‌تر IF NOT EXISTS برای ADD COLUMN ندارد؛ migrate اسکریپت آن را هندل می‌کند.
