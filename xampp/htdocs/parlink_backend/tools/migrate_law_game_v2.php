<?php

declare(strict_types=1);

$app = require dirname(__DIR__) . '/bootstrap.php';
/** @var PDO $db */
$db = \Parlink\Core\Database::connection($app['config']);

function columnExists(PDO $db, string $table, string $column): bool
{
    $stmt = $db->prepare(
        'SELECT COUNT(*) FROM information_schema.COLUMNS
         WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = :t AND COLUMN_NAME = :c'
    );
    $stmt->execute(['t' => $table, 'c' => $column]);
    return (int) $stmt->fetchColumn() > 0;
}

function tableExists(PDO $db, string $table): bool
{
    $stmt = $db->prepare(
        'SELECT COUNT(*) FROM information_schema.TABLES
         WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = :t'
    );
    $stmt->execute(['t' => $table]);
    return (int) $stmt->fetchColumn() > 0;
}

echo "Migrating law_game_questions columns...\n";
$columns = [
    'question_type' => ["VARCHAR(40) NOT NULL DEFAULT 'multiple_choice'", 'sort_order'],
    'payload_json' => ['JSON NULL', 'explanation'],
    'difficulty' => ['TINYINT UNSIGNED NOT NULL DEFAULT 1', 'payload_json'],
    'base_xp' => ['INT UNSIGNED NOT NULL DEFAULT 10', 'difficulty'],
    'hint' => ['VARCHAR(400) NULL', 'base_xp'],
    'media_url' => ['VARCHAR(500) NULL', 'hint'],
    'law_name' => ['VARCHAR(300) NULL', 'media_url'],
    'law_article' => ['VARCHAR(120) NULL', 'law_name'],
    'source_note' => ['TEXT NULL', 'law_article'],
    'source_url' => ['VARCHAR(500) NULL', 'source_note'],
    'tags_json' => ['JSON NULL', 'source_url'],
    'is_active' => ['TINYINT(1) NOT NULL DEFAULT 1', 'tags_json'],
    'updated_at' => ['TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP', 'is_active'],
];
foreach ($columns as $name => [$definition, $after]) {
    if (!columnExists($db, 'law_game_questions', $name)) {
        // If previous column missing, append at end
        $afterSql = columnExists($db, 'law_game_questions', $after) ? " AFTER {$after}" : '';
        $db->exec("ALTER TABLE law_game_questions ADD COLUMN {$name} {$definition}{$afterSql}");
        echo "  + {$name}\n";
    }
}

if (!tableExists($db, 'law_game_answer_keys')) {
    $db->exec(
        'CREATE TABLE law_game_answer_keys (
            question_id INT UNSIGNED NOT NULL PRIMARY KEY,
            correct_payload_json JSON NOT NULL,
            updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
            CONSTRAINT fk_law_game_answer_keys_question
                FOREIGN KEY (question_id) REFERENCES law_game_questions(id) ON DELETE CASCADE
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci'
    );
    echo "Created law_game_answer_keys\n";
}

if (!tableExists($db, 'law_game_badges')) {
    $db->exec(
        "CREATE TABLE law_game_badges (
            id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
            slug VARCHAR(64) NOT NULL,
            title VARCHAR(160) NOT NULL,
            description VARCHAR(400) NOT NULL DEFAULT '',
            icon VARCHAR(40) NOT NULL DEFAULT 'emoji_events',
            rule_json JSON NOT NULL,
            xp_bonus INT UNSIGNED NOT NULL DEFAULT 0,
            is_active TINYINT(1) NOT NULL DEFAULT 1,
            created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
            UNIQUE KEY uq_law_game_badges_slug (slug)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci"
    );
    echo "Created law_game_badges\n";
}

if (!tableExists($db, 'user_law_game_badges')) {
    $db->exec(
        'CREATE TABLE user_law_game_badges (
            user_id BIGINT UNSIGNED NOT NULL,
            badge_id INT UNSIGNED NOT NULL,
            earned_at DATETIME NOT NULL,
            PRIMARY KEY (user_id, badge_id),
            CONSTRAINT fk_user_law_game_badges_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
            CONSTRAINT fk_user_law_game_badges_badge FOREIGN KEY (badge_id) REFERENCES law_game_badges(id) ON DELETE CASCADE
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci'
    );
    echo "Created user_law_game_badges\n";
}

