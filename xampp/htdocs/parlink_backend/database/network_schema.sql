USE parlink;

CREATE TABLE IF NOT EXISTS network_rooms (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    province_id INT UNSIGNED NOT NULL,
    title VARCHAR(200) NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY uq_network_rooms_province (province_id),
    CONSTRAINT fk_network_rooms_province FOREIGN KEY (province_id) REFERENCES provinces(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS suggestions (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    author_id BIGINT UNSIGNED NOT NULL,
    suggestion_type VARCHAR(64) NOT NULL,
    location_scope VARCHAR(32) NOT NULL DEFAULT 'city',
    title VARCHAR(300) NOT NULL,
    description TEXT NOT NULL,
    publish_to_people_network TINYINT(1) NOT NULL DEFAULT 0,
    status VARCHAR(32) NOT NULL DEFAULT 'pending',
    support_count INT UNSIGNED NOT NULL DEFAULT 0,
    not_useful_count INT UNSIGNED NOT NULL DEFAULT 0,
    related_domains JSON NULL,
    city_id BIGINT UNSIGNED NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    KEY idx_suggestions_author (author_id),
    CONSTRAINT fk_suggestions_author FOREIGN KEY (author_id) REFERENCES users(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS network_messages (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    room_id BIGINT UNSIGNED NOT NULL,
    author_id BIGINT UNSIGNED NOT NULL,
    type ENUM('text','image','poll','suggestion') NOT NULL DEFAULT 'text',
    body TEXT NULL,
    image_url VARCHAR(500) NULL,
    reply_to_id BIGINT UNSIGNED NULL,
    suggestion_id BIGINT UNSIGNED NULL,
    poll_id BIGINT UNSIGNED NULL,
    deleted_at DATETIME NULL DEFAULT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    KEY idx_network_messages_room_id (room_id, id),
    KEY idx_network_messages_author (author_id),
    CONSTRAINT fk_network_messages_room FOREIGN KEY (room_id) REFERENCES network_rooms(id),
    CONSTRAINT fk_network_messages_author FOREIGN KEY (author_id) REFERENCES users(id),
    CONSTRAINT fk_network_messages_reply FOREIGN KEY (reply_to_id) REFERENCES network_messages(id) ON DELETE SET NULL,
    CONSTRAINT fk_network_messages_suggestion FOREIGN KEY (suggestion_id) REFERENCES suggestions(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS network_message_reactions (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    message_id BIGINT UNSIGNED NOT NULL,
    user_id BIGINT UNSIGNED NOT NULL,
    value ENUM('like','dislike') NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY uq_network_reaction_user (message_id, user_id),
    CONSTRAINT fk_network_reactions_message FOREIGN KEY (message_id) REFERENCES network_messages(id) ON DELETE CASCADE,
    CONSTRAINT fk_network_reactions_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS network_polls (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    question VARCHAR(500) NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS network_poll_options (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    poll_id BIGINT UNSIGNED NOT NULL,
    label VARCHAR(300) NOT NULL,
    sort_order TINYINT UNSIGNED NOT NULL DEFAULT 0,
    CONSTRAINT fk_network_poll_options_poll FOREIGN KEY (poll_id) REFERENCES network_polls(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS network_poll_votes (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    poll_id BIGINT UNSIGNED NOT NULL,
    option_id BIGINT UNSIGNED NOT NULL,
    user_id BIGINT UNSIGNED NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uq_network_poll_vote_user (poll_id, user_id),
    CONSTRAINT fk_network_poll_votes_poll FOREIGN KEY (poll_id) REFERENCES network_polls(id) ON DELETE CASCADE,
    CONSTRAINT fk_network_poll_votes_option FOREIGN KEY (option_id) REFERENCES network_poll_options(id) ON DELETE CASCADE,
    CONSTRAINT fk_network_poll_votes_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

ALTER TABLE network_messages
    ADD CONSTRAINT fk_network_messages_poll
    FOREIGN KEY (poll_id) REFERENCES network_polls(id) ON DELETE SET NULL;
