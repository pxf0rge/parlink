-- Migrate cities to official Iran provinces/cities dataset (sajaddp/list-of-cities-in-Iran).
-- Run once, then: php tools/import_iran_cities.php

USE parlink;

SET FOREIGN_KEY_CHECKS = 0;

ALTER TABLE civic_updates DROP FOREIGN KEY fk_civic_updates_city;
ALTER TABLE users DROP FOREIGN KEY fk_users_city;

UPDATE users SET city_id = NULL;
UPDATE civic_updates SET city_id = NULL;

DROP TABLE IF EXISTS cities;
DROP TABLE IF EXISTS provinces;

CREATE TABLE provinces (
    id INT UNSIGNED NOT NULL PRIMARY KEY,
    name VARCHAR(120) NOT NULL,
    slug VARCHAR(160) NOT NULL,
    tel_prefix VARCHAR(16) NULL,
    is_active TINYINT(1) NOT NULL DEFAULT 1,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uq_provinces_name (name),
    UNIQUE KEY uq_provinces_slug (slug)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE cities (
    id BIGINT UNSIGNED NOT NULL PRIMARY KEY,
    province_id INT UNSIGNED NOT NULL,
    name VARCHAR(120) NOT NULL,
    slug VARCHAR(160) NOT NULL,
    county_id BIGINT UNSIGNED NULL,
    electoral_district VARCHAR(160) NULL,
    is_active TINYINT(1) NOT NULL DEFAULT 1,
    sort_order INT NOT NULL DEFAULT 0,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    KEY idx_cities_province (province_id),
    KEY idx_cities_name (name),
    UNIQUE KEY uq_cities_province_name (province_id, name),
    CONSTRAINT fk_cities_province FOREIGN KEY (province_id) REFERENCES provinces(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

ALTER TABLE users
    MODIFY city_id BIGINT UNSIGNED NULL;

ALTER TABLE civic_updates
    MODIFY city_id BIGINT UNSIGNED NULL DEFAULT NULL;

ALTER TABLE users
    ADD CONSTRAINT fk_users_city FOREIGN KEY (city_id) REFERENCES cities(id);

ALTER TABLE civic_updates
    ADD CONSTRAINT fk_civic_updates_city FOREIGN KEY (city_id) REFERENCES cities(id);

SET FOREIGN_KEY_CHECKS = 1;
