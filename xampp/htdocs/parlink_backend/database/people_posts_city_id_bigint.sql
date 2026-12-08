-- Fix city_id overflow for 13-digit Iranian Amar city/bakhsh codes
ALTER TABLE people_posts MODIFY COLUMN city_id BIGINT UNSIGNED NULL;
