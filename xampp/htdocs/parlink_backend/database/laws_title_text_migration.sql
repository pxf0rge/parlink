-- Prevent truncation on long official Majlis / Diwan law titles
ALTER TABLE laws
  MODIFY COLUMN title TEXT NOT NULL,
  MODIFY COLUMN title_raw TEXT NULL;
