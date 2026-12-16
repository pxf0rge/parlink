-- =========================================================================
-- Parlink Sharaf (شبکه راهبردی فرهیختگان) - Production Database Schema
-- Standard: UTF8MB4, Strict Foreign Keys, Normalized Architecture
-- =========================================================================

-- 1. Roles Definition Table
CREATE TABLE IF NOT EXISTS `sharaf_roles` (
    `id` VARCHAR(32) NOT NULL PRIMARY KEY, -- 'academia', 'innovation', 'expert', 'ngo', 'student', 'school', 'media'
    `title_fa` VARCHAR(128) NOT NULL,
    `sub_title_fa` VARCHAR(255) NOT NULL,
    `lead_fa` VARCHAR(255) NOT NULL,
    `desc_fa` TEXT NOT NULL,
    `cta_fa` VARCHAR(128) NOT NULL,
    `default_kind` VARCHAR(64) NOT NULL,
    `icon` VARCHAR(64) NOT NULL,
    `is_active` TINYINT(1) NOT NULL DEFAULT 1,
    `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 2. Specialist User Profiles Table
CREATE TABLE IF NOT EXISTS `sharaf_users` (
    `id` BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    `user_id` BIGINT UNSIGNED NULL,
    `phone` VARCHAR(20) NOT NULL UNIQUE,
    `role_id` VARCHAR(32) NOT NULL,
    `full_name` VARCHAR(150) NOT NULL,
    `organization` VARCHAR(200) NOT NULL,
    `job_title` VARCHAR(150) NOT NULL,
    `focus_area` VARCHAR(255) NOT NULL,
    `headline` VARCHAR(255) NULL,
    `bio` TEXT NULL,
    `location` VARCHAR(100) NULL,
    `impact_score` INT UNSIGNED NOT NULL DEFAULT 0,
    `is_active` TINYINT(1) NOT NULL DEFAULT 1,
    `is_coordinator` TINYINT(1) NOT NULL DEFAULT 0,
    `is_available_for_collaboration` TINYINT(1) NOT NULL DEFAULT 1,
    `privacy_settings` JSON NULL,
    `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT `fk_sharaf_users_role` FOREIGN KEY (`role_id`) REFERENCES `sharaf_roles` (`id`) ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 3. Strategic Parliamentary Issues Table
CREATE TABLE IF NOT EXISTS `sharaf_issues` (
    `id` VARCHAR(64) NOT NULL PRIMARY KEY,
    `title_fa` VARCHAR(200) NOT NULL,
    `subtitle_fa` VARCHAR(255) NOT NULL,
    `summary_fa` TEXT NULL,
    `commission_name` VARCHAR(150) NOT NULL,
    `description_fa` TEXT NOT NULL,
    `expected_output_fa` VARCHAR(255) NULL,
    `owner_name_fa` VARCHAR(150) NULL,
    `visibility_note_fa` VARCHAR(255) NULL,
    `timeframe_fa` VARCHAR(120) NULL,
    `skills_json` JSON NULL,
    `role_reasons_json` JSON NULL,
    `priority_level` ENUM('urgent', 'high', 'normal') NOT NULL DEFAULT 'high',
    `icon` VARCHAR(64) NOT NULL DEFAULT 'target',
    `is_active` TINYINT(1) NOT NULL DEFAULT 1,
    `sort_order` INT NOT NULL DEFAULT 100,
    `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 4. Workgroups Table
CREATE TABLE IF NOT EXISTS `sharaf_workgroups` (
    `id` BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    `issue_id` VARCHAR(64) NOT NULL,
    `name_fa` VARCHAR(200) NOT NULL,
    `lead_name` VARCHAR(150) NOT NULL,
    `lead_user_id` BIGINT UNSIGNED NULL,
    `target_role` VARCHAR(32) NULL,
    `status` ENUM('active', 'archived') NOT NULL DEFAULT 'active',
    `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX `idx_sharaf_wg_lead` (`lead_user_id`),
    CONSTRAINT `fk_sharaf_wg_issue` FOREIGN KEY (`issue_id`) REFERENCES `sharaf_issues` (`id`) ON DELETE CASCADE,
    CONSTRAINT `fk_sharaf_wg_lead` FOREIGN KEY (`lead_user_id`) REFERENCES `sharaf_users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 5. Formal Invitations Table
CREATE TABLE IF NOT EXISTS `sharaf_invitations` (
    `id` BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    `issue_id` VARCHAR(64) NOT NULL,
    `target_role_id` VARCHAR(32) NOT NULL,
    `title_fa` VARCHAR(255) NOT NULL,
    `task_description_fa` TEXT NOT NULL,
    `required_skills` VARCHAR(255) NOT NULL,
    `status` ENUM('open', 'closed') NOT NULL DEFAULT 'open',
    `expires_at` DATETIME NULL,
    `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT `fk_sharaf_inv_issue` FOREIGN KEY (`issue_id`) REFERENCES `sharaf_issues` (`id`) ON DELETE CASCADE,
    CONSTRAINT `fk_sharaf_inv_role` FOREIGN KEY (`target_role_id`) REFERENCES `sharaf_roles` (`id`) ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 6. User Collaborations (Join status per issue)
CREATE TABLE IF NOT EXISTS `sharaf_collaborations` (
    `id` BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    `user_id` BIGINT UNSIGNED NOT NULL,
    `issue_id` VARCHAR(64) NOT NULL,
    `invitation_id` BIGINT UNSIGNED NULL,
    `join_status` ENUM('none', 'pending', 'accepted', 'declined') NOT NULL DEFAULT 'none',
    `claimed_task` TINYINT(1) NOT NULL DEFAULT 0,
    `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY `uk_sharaf_user_issue` (`user_id`, `issue_id`),
    CONSTRAINT `fk_sharaf_collab_user` FOREIGN KEY (`user_id`) REFERENCES `sharaf_users` (`id`) ON DELETE CASCADE,
    CONSTRAINT `fk_sharaf_collab_issue` FOREIGN KEY (`issue_id`) REFERENCES `sharaf_issues` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 7. Contribution Records Table (Proposals, Reports, Notes)
CREATE TABLE IF NOT EXISTS `sharaf_records` (
    `id` VARCHAR(64) NOT NULL PRIMARY KEY,
    `user_id` BIGINT UNSIGNED NOT NULL,
    `issue_id` VARCHAR(64) NOT NULL,
    `kind` VARCHAR(64) NOT NULL,
    `title` VARCHAR(255) NOT NULL,
    `version` INT UNSIGNED NOT NULL DEFAULT 1,
    `status` ENUM('draft', 'submitted', 'reviewing', 'revise_requested', 'approved', 'packet_ready', 'archived') NOT NULL DEFAULT 'submitted',
    `visibility` ENUM('group_only', 'public_summary', 'parliament_only') NOT NULL DEFAULT 'group_only',
    `fields_data` JSON NOT NULL,
    `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX `idx_sharaf_rec_user` (`user_id`),
    INDEX `idx_sharaf_rec_issue` (`issue_id`),
    INDEX `idx_sharaf_rec_status` (`status`),
    CONSTRAINT `fk_sharaf_rec_user` FOREIGN KEY (`user_id`) REFERENCES `sharaf_users` (`id`) ON DELETE CASCADE,
    CONSTRAINT `fk_sharaf_rec_issue` FOREIGN KEY (`issue_id`) REFERENCES `sharaf_issues` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 8. Record Version History Table
CREATE TABLE IF NOT EXISTS `sharaf_record_versions` (
    `id` BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    `record_id` VARCHAR(64) NOT NULL,
    `version_number` INT UNSIGNED NOT NULL,
    `title` VARCHAR(255) NOT NULL,
    `fields_data` JSON NOT NULL,
    `change_summary` VARCHAR(255) NULL,
    `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    INDEX `idx_rec_ver` (`record_id`, `version_number`),
    CONSTRAINT `fk_sharaf_ver_rec` FOREIGN KEY (`record_id`) REFERENCES `sharaf_records` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 9. Review & Feedback Table
CREATE TABLE IF NOT EXISTS `sharaf_feedbacks` (
    `id` BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    `record_id` VARCHAR(64) NOT NULL,
    `author_user_id` BIGINT UNSIGNED NULL,
    `reviewer_role` VARCHAR(64) NOT NULL,
    `decision` ENUM('revision_requested', 'approved', 'comment') NOT NULL,
    `feedback_text` TEXT NOT NULL,
    `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    INDEX `idx_fb_rec` (`record_id`),
    CONSTRAINT `fk_sharaf_fb_rec` FOREIGN KEY (`record_id`) REFERENCES `sharaf_records` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 10. Badges Table
CREATE TABLE IF NOT EXISTS `sharaf_badges` (
    `id` VARCHAR(64) NOT NULL PRIMARY KEY,
    `title_fa` VARCHAR(150) NOT NULL,
    `description_fa` TEXT NOT NULL,
    `icon` VARCHAR(64) NOT NULL,
    `points` INT UNSIGNED NOT NULL DEFAULT 20,
    `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 11. User Badges Table
CREATE TABLE IF NOT EXISTS `sharaf_user_badges` (
    `id` BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    `user_id` BIGINT UNSIGNED NOT NULL,
    `badge_id` VARCHAR(64) NOT NULL,
    `awarded_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY `uk_user_badge` (`user_id`, `badge_id`),
    CONSTRAINT `fk_sharaf_ub_user` FOREIGN KEY (`user_id`) REFERENCES `sharaf_users` (`id`) ON DELETE CASCADE,
    CONSTRAINT `fk_sharaf_ub_badge` FOREIGN KEY (`badge_id`) REFERENCES `sharaf_badges` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 12. Parliament Packets Table
CREATE TABLE IF NOT EXISTS `sharaf_parliament_packets` (
    `id` VARCHAR(64) NOT NULL PRIMARY KEY,
    `issue_id` VARCHAR(64) NOT NULL,
    `title_fa` VARCHAR(255) NOT NULL,
    `summary_fa` TEXT NOT NULL,
    `packet_ref` VARCHAR(64) NOT NULL UNIQUE,
    `status` ENUM('prepared', 'submitted_to_commission', 'question_received', 'reviewed_by_mp', 'incorporated') NOT NULL DEFAULT 'prepared',
    `included_record_ids` JSON NOT NULL,
    `mp_question_text` TEXT NULL,
    `mp_feedback_text` TEXT NULL,
    `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT `fk_sharaf_pkt_issue` FOREIGN KEY (`issue_id`) REFERENCES `sharaf_issues` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 13. Portfolio Works Table
CREATE TABLE IF NOT EXISTS `sharaf_portfolio_works` (
    `id` BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    `user_id` BIGINT UNSIGNED NOT NULL,
    `title` VARCHAR(255) NOT NULL,
    `work_type` VARCHAR(100) NOT NULL,
    `summary` TEXT NOT NULL,
    `result` TEXT NOT NULL,
    `role_contribution` TEXT NOT NULL,
    `url` VARCHAR(500) NULL,
    `audience` ENUM('all', 'rep', 'peer', 'private') NOT NULL DEFAULT 'all',
    `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    INDEX `idx_pw_user` (`user_id`),
    CONSTRAINT `fk_sharaf_pw_user` FOREIGN KEY (`user_id`) REFERENCES `sharaf_users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 14. Professional Posts Table
CREATE TABLE IF NOT EXISTS `sharaf_posts` (
    `id` BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    `user_id` BIGINT UNSIGNED NOT NULL,
    `title` VARCHAR(255) NOT NULL,
    `body` TEXT NOT NULL,
    `format` VARCHAR(50) NOT NULL DEFAULT 'یادداشت',
    `audience` ENUM('all', 'rep', 'peer', 'private') NOT NULL DEFAULT 'all',
    `status` ENUM('draft', 'published', 'archived') NOT NULL DEFAULT 'published',
    `likes_count` INT UNSIGNED NOT NULL DEFAULT 0,
    `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    INDEX `idx_post_user` (`user_id`),
    CONSTRAINT `fk_sharaf_post_user` FOREIGN KEY (`user_id`) REFERENCES `sharaf_users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 15. AI Drafts Storage Table
CREATE TABLE IF NOT EXISTS `sharaf_ai_drafts` (
    `id` BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    `user_id` BIGINT UNSIGNED NOT NULL,
    `issue_id` VARCHAR(64) NOT NULL,
    `mode` INT NOT NULL DEFAULT 0,
    `topic` VARCHAR(255) NOT NULL,
    `prompt_text` TEXT NOT NULL,
    `generated_result` JSON NOT NULL,
    `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    INDEX `idx_aid_user` (`user_id`),
    CONSTRAINT `fk_sharaf_aid_user` FOREIGN KEY (`user_id`) REFERENCES `sharaf_users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 16. Student Tasks Catalog Table (فعالیت‌های دانشجویی واقعی متصل به مسائل مجلس)
CREATE TABLE IF NOT EXISTS `sharaf_student_tasks` (
    `id` BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    `issue_id` VARCHAR(64) NOT NULL,
    `target_role_id` VARCHAR(32) NOT NULL DEFAULT 'student',
    `badge_label_fa` VARCHAR(120) NOT NULL DEFAULT 'فعالیت مقدماتی · با بازخورد راهنما',
    `title_fa` VARCHAR(255) NOT NULL,
    `summary_fa` TEXT NOT NULL,
    `approaches_json` JSON NOT NULL,
    `expected_output_fa` TEXT NOT NULL,
    `mentor_name_fa` VARCHAR(150) NOT NULL,
    `form_kind` VARCHAR(64) NOT NULL DEFAULT 'assignment',
    `points_reward` INT UNSIGNED NOT NULL DEFAULT 10,
    `sort_order` INT NOT NULL DEFAULT 0,
    `is_active` TINYINT(1) NOT NULL DEFAULT 1,
    `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX `idx_st_active_order` (`is_active`, `sort_order`),
    CONSTRAINT `fk_sharaf_st_issue` FOREIGN KEY (`issue_id`) REFERENCES `sharaf_issues` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 17. Student Task Claims & Progress Table
CREATE TABLE IF NOT EXISTS `sharaf_student_task_claims` (
    `id` BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    `task_id` BIGINT UNSIGNED NOT NULL,
    `user_id` BIGINT UNSIGNED NOT NULL,
    `record_id` VARCHAR(64) NULL,
    `status` ENUM('claimed', 'submitted', 'reviewed') NOT NULL DEFAULT 'claimed',
    `points_awarded` TINYINT(1) NOT NULL DEFAULT 0,
    `claimed_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY `uk_student_task_user` (`task_id`, `user_id`),
    INDEX `idx_stc_user` (`user_id`),
    INDEX `idx_stc_record` (`record_id`),
    CONSTRAINT `fk_sharaf_stc_task` FOREIGN KEY (`task_id`) REFERENCES `sharaf_student_tasks` (`id`) ON DELETE CASCADE,
    CONSTRAINT `fk_sharaf_stc_user` FOREIGN KEY (`user_id`) REFERENCES `sharaf_users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 18. School Exploration Mission Observations Table
CREATE TABLE IF NOT EXISTS `sharaf_school_observations` (
    `id` VARCHAR(64) NOT NULL PRIMARY KEY,
    `issue_id` VARCHAR(64) NOT NULL,
    `title_fa` VARCHAR(255) NOT NULL,
    `description_fa` TEXT NOT NULL,
    `points_reward` INT UNSIGNED NOT NULL DEFAULT 10,
    `sort_order` INT NOT NULL DEFAULT 0,
    `is_active` TINYINT(1) NOT NULL DEFAULT 1,
    `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT `fk_sharaf_so_issue` FOREIGN KEY (`issue_id`) REFERENCES `sharaf_issues` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 19. Workgroup Collaboration Messages Table
CREATE TABLE IF NOT EXISTS `sharaf_workspace_messages` (
    `id` BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    `issue_id` VARCHAR(64) NOT NULL,
    `user_id` BIGINT UNSIGNED NOT NULL,
    `author_name` VARCHAR(150) NOT NULL,
    `author_role` VARCHAR(100) NOT NULL,
    `message_text` TEXT NOT NULL,
    `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    INDEX `idx_wm_issue` (`issue_id`),
    CONSTRAINT `fk_sharaf_wm_issue` FOREIGN KEY (`issue_id`) REFERENCES `sharaf_issues` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 20. Presskit & Commission Briefings Table (پشتیبانی از تمام مسائل و پنل ادمین)
CREATE TABLE IF NOT EXISTS `sharaf_presskit_briefs` (
    `issue_id` VARCHAR(64) NOT NULL PRIMARY KEY,
    `background_summary` TEXT NULL,
    `verified_statistics_json` JSON NULL,
    `parliament_hearing_json` JSON NULL,
    `controversy_points_json` JSON NULL,
    `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT `fk_sharaf_pk_issue` FOREIGN KEY (`issue_id`) REFERENCES `sharaf_issues` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 21. Network Hearings & Events Table (نشست‌های تخصصی و جلسات استماع کمیسیون‌ها)
CREATE TABLE IF NOT EXISTS `sharaf_events` (
    `id` INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    `issue_id` VARCHAR(64) NULL,
    `target_role_id` VARCHAR(32) NULL,
    `badge_label_fa` VARCHAR(120) NOT NULL,
    `title_fa` VARCHAR(255) NOT NULL,
    `summary_fa` TEXT NULL,
    `schedule_label_fa` VARCHAR(160) NOT NULL,
    `location_fa` VARCHAR(160) NULL,
    `sort_order` INT NOT NULL DEFAULT 0,
    `is_active` TINYINT(1) NOT NULL DEFAULT 1,
    `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 22. User Quest Claims Table (جلوگیری از دریافت تکراری امتیاز مأموریت‌ها)
CREATE TABLE IF NOT EXISTS `sharaf_user_quests` (
    `id` BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    `user_id` BIGINT UNSIGNED NOT NULL,
    `quest_id` VARCHAR(64) NOT NULL,
    `points_awarded` INT UNSIGNED NOT NULL DEFAULT 0,
    `claimed_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY `uk_sharaf_user_quest` (`user_id`, `quest_id`),
    INDEX `idx_suq_user` (`user_id`),
    CONSTRAINT `fk_sharaf_suq_user` FOREIGN KEY (`user_id`) REFERENCES `sharaf_users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 23. Workgroup Members Table (عضویت مستقل در کارگروه و نقش تخصصی درون کارگروه)
CREATE TABLE IF NOT EXISTS `sharaf_workgroup_members` (
    `id` BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    `workgroup_id` BIGINT UNSIGNED NOT NULL,
    `user_id` BIGINT UNSIGNED NOT NULL,
    `active_user_id` BIGINT UNSIGNED GENERATED ALWAYS AS (CASE WHEN `status` = 'active' THEN `user_id` ELSE NULL END) VIRTUAL,
    `role` ENUM('lead', 'reviewer', 'member', 'observer') NOT NULL DEFAULT 'member',
    `active_lead_marker` TINYINT(1) GENERATED ALWAYS AS (CASE WHEN `status` = 'active' AND `role` = 'lead' THEN 1 ELSE NULL END) VIRTUAL,
    `status` ENUM('active', 'suspended', 'removed', 'left') NOT NULL DEFAULT 'active',
    `joined_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY `uk_sharaf_wg_active_member` (`workgroup_id`, `active_user_id`),
    UNIQUE KEY `uk_sharaf_wg_single_active_lead` (`workgroup_id`, `active_lead_marker`),
    INDEX `idx_wg_mem_wg` (`workgroup_id`),
    INDEX `idx_wg_mem_user` (`user_id`),
    INDEX `idx_wg_mem_status` (`workgroup_id`, `status`),
    CONSTRAINT `fk_sharaf_wgm_wg` FOREIGN KEY (`workgroup_id`) REFERENCES `sharaf_workgroups` (`id`) ON DELETE CASCADE,
    CONSTRAINT `fk_sharaf_wgm_user` FOREIGN KEY (`user_id`) REFERENCES `sharaf_users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 24. Workgroup Activity Log Table (تاریخچه رویدادها و تغییرات عضویت کارگروه)
CREATE TABLE IF NOT EXISTS `sharaf_workgroup_activity_log` (
    `id` BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    `workgroup_id` BIGINT UNSIGNED NOT NULL,
    `actor_user_id` BIGINT UNSIGNED NULL,
    `event_type` VARCHAR(64) NOT NULL,
    `target_user_id` BIGINT UNSIGNED NULL,
    `metadata_json` JSON NULL,
    `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    INDEX `idx_wg_act_wg_time` (`workgroup_id`, `created_at`),
    INDEX `idx_wg_act_actor` (`actor_user_id`),
    INDEX `idx_wg_act_target` (`target_user_id`),
    CONSTRAINT `fk_sharaf_wgal_wg` FOREIGN KEY (`workgroup_id`) REFERENCES `sharaf_workgroups` (`id`) ON DELETE CASCADE,
    CONSTRAINT `fk_sharaf_wgal_actor` FOREIGN KEY (`actor_user_id`) REFERENCES `sharaf_users` (`id`) ON DELETE SET NULL,
    CONSTRAINT `fk_sharaf_wgal_target` FOREIGN KEY (`target_user_id`) REFERENCES `sharaf_users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 25. Workgroup Membership Applications Table (درخواست‌های عضویت در کارگروه)
CREATE TABLE IF NOT EXISTS `sharaf_workgroup_applications` (
    `id` BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    `workgroup_id` BIGINT UNSIGNED NOT NULL,
    `user_id` BIGINT UNSIGNED NOT NULL,
    `message` TEXT NULL,
    `status` ENUM('pending', 'approved', 'rejected', 'cancelled') NOT NULL DEFAULT 'pending',
    `pending_user_id` BIGINT UNSIGNED GENERATED ALWAYS AS (CASE WHEN `status` = 'pending' THEN `user_id` ELSE NULL END) VIRTUAL,
    `reviewed_by` BIGINT UNSIGNED NULL,
    `reviewed_at` DATETIME NULL,
    `rejection_reason` VARCHAR(500) NULL,
    `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY `uk_sharaf_wg_pending_app` (`workgroup_id`, `pending_user_id`),
    INDEX `idx_wga_wg_status` (`workgroup_id`, `status`, `created_at`),
    INDEX `idx_wga_user` (`user_id`, `status`),
    CONSTRAINT `fk_sharaf_wga_wg` FOREIGN KEY (`workgroup_id`) REFERENCES `sharaf_workgroups` (`id`) ON DELETE CASCADE,
    CONSTRAINT `fk_sharaf_wga_user` FOREIGN KEY (`user_id`) REFERENCES `sharaf_users` (`id`) ON DELETE CASCADE,
    CONSTRAINT `fk_sharaf_wga_reviewer` FOREIGN KEY (`reviewed_by`) REFERENCES `sharaf_users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 26. Targeted Workgroup Invitations Table (دعوت‌نامه‌های هدفمند کاربرمحور کارگروه)
CREATE TABLE IF NOT EXISTS `sharaf_workgroup_invitations` (
    `id` BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    `workgroup_id` BIGINT UNSIGNED NOT NULL,
    `inviter_user_id` BIGINT UNSIGNED NOT NULL,
    `target_user_id` BIGINT UNSIGNED NOT NULL,
    `target_role` ENUM('member', 'reviewer', 'observer') NOT NULL DEFAULT 'member',
    `pending_target_user_id` BIGINT UNSIGNED GENERATED ALWAYS AS (CASE WHEN `status` = 'pending' THEN `target_user_id` ELSE NULL END) VIRTUAL,
    `message` TEXT NULL,
    `status` ENUM('pending', 'accepted', 'declined', 'expired', 'revoked') NOT NULL DEFAULT 'pending',
    `expires_at` DATETIME NOT NULL,
    `responded_at` DATETIME NULL,
    `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY `uk_sharaf_wg_pending_inv` (`workgroup_id`, `pending_target_user_id`),
    INDEX `idx_wgi_wg_status` (`workgroup_id`, `status`, `created_at`),
    INDEX `idx_wgi_target` (`target_user_id`, `status`, `expires_at`),
    INDEX `idx_wgi_inviter` (`inviter_user_id`),
    CONSTRAINT `fk_sharaf_wgi_wg` FOREIGN KEY (`workgroup_id`) REFERENCES `sharaf_workgroups` (`id`) ON DELETE CASCADE,
    CONSTRAINT `fk_sharaf_wgi_inviter` FOREIGN KEY (`inviter_user_id`) REFERENCES `sharaf_users` (`id`) ON DELETE CASCADE,
    CONSTRAINT `fk_sharaf_wgi_target` FOREIGN KEY (`target_user_id`) REFERENCES `sharaf_users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =========================================================================
-- Initial Reference Seeds (7 Roles, Issues, Core Badges)
-- =========================================================================

INSERT INTO `sharaf_roles` (`id`, `title_fa`, `sub_title_fa`, `lead_fa`, `desc_fa`, `cta_fa`, `default_kind`, `icon`) VALUES
('academia', 'اندیشه‌ورزان و دانشگاهیان', 'هیئت علمی، اندیشکده و پژوهشکده', 'پژوهش شما، بخشی از یک راه‌حل', 'پژوهشتان را معرفی کنید و یک فرصت مرتبط برای همکاری ببینید.', 'معرفی پژوهش من', 'research', 'research'),
('innovation', 'نوآوری و دانش‌بنیان', 'شرکت، مرکز نوآوری، شتاب‌دهنده و صندوق', 'راهکارتان را در مقیاس کوچک بیازمایید', 'برای یک مسئلهٔ مشخص، پیشنهاد اجرای آزمایشیِ قابل‌ارزیابی ثبت کنید.', 'پیشنهاد اجرای آزمایشی', 'pilot', 'bulb'),
('expert', 'خبرگان و متخصصان', 'مدیران باتجربه و نمایندگان ادوار', 'تجربه‌ای که به تصمیم بعدی کمک می‌کند', 'یک تجربهٔ اجرایی و درس آن را در اختیار گروه مرتبط بگذارید.', 'ثبت تجربهٔ کاربردی', 'lesson', 'brief'),
('ngo', 'انجمن‌ها، اصناف و سمن‌ها', 'تشکل‌های تخصصی، خیریه‌ها و فعالان مدنی', 'مشاهده‌های میدان را کنار هم بگذارید', 'به یک گزارش مشترک کمک کنید تا موضوع از چند زاویه روشن شود.', 'مشارکت در گزارش مشترک', 'field', 'users'),
('student', 'دانشجویان', 'همکاری‌های کوچک متناسب با رشته و مهارت', 'اولین همکاری، با یک کار روشن', 'یک فعالیت کوتاه را انجام دهید و از راهنمای گروه بازخورد بگیرید.', 'شروع اولین همکاری من', 'assignment', 'book'),
('school', 'دانش‌آموزان', 'دورهٔ متوسطه؛ یادگیری و ایده‌پردازی', 'یک مسئلهٔ کوچک را کشف کن', 'یک موقعیت نمونه را ببین، ایده بده و نظر تسهیلگر را دریافت کن.', 'شروع مأموریت امروز', 'mission', 'spark'),
('media', 'فعالان رسانه‌ای', 'خبرنگاران و تولیدکنندگان محتوای رسانه‌ای', 'پرسش‌های موضوعی را برای مصاحبه آماده کنید', 'بستهٔ رسانه‌ای را ببینید و یک درخواست گفت‌وگو یا گزارش ثبت کنید.', 'آماده‌سازی پرسش‌های من', 'question', 'media'),
('workgroup_lead', 'دبیر کارگروه تخصصی', 'هماهنگ‌کننده و داور علمی کارگروه‌ها', 'راهبری و ارزیابی مشارکت‌های تخصصی', 'بررسی اولیه، هدایت و داوری پیشنهادها', 'ورود به میز داوری', 'lesson', 'brief'),
('network_secretary', 'دبیر شبکه راهبردی فرهیختگان', 'مدیریت و تدوین بسته‌های سیاستی مجلس', 'تلفیق مشارکت‌ها در بسته‌های مجلس', 'نظارت بر کارگروه‌ها و آماده‌سازی بسته‌ها', 'ورود به پنل دبیرخانه', 'research', 'target'),
('mp_office', 'دفتر نماینده و کمیسیون مجلس', 'نمایندگان، مشاوران و کارشناسان کمیسیون‌ها', 'طرح مسائل و دریافت پاسخ‌های سیاستی', 'بررسی بسته‌های سیاستی و گزارش‌های کمیسیون', 'ورود به کارتابل کمیسیون', 'lesson', 'parliament')
ON DUPLICATE KEY UPDATE 
    `title_fa` = VALUES(`title_fa`),
    `sub_title_fa` = VALUES(`sub_title_fa`),
    `lead_fa` = VALUES(`lead_fa`),
    `desc_fa` = VALUES(`desc_fa`),
    `cta_fa` = VALUES(`cta_fa`),
    `default_kind` = VALUES(`default_kind`),
    `icon` = VALUES(`icon`);

INSERT INTO `sharaf_issues` (`id`, `title_fa`, `subtitle_fa`, `commission_name`, `description_fa`, `priority_level`, `icon`) VALUES
('water', 'حکمرانی آب', 'چالش‌های فرونشست و مدیریت یکپارچه حوضه‌های آبریز', 'کمیسیون کشاورزی، آب و منابع طبیعی', 'بررسی شیوه‌های نوین مصرف، بازچرخانی پساب و اصلاح ساختار توزیع عادلانه آب در بخش کشاورزی و شرب کشور.', 'urgent', 'target'),
('energy', 'ناترازی انرژی و سوخت', 'مدیریت مصرف برق، گاز و حامل‌های سوخت', 'کمیسیون انرژی', 'بررسی راهکارهای کاهش تلفات شبکه، بهینه‌سازی مصرف صنایع پرمصرف و توسعه نیروگاه‌های تجدیدپذیر.', 'high', 'bulb')
ON DUPLICATE KEY UPDATE
    `title_fa` = VALUES(`title_fa`),
    `subtitle_fa` = VALUES(`subtitle_fa`),
    `commission_name` = VALUES(`commission_name`),
    `description_fa` = VALUES(`description_fa`),
    `priority_level` = VALUES(`priority_level`),
    `icon` = VALUES(`icon`);

INSERT INTO `sharaf_badges` (`id`, `title_fa`, `description_fa`, `icon`, `points`) VALUES
('effective_researcher', 'پژوهشگر موثر', 'ثبت و تأیید اولین گزارش پژوهشی یا پایلوت فناورانه', 'award', 20),
('transparency_watch', 'دیده‌بان شفافیت', 'ارائه گزارش میدانی و دیده‌بانی موانع اجرایی', 'target', 20),
('continuous_partner', 'همراهی مستمر', 'بازنگری مستمر و اعمال اصلاحات کارشناسی در پیشنهادها', 'clock', 10),
('parliament_bridge', 'پل قانون‌گذاری', 'تلفیق پیشنهاد تخصصی در بسته رسمی ارائه‌شده به کمیسیون‌های مجلس', 'parliament', 30)
ON DUPLICATE KEY UPDATE
    `title_fa` = VALUES(`title_fa`),
    `description_fa` = VALUES(`description_fa`),
    `icon` = VALUES(`icon`),
    `points` = VALUES(`points`);

-- Workgroups Seed
INSERT INTO `sharaf_workgroups` (`id`, `issue_id`, `name_fa`, `lead_name`, `target_role`, `status`) VALUES
(1, 'water', 'کارگروه بازچرخانی پساب و آب صنعتی', 'دکتر علیرضا میرزایی', 'innovation', 'active'),
(2, 'water', 'کارگروه فرونشست دشت‌های بحرانی', 'مهندس کاوه صادقی', 'expert', 'active'),
(3, 'water', 'کارگروه اصلاح الگوی کشت و حقابه‌های تالابی', 'دکتر زهرا اعتمادی', 'academia', 'active'),
(4, 'energy', 'کارگروه توسعه نیروگاه‌های تجدیدپذیر', 'مهندس حمید فرهمند', 'innovation', 'active'),
(5, 'energy', 'کارگروه بهینه‌سازی مصرف صنایع', 'دکتر بیژن مقصودی', 'expert', 'active')
ON DUPLICATE KEY UPDATE
    `name_fa` = VALUES(`name_fa`),
    `lead_name` = VALUES(`lead_name`),
    `target_role` = VALUES(`target_role`),
    `status` = VALUES(`status`);

-- Formal Invitations Seed
INSERT INTO `sharaf_invitations` (`id`, `issue_id`, `target_role_id`, `title_fa`, `task_description_fa`, `required_skills`, `status`) VALUES
(1, 'water', 'academia', 'فراخوان تخصصی ارزیابی پیامدهای فرونشست در ابنیه زیربنایی', 'بررسی پیامدهای فرونشست زمین در استان‌های اصفهان و تهران و ارائه پیشنهاد سیاست‌گذاری برای قانون‌گذاری در برنامه هفتم.', 'مهندسی عمران، ژئوتکنیک، هیدرولوژی، اقتصاد منابع آب', 'open'),
(2, 'water', 'ngo', 'فراخوان دیده‌بانی میدانی افت سطح آب سفره‌های زیرزمینی', 'ثبت مشاهدات محلی از خشک شدن قنوات، فرونشست و اثرات زیست‌محیطی روی معیشت جوامع محلی.', 'دیده‌بانی زیست‌محیطی، مستندسازی محلی، تسهیلگری جامعه محلی', 'open'),
(3, 'water', 'innovation', 'فراخوان پیاده‌سازی آزمایشی سامانه‌های بازچرخانی آب در صنایع', 'ارائه طرح پایلوت تصفیه پیشرفته پساب صنعتی با راندمان بالای ۹۰ درصد در شهرک‌های صنعتی.', 'فناوری نانو، تصفیه پساب، هوشمندسازی تأسیسات', 'open'),
(4, 'energy', 'expert', 'فراخوان درس‌آموخته‌های اجرایی طرح‌های صرفه‌جویی برق صنایع', 'تحلیل موانع اجرایی توافق‌نامه‌های وزارت نیرو با صنایع بزرگ و راهکارهای اصلاح مقررات.', 'مدیریت انرژی، اقتصاد برق، حقوق قراردادهای انرژی', 'open'),
(5, 'energy', 'student', 'همکاری در تدوین پایگاه داده مقایسه‌ای تعرفه‌های حامل‌های سوخت', 'گردآوری و دسته‌بندی تجارب کشورهای منطقه در تخصیص سهمیه بنزین به شخص به جای خودرو.', 'جستجوی داده، اقتصادسنجی مقدماتی، ترجمه تخصصی', 'open'),
(6, 'water', 'school', 'مأموریت کاوش مصرف آب در مدرسه و محله', 'بررسی تجهیزات کاهنده مصرف آب در مدرسه یا محله خود و پیشنهاد یک راهکار خلاقانه.', 'مشاهده دقیق، کار تیمی، خلاقیت', 'open'),
(7, 'water', 'media', 'طراحی بسته مصاحبه چالشی پیرامون فرونشست و پاسخگویی دستگاه‌ها', 'طراحی پرسش‌های مستند بر پایه گزارش‌های مرکز پژوهش‌های مجلس برای گفت‌وگو با نمایندگان و مسئولان اجرایی.', 'خبرنگاری تحقیقی، فن مصاحبه، تحلیل قوانین', 'open')
ON DUPLICATE KEY UPDATE
    `title_fa` = VALUES(`title_fa`),
    `task_description_fa` = VALUES(`task_description_fa`),
    `required_skills` = VALUES(`required_skills`),
    `status` = VALUES(`status`);

-- Student Tasks Real Catalog Seed
INSERT INTO `sharaf_student_tasks` (`id`, `issue_id`, `target_role_id`, `badge_label_fa`, `title_fa`, `summary_fa`, `approaches_json`, `expected_output_fa`, `mentor_name_fa`, `form_kind`, `points_reward`, `sort_order`, `is_active`) VALUES
(
    1,
    'water',
    'student',
    'فعالیت مقدماتی · با بازخورد راهنما',
    'دو رویکرد، یک مسئله',
    'این دو رویکرد سیاستی را درباره مدیریت مصرف آب مقایسه کنید و خلأ شواهد هر کدام را برای جمع‌بندی کارگروه بنویسید.',
    '[{"title":"رویکرد اول: فرهنگ‌سازی و اطلاع‌رسانی مصرف","body":"تولید و انتشار پیام‌های هدفمند مدیریت مصرف در اماکن آموزشی و عمومی همراه با ارزیابی میزان تغییر رفتار."},{"title":"رویکرد دوم: اصلاح تجهیزات و رفع نشتی شبکه","body":"شناسایی و تعمیر شیرآلات فرسوده و اتصالات پرمصرف و اندازه‌گیری دقیق نسبت هزینه به مقدار آب صرفه‌جویی‌شده."}]',
    'یک مقایسه روشن از مزایا و محدودیت‌های دو رویکرد و طرح یک پرسش که به شواهد میدانی بیشتری نیاز دارد.',
    'دکتر زهرا اعتمادی · دبیر کارگروه آب',
    'assignment',
    10,
    1,
    1
),
(
    2,
    'energy',
    'student',
    'پژوهش داده‌محور · کمیسیون انرژی',
    'مقایسه سازوکار تخصیص یارانه انرژی',
    'تجربه سیاست‌های جبرانی انرژی را با هدف کاهش تلفات شبکه و حمایت عادلانه از خانوارهای کم‌مصرف بررسی و مقایسه کنید.',
    '[{"title":"گزینه اول: سهمیه‌بندی مبتنی بر کد ملی سرپرست خانوار","body":"تخصیص مستقیم سهمیه به اشخاص بدون مالکیت خودرو با امکان تبادل شفاف مازاد سهمیه در سامانه تنظیم‌گر."},{"title":"گزینه دوم: تعرفه‌گذاری پلکانی هوشمند در قبوض برق و گاز","body":"حفظ تعرفه حمایتی برای الگوی مصرف پایه و افزایش تدریجی تعرفه در پله‌های پرمصرف جهت تأمین مالی نوسازی تجهیزات."}]',
    'تحلیل تطبیقی موانع اجرایی دو الگو و پیشنهاد یک شاخص ساده برای سنجش عدالت و کارایی اجرا.',
    'مهندس حمید فرهمند · دبیر کارگروه انرژی',
    'assignment',
    15,
    2,
    1
),
(
    3,
    'water',
    'student',
    'پژوهش میدانی · کمیسیون کشاورزی و آب',
    'ارزیابی الگوی مصرف آب در مدارس و اماکن آموزشی',
    'داده‌های مصرف، وضعیت شیرآلات و راهکارهای ساده پایش مصرف در مدارس را بررسی کرده و یک بسته پیشنهادی کوتاه بنویسید.',
    '[{"title":"محور اول: پایش مصرف و تجهیزات کاهنده","body":"اندازه‌گیری میزان اتلاف شیرآلات فرسوده و برآورد صرفه‌جویی با نصب پرلاتورهای کاهنده فشار."},{"title":"محور دوم: مشارکت دانش‌آموزان و شفافیت قبض","body":"طراحی تابلو یا گزارش ماهانه مصرف مدرسه برای مشارکت دانش‌آموزان در کاهش هدررفت."}]',
    'جمع‌بندی یافته‌ها، برآورد اثر اجرایی و طرح یک پرسش کارشناسی برای تصمیم‌گیری.',
    'دکتر علیرضا میرزایی · کارگروه فناوری آب',
    'assignment',
    15,
    3,
    1
)
ON DUPLICATE KEY UPDATE
    `issue_id` = VALUES(`issue_id`),
    `badge_label_fa` = VALUES(`badge_label_fa`),
    `title_fa` = VALUES(`title_fa`),
    `summary_fa` = VALUES(`summary_fa`),
    `approaches_json` = VALUES(`approaches_json`),
    `expected_output_fa` = VALUES(`expected_output_fa`),
    `mentor_name_fa` = VALUES(`mentor_name_fa`),
    `form_kind` = VALUES(`form_kind`),
    `points_reward` = VALUES(`points_reward`),
    `sort_order` = VALUES(`sort_order`),
    `is_active` = VALUES(`is_active`);

-- School Observations Real Catalog Seed
INSERT INTO `sharaf_school_observations` (`id`, `issue_id`, `title_fa`, `description_fa`, `points_reward`, `sort_order`, `is_active`) VALUES
('obs_green_spaces', 'water', 'هدررفت آب در آبیاری فضای سبز شهری و پارک‌ها', 'استفاده از شیوه‌های سنتی غرقابی و آبیاری در ساعات گرم روز به جای سیستم‌های هوشمند قطره‌ای.', 10, 1, 1),
('obs_school_plumbing', 'water', 'فرسودگی شیرآلات و تأسیسات مدارس و اماکن عمومی', 'چکه‌کردن مداوم شیرآلات و فرسودگی فلاش‌تانک‌ها در مدارس و سالن‌های ورزشی.', 10, 2, 1),
('obs_rainwater_drain', 'water', 'عدم جمع‌آوری و بازچرخانی آب باران از بام ساختمان‌ها', 'هدایت مستقیم رواناب‌های تمیز باران به فاضلاب شهری به جای ذخیره برای شست‌وشو و باغچه.', 10, 3, 1)
ON DUPLICATE KEY UPDATE
    `issue_id` = VALUES(`issue_id`),
    `title_fa` = VALUES(`title_fa`),
    `description_fa` = VALUES(`description_fa`),
    `points_reward` = VALUES(`points_reward`),
    `sort_order` = VALUES(`sort_order`),
    `is_active` = VALUES(`is_active`);