if (!tableExists($db, 'law_game_attempts')) {
    $db->exec(
        "CREATE TABLE law_game_attempts (
            id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
            user_id BIGINT UNSIGNED NOT NULL,
            level_id INT UNSIGNED NOT NULL,
            started_at DATETIME NOT NULL,
            finished_at DATETIME NULL,
            status ENUM('started','needs_review','completed','abandoned') NOT NULL DEFAULT 'started',
            correct_count INT UNSIGNED NOT NULL DEFAULT 0,
            wrong_count INT UNSIGNED NOT NULL DEFAULT 0,
            combo_max INT UNSIGNED NOT NULL DEFAULT 0,
            xp_earned INT UNSIGNED NOT NULL DEFAULT 0,
            duration_ms INT UNSIGNED NULL,
            meta_json JSON NULL,
            created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
            KEY idx_law_game_attempts_user (user_id),
            KEY idx_law_game_attempts_level (level_id),
            CONSTRAINT fk_law_game_attempts_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
            CONSTRAINT fk_law_game_attempts_level FOREIGN KEY (level_id) REFERENCES law_game_levels(id) ON DELETE CASCADE
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci"
    );
    echo "Created law_game_attempts\n";
}

echo "Backfilling MCQ answer keys...\n";
$rows = $db->query(
    'SELECT q.id AS question_id, o.id AS option_id
     FROM law_game_questions q
     JOIN law_game_question_options o ON o.question_id = q.id AND o.is_correct = 1'
)->fetchAll();
$upsertKey = $db->prepare(
    'INSERT INTO law_game_answer_keys (question_id, correct_payload_json)
     VALUES (:qid, :payload)
     ON DUPLICATE KEY UPDATE correct_payload_json = VALUES(correct_payload_json)'
);
foreach ($rows as $row) {
    $upsertKey->execute([
        'qid' => (int) $row['question_id'],
        'payload' => json_encode(['optionId' => (int) $row['option_id']], JSON_UNESCAPED_UNICODE),
    ]);
}
if (columnExists($db, 'law_game_questions', 'question_type')) {
    $db->exec("UPDATE law_game_questions SET question_type = 'multiple_choice' WHERE question_type IS NULL OR question_type = ''");
}

$badges = [
    ['first_level', 'اولین قدم', 'اولین مرحله را کامل کردی', 'flag', ['type' => 'levels_completed', 'min' => 1], 20],
    ['ten_correct', 'ده پاسخ درست', 'در یک مرحله حداقل ۳ پاسخ درست', 'bolt', ['type' => 'correct_in_level', 'min' => 3], 30],
    ['perfect_level', 'بدون اشتباه', 'یک مرحله را بدون غلط تمام کردی', 'verified', ['type' => 'perfect_level', 'min' => 1], 50],
    ['streak_7', 'هفت روز متوالی', '۷ روز استریک', 'local_fire_department', ['type' => 'streak', 'min' => 7], 70],
    ['law_master', 'استاد قانون', '۵ مرحله کامل', 'workspace_premium', ['type' => 'levels_completed', 'min' => 5], 100],
];
$badgeStmt = $db->prepare(
    'INSERT INTO law_game_badges (slug, title, description, icon, rule_json, xp_bonus)
     VALUES (:slug, :title, :description, :icon, :rule_json, :xp_bonus)
     ON DUPLICATE KEY UPDATE title = VALUES(title), description = VALUES(description), rule_json = VALUES(rule_json), xp_bonus = VALUES(xp_bonus)'
);
foreach ($badges as [$slug, $title, $description, $icon, $rule, $xp]) {
    $badgeStmt->execute([
        'slug' => $slug,
        'title' => $title,
        'description' => $description,
        'icon' => $icon,
        'rule_json' => json_encode($rule, JSON_UNESCAPED_UNICODE),
        'xp_bonus' => $xp,
    ]);
}
echo "Badges seeded\n";

