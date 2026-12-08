USE parlink;

-- پیوند مسئول دفتر به نمایندهٔ بالادست
ALTER TABLE users
    ADD COLUMN supervisor_user_id INT UNSIGNED NULL DEFAULT NULL AFTER role;

ALTER TABLE users
    ADD KEY idx_users_supervisor (supervisor_user_id);
