-- قابلیت سین شدن پیام‌های گفتگو با دفتر نماینده (صندوق مردم)
ALTER TABLE office_chat_messages
    ADD COLUMN seen_at TIMESTAMP NULL DEFAULT NULL AFTER body,
    ADD KEY idx_office_chat_seen (representative_user_id, citizen_user_id, seen_at);