$categoryId = (int) ($db->query('SELECT id FROM law_game_categories ORDER BY sort_order ASC, id ASC LIMIT 1')->fetchColumn() ?: 0);
if ($categoryId > 0) {
    $exists = $db->prepare('SELECT id FROM law_game_levels WHERE category_id = :c AND title = :t LIMIT 1');
    $exists->execute(['c' => $categoryId, 't' => 'آزمایش تعامل‌های تازه']);
    $levelId = (int) ($exists->fetchColumn() ?: 0);
    if ($levelId === 0) {
        $sort = (int) $db->query("SELECT COALESCE(MAX(sort_order),0)+1 FROM law_game_levels WHERE category_id = {$categoryId}")->fetchColumn();
        $db->prepare(
            'INSERT INTO law_game_levels (category_id, sort_order, title, lesson_text, xp_reward, is_active)
             VALUES (:c, :s, :t, :lesson, 80, 1)'
        )->execute([
            'c' => $categoryId,
            's' => $sort,
            't' => 'آزمایش تعامل‌های تازه',
            'lesson' => "در این مرحله چند نوع تعامل تازه را تمرین می‌کنی:\nعقربه، سناریو و درست/غلط.\nپاسخ درست امتیاز می‌آورد.",
        ]);
        $levelId = (int) $db->lastInsertId();
        echo "Created demo level #{$levelId}\n";
    }

    $countQ = (int) $db->query("SELECT COUNT(*) FROM law_game_questions WHERE level_id = {$levelId}")->fetchColumn();
    if ($countQ === 0) {
        $insertQ = $db->prepare(
            'INSERT INTO law_game_questions
            (level_id, sort_order, question_type, question_text, explanation, payload_json, difficulty, base_xp, law_name, law_article, is_active)
            VALUES (:level_id, :sort_order, :question_type, :question_text, :explanation, :payload_json, :difficulty, :base_xp, :law_name, :law_article, 1)'
        );
        $insertOpt = $db->prepare(
            'INSERT INTO law_game_question_options (question_id, label, is_correct, sort_order)
             VALUES (:qid, :label, :is_correct, :sort_order)'
        );

        $insertQ->execute([
            'level_id' => $levelId,
            'sort_order' => 1,
            'question_type' => 'true_false',
            'question_text' => 'هر شهروند حق دارد برای احقاق حق به مراجع صالح مراجعه کند.',
            'explanation' => 'حق دادخواهی از حقوق بنیادین است.',
            'payload_json' => null,
            'difficulty' => 1,
            'base_xp' => 12,
            'law_name' => 'قانون اساسی',
            'law_article' => '۳۴',
        ]);
        $qid = (int) $db->lastInsertId();
        $insertOpt->execute(['qid' => $qid, 'label' => 'درست', 'is_correct' => 1, 'sort_order' => 1]);
        $trueId = (int) $db->lastInsertId();
        $insertOpt->execute(['qid' => $qid, 'label' => 'غلط', 'is_correct' => 0, 'sort_order' => 2]);
        $upsertKey->execute(['qid' => $qid, 'payload' => json_encode(['optionId' => $trueId], JSON_UNESCAPED_UNICODE)]);

        $insertQ->execute([
            'level_id' => $levelId,
            'sort_order' => 2,
            'question_type' => 'dial',
            'question_text' => 'حداقل سن رأی‌دادن چند سال است؟',
            'explanation' => 'حداقل سن رأی ۱۸ سال تمام است.',
            'payload_json' => json_encode(['min' => 15, 'max' => 25, 'step' => 1, 'unit' => 'سال', 'defaultValue' => 18], JSON_UNESCAPED_UNICODE),
            'difficulty' => 2,
            'base_xp' => 15,
            'law_name' => 'قانون انتخابات مجلس',
            'law_article' => null,
        ]);
        $qid = (int) $db->lastInsertId();
        $upsertKey->execute(['qid' => $qid, 'payload' => json_encode(['correctValue' => 18, 'tolerance' => 0], JSON_UNESCAPED_UNICODE)]);

        $insertQ->execute([
            'level_id' => $levelId,
            'sort_order' => 3,
            'question_type' => 'scenario',
            'question_text' => 'کدام اقدام مناسب‌تر است؟',
            'explanation' => 'مسیر قانونی، مستندسازی و مراجعه به مرجع صالح است.',
            'payload_json' => json_encode(['scene' => 'فرض کن مأمور بدون حکم معتبر وارد ملک خصوصی‌ات شده است.'], JSON_UNESCAPED_UNICODE),
            'difficulty' => 2,
            'base_xp' => 18,
            'law_name' => 'حقوق شهروندی',
            'law_article' => null,
        ]);
        $qid = (int) $db->lastInsertId();
        $insertOpt->execute(['qid' => $qid, 'label' => 'مقاومت فیزیکی', 'is_correct' => 0, 'sort_order' => 1]);
        $insertOpt->execute(['qid' => $qid, 'label' => 'مستندسازی و پیگیری قانونی', 'is_correct' => 1, 'sort_order' => 2]);
        $correctOpt = (int) $db->lastInsertId();
        $insertOpt->execute(['qid' => $qid, 'label' => 'نادیده گرفتن', 'is_correct' => 0, 'sort_order' => 3]);
        $upsertKey->execute(['qid' => $qid, 'payload' => json_encode(['optionId' => $correctOpt], JSON_UNESCAPED_UNICODE)]);

        echo "Seeded mixed questions for demo level\n";
    }
}

echo "DONE\n";
