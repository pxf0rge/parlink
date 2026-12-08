-- پشتیبانی از ارسال فایل و تصویر در گفتگوی دفتر نماینده
ALTER TABLE office_chat_messages
    ADD COLUMN attachment_url VARCHAR(512) NULL DEFAULT NULL AFTER body,
    ADD COLUMN attachment_name VARCHAR(255) NULL DEFAULT NULL AFTER attachment_url,
    ADD COLUMN attachment_mime VARCHAR(120) NULL DEFAULT NULL AFTER attachment_name,
    ADD COLUMN attachment_size INT UNSIGNED NULL DEFAULT NULL AFTER attachment_mime;
