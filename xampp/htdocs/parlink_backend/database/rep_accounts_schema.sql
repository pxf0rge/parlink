USE parlink;

-- حساب ورود نمایندگان / مسئول دفتر: نام کاربری + رمز عبور
ALTER TABLE users
    ADD COLUMN username VARCHAR(64) NULL DEFAULT NULL AFTER phone_number,
    ADD COLUMN password_hash VARCHAR(255) NULL DEFAULT NULL AFTER username;

ALTER TABLE users
    ADD UNIQUE KEY uq_users_username (username);
