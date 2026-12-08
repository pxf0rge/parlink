-- Parlink Meetings Schema (شهروند ↔ دفتر نماینده)
-- روش‌ها: حضوری (in_person)، تلفنی (phone)، برخط (online)
-- وضعیت‌ها: در انتظار بررسی (pending)، منتظر تأیید کاربر (awaiting_user)، قطعی/تأییدشده (confirmed)، لغوشده (cancelled)، انجام‌شده (completed)

CREATE TABLE IF NOT EXISTS `meetings` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `request_number` VARCHAR(32) NOT NULL,
    `citizen_user_id` INT NOT NULL,
    `rep_user_id` INT NOT NULL,
    `staff_user_id` INT NULL,
    `method` ENUM('in_person', 'phone', 'online') NOT NULL DEFAULT 'in_person',
    `subject` VARCHAR(255) NOT NULL,
    `note` TEXT NULL,
    `attachment_url` VARCHAR(500) NULL,
    `status` ENUM('pending', 'awaiting_user', 'confirmed', 'cancelled', 'completed') NOT NULL DEFAULT 'pending',
    `meeting_day` VARCHAR(128) NULL,
    `meeting_slot` VARCHAR(64) NULL,
    `offered_day` VARCHAR(128) NULL,
    `offered_slot` VARCHAR(64) NULL,
    `deadline_at` VARCHAR(128) NULL,
    `coordinator_name` VARCHAR(128) NULL,
    `coordinator_phone` VARCHAR(64) NULL,
    `location_address` TEXT NULL,
    `online_lobby_room` VARCHAR(128) NULL,
    `cancel_reason` TEXT NULL,
    `reschedule_reason` TEXT NULL,
    `reminder_enabled` TINYINT(1) NOT NULL DEFAULT 1,
    `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX `idx_meetings_citizen` (`citizen_user_id`),
    INDEX `idx_meetings_rep` (`rep_user_id`),
    INDEX `idx_meetings_status` (`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `meeting_logs` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `meeting_id` INT NOT NULL,
    `actor_user_id` INT NOT NULL,
    `action` VARCHAR(64) NOT NULL,
    `description` TEXT NULL,
    `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    INDEX `idx_meeting_logs_meeting` (`meeting_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
