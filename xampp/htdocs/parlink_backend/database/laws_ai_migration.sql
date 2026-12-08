USE parlink;

ALTER TABLE laws
    ADD COLUMN body_text_raw LONGTEXT NULL AFTER body_text;

ALTER TABLE laws
    ADD COLUMN text_rewritten_at DATETIME NULL DEFAULT NULL AFTER body_text_raw;

ALTER TABLE laws
    ADD COLUMN title_raw VARCHAR(500) NULL DEFAULT NULL AFTER title;

UPDATE laws
SET title_raw = title
WHERE title_raw IS NULL OR TRIM(title_raw) = '';
