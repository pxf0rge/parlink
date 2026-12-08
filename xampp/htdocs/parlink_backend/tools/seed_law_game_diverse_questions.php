<?php

declare(strict_types=1);

/**
 * تنوع‌بخشی سؤال‌های بازی قوانین:
 * به‌جای فقط چندگزینه‌ای، برای هر مرحله ترکیبی از انواع تعامل می‌گذارد.
 *
 * اجرا: php tools/seed_law_game_diverse_questions.php
 */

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

if (!tableExists($db, 'law_game_questions') || !columnExists($db, 'law_game_questions', 'question_type')) {
    fwrite(STDERR, "ابتدا migrate_law_game.php و migrate_law_game_v2.php را اجرا کنید.\n");
    exit(1);
}

$upsertKey = $db->prepare(
    'INSERT INTO law_game_answer_keys (question_id, correct_payload_json)
     VALUES (:qid, :payload)
     ON DUPLICATE KEY UPDATE correct_payload_json = VALUES(correct_payload_json)'
);

$insertQ = $db->prepare(
    'INSERT INTO law_game_questions
    (level_id, sort_order, question_type, question_text, explanation, payload_json, difficulty, base_xp, law_name, law_article, is_active)
    VALUES (:level_id, :sort_order, :question_type, :question_text, :explanation, :payload_json, :difficulty, :base_xp, :law_name, :law_article, 1)'
);

$insertOpt = $db->prepare(
    'INSERT INTO law_game_question_options (question_id, label, is_correct, sort_order)
     VALUES (:qid, :label, :is_correct, :sort_order)'
);

/**
 * @param list<array{label:string,correct:bool}> $options
 */
function addOptions(PDO $db, PDOStatement $insertOpt, int $qid, array $options): array
{
    $ids = [];
    foreach ($options as $i => $opt) {
        $insertOpt->execute([
            'qid' => $qid,
            'label' => $opt['label'],
            'is_correct' => !empty($opt['correct']) ? 1 : 0,
            'sort_order' => $i + 1,
        ]);
        $ids[] = (int) $db->lastInsertId();
    }
    return $ids;
}

function clearLevelQuestions(PDO $db, int $levelId): void
{
    $ids = $db->query("SELECT id FROM law_game_questions WHERE level_id = {$levelId}")->fetchAll(PDO::FETCH_COLUMN);
    if ($ids === []) {
        return;
    }
    $in = implode(',', array_map('intval', $ids));
    $db->exec("DELETE FROM law_game_answer_keys WHERE question_id IN ({$in})");
    $db->exec("DELETE FROM law_game_question_options WHERE question_id IN ({$in})");
    $db->exec("DELETE FROM law_game_questions WHERE id IN ({$in})");
}

/**
 * بانک سؤال‌های متنوع — هر آیتم یک سؤال کامل است.
 *
 * @return list<array<string,mixed>>
 */
function diverseBank(): array
{
    return [
        [
            'type' => 'true_false',
            'text' => 'هر شهروند حق دارد برای احقاق حق به مراجع صالح قضایی مراجعه کند.',
            'explanation' => 'حق دادخواهی از حقوق بنیادین شهروندی است.',
            'law' => 'قانون اساسی',
            'article' => '۳۴',
            'options' => [
                ['label' => 'درست', 'correct' => true],
                ['label' => 'غلط', 'correct' => false],
            ],
            'key' => 'option_true',
        ],
        [
            'type' => 'slider',
            'text' => 'حداقل سن رأی‌دادن در انتخابات مجلس چند سال است؟',
            'explanation' => 'حداقل سن رأی‌دهندگان ۱۸ سال تمام است.',
            'law' => 'قانون انتخابات مجلس',
            'payload' => ['min' => 15, 'max' => 25, 'step' => 1, 'unit' => 'سال', 'defaultValue' => 16],
            'key' => ['correctValue' => 18, 'tolerance' => 0],
        ],
        [
            'type' => 'scenario',
            'text' => 'کدام اقدام مناسب‌تر است؟',
            'explanation' => 'مسیر قانونی: مستندسازی و مراجعه به مرجع صالح.',
            'law' => 'حقوق شهروندی',
            'payload' => ['scene' => 'کارفرما بدون دلیل موجه حقوق ماه را پرداخت نکرده است.'],
            'options' => [
                ['label' => 'تهدید فیزیکی کارفرما', 'correct' => false],
                ['label' => 'شکایت به اداره کار / مراجع صالح', 'correct' => true],
                ['label' => 'قطع فوری همه ارتباطات بدون پیگیری', 'correct' => false],
            ],
            'key' => 'option_correct',
        ],
        [
            'type' => 'ordering',
            'text' => 'مراحل پیگیری یک لایحه را به ترتیب درست بچین.',
            'explanation' => 'از تهیه در دولت تا تصویب در صحن.',
            'law' => 'آیین‌نامه داخلی مجلس',
            'payload' => [
                'items' => [
                    ['id' => 'a', 'label' => 'تهیه لایحه در دولت'],
                    ['id' => 'b', 'label' => 'ارسال به مجلس'],
                    ['id' => 'c', 'label' => 'بررسی در کمیسیون'],
                    ['id' => 'd', 'label' => 'تصویب در صحن'],
                ],
            ],
            'key' => ['correctOrder' => ['a', 'b', 'c', 'd']],
        ],
        [
            'type' => 'matching',
            'text' => 'هر مفهوم را به تعریف درست وصل کن.',
            'explanation' => 'شناخت مفاهیم پایه حقوق عمومی.',
            'law' => 'قانون اساسی',
            'payload' => [
                'pairs' => [
                    ['leftId' => 'l1', 'left' => 'قوه مقننه', 'rightId' => 'r1', 'right' => 'مجلس و شورای نگهبان'],
                    ['leftId' => 'l2', 'left' => 'قوه مجریه', 'rightId' => 'r2', 'right' => 'ریاست‌جمهوری و دولت'],
                    ['leftId' => 'l3', 'left' => 'قوه قضائیه', 'rightId' => 'r3', 'right' => 'دادگستری و محاکم'],
                ],
            ],
            'key' => ['pairs' => ['l1' => 'r1', 'l2' => 'r2', 'l3' => 'r3']],
        ],
        [
            'type' => 'fill_blank',
            'text' => 'جای خالی را با گزینه درست پر کن.',
            'explanation' => 'نمایندگان مجلس شورای اسلامی با رأی مستقیم مردم انتخاب می‌شوند.',
            'law' => 'قانون اساسی',
            'payload' => [
                'template' => 'نمایندگان مجلس با رأی مستقیم ___ انتخاب می‌شوند.',
            ],
            'options' => [
                ['label' => 'مردم', 'correct' => true],
                ['label' => 'دولت', 'correct' => false],
                ['label' => 'شورای نگهبان', 'correct' => false],
                ['label' => 'مجمع تشخیص', 'correct' => false],
            ],
            'key' => ['correct' => 'مردم'],
        ],
        [
            'type' => 'multi_select',
            'text' => 'کدام موارد از حقوق بنیادین شهروندان است؟ (چند مورد)',
            'explanation' => 'آموزش، دادخواهی و آزادی مشروع از حقوق بنیادین‌اند.',
            'law' => 'قانون اساسی',
            'payload' => ['max' => 3],
            'options' => [
                ['label' => 'حق آموزش و پرورش', 'correct' => true],
                ['label' => 'حق دادخواهی', 'correct' => true],
                ['label' => 'حق تملک غیرقانونی اموال دیگران', 'correct' => false],
                ['label' => 'آزادی در چارچوب قانون', 'correct' => true],
            ],
            'key' => 'option_multi',
        ],
        [
            'type' => 'dial',
            'text' => 'حداکثر تعداد اعضای شورای نگهبان چند نفر است؟',
            'explanation' => 'شورای نگهبان ۱۲ نفر عضو دارد.',
            'law' => 'قانون اساسی',
            'article' => '۹۱',
            'payload' => ['min' => 6, 'max' => 18, 'step' => 1, 'unit' => 'نفر', 'defaultValue' => 9],
            'key' => ['correctValue' => 12, 'tolerance' => 0],
        ],
        [
            'type' => 'find_mistake',
            'text' => 'جمله اشتباه را پیدا کن.',
            'explanation' => 'مجلس حق وضع قانون خلاف قانون اساسی را ندارد.',
            'law' => 'قانون اساسی',
            'payload' => [
                'segments' => [
                    ['id' => 's1', 'text' => 'مجلس شورای اسلامی قوانین عادی را تصویب می‌کند.'],
                    ['id' => 's2', 'text' => 'شورای نگهبان بر مصوبات نظارت می‌کند.'],
                    ['id' => 's3', 'text' => 'مجلس می‌تواند قانونی خلاف قانون اساسی وضع کند.'],
                    ['id' => 's4', 'text' => 'رئیس‌جمهور مجری قوانین است.'],
                ],
            ],
            'key' => ['segmentId' => 's3'],
        ],
        [
            'type' => 'ranking',
            'text' => 'اهمیت این مراجع را از نظر سلسله‌مراتب حقوقی مرتب کن (بالاتر اول).',
            'explanation' => 'قانون اساسی بالاترین سند است؛ سپس قوانین عادی و آیین‌نامه‌ها.',
            'law' => 'حقوق عمومی',
            'payload' => [
                'items' => [
                    ['id' => 'a', 'label' => 'قانون اساسی'],
                    ['id' => 'b', 'label' => 'قوانین عادی مجلس'],
                    ['id' => 'c', 'label' => 'آیین‌نامه‌های اجرایی'],
                ],
            ],
            'key' => ['correctOrder' => ['a', 'b', 'c']],
        ],
        [
            'type' => 'memory_match',
            'text' => 'جفت‌های مفهوم و نهاد را پیدا کن.',
            'explanation' => 'هر نهاد نقش مشخصی در نظام حقوقی دارد.',
            'law' => 'قانون اساسی',
            'payload' => [
                'pairs' => [
                    ['id' => 'p1', 'a' => 'تقنین', 'b' => 'مجلس'],
                    ['id' => 'p2', 'a' => 'اجرا', 'b' => 'دولت'],
                    ['id' => 'p3', 'a' => 'قضا', 'b' => 'دادگستری'],
                ],
            ],
            'key' => ['matchedPairIds' => ['p1', 'p2', 'p3']],
        ],
        [
            'type' => 'multiple_choice',
            'text' => 'کدام نهاد انتخابات مجلس را برگزار می‌کند؟',
            'explanation' => 'وزارت کشور متولی اجرایی انتخابات است.',
            'law' => 'قانون انتخابات',
            'options' => [
                ['label' => 'وزارت کشور', 'correct' => true],
                ['label' => 'شهرداری', 'correct' => false],
                ['label' => 'بانک مرکزی', 'correct' => false],
                ['label' => 'سازمان برنامه', 'correct' => false],
            ],
            'key' => 'option_correct',
        ],
    ];
}

function insertQuestion(
    PDO $db,
    PDOStatement $insertQ,
    PDOStatement $insertOpt,
    PDOStatement $upsertKey,
    int $levelId,
    int $sort,
    array $q
): void {
    $insertQ->execute([
        'level_id' => $levelId,
        'sort_order' => $sort,
        'question_type' => $q['type'],
        'question_text' => $q['text'],
        'explanation' => $q['explanation'],
        'payload_json' => isset($q['payload']) ? json_encode($q['payload'], JSON_UNESCAPED_UNICODE) : null,
        'difficulty' => $q['difficulty'] ?? 1,
        'base_xp' => $q['xp'] ?? 12,
        'law_name' => $q['law'] ?? null,
        'law_article' => $q['article'] ?? null,
    ]);
    $qid = (int) $db->lastInsertId();

    $key = $q['key'];
    if (is_array($key)) {
        $upsertKey->execute(['qid' => $qid, 'payload' => json_encode($key, JSON_UNESCAPED_UNICODE)]);
        return;
    }

    $ids = addOptions($db, $insertOpt, $qid, $q['options'] ?? []);
    if ($key === 'option_true' || $key === 'option_correct') {
        $correctIndex = 0;
        foreach ($q['options'] as $i => $opt) {
            if (!empty($opt['correct'])) {
                $correctIndex = $i;
                break;
            }
        }
        $upsertKey->execute([
            'qid' => $qid,
            'payload' => json_encode(['optionId' => $ids[$correctIndex]], JSON_UNESCAPED_UNICODE),
        ]);
        return;
    }

    if ($key === 'option_multi') {
        $selected = [];
        foreach ($q['options'] as $i => $opt) {
            if (!empty($opt['correct'])) {
                $selected[] = $ids[$i];
            }
        }
        $upsertKey->execute([
            'qid' => $qid,
            'payload' => json_encode(['optionIds' => $selected], JSON_UNESCAPED_UNICODE),
        ]);
    }
}

// رنگ دنیاها را به پالت ایرانی نزدیک کن
$db->exec("UPDATE law_game_categories SET color_hex = '#0F766E' WHERE color_hex LIKE '%8B5CF6%' OR color_hex LIKE '%7C3AED%'");
$db->exec("UPDATE law_game_categories SET color_hex = '#0E7490' WHERE sort_order = 2");
$db->exec("UPDATE law_game_categories SET color_hex = '#B45309' WHERE sort_order = 3");

$bank = diverseBank();
$levels = $db->query(
    'SELECT id, title FROM law_game_levels WHERE is_active = 1 ORDER BY category_id ASC, sort_order ASC, id ASC'
)->fetchAll(PDO::FETCH_ASSOC);

$db->beginTransaction();
try {
    $offset = 0;
    foreach ($levels as $level) {
        $levelId = (int) $level['id'];
        clearLevelQuestions($db, $levelId);

        // هر مرحله ۴ سؤال متنوع از بانک بچرخاند
        for ($i = 0; $i < 4; $i++) {
            $q = $bank[($offset + $i) % count($bank)];
            insertQuestion($db, $insertQ, $insertOpt, $upsertKey, $levelId, $i + 1, $q);
        }
        $offset += 3; // جابه‌جایی تا مراحل تکراری نباشند
        echo "Reseeded level #{$levelId} ({$level['title']}) with 4 mixed types\n";
    }
    $db->commit();
} catch (Throwable $e) {
    $db->rollBack();
    fwrite(STDERR, 'FAILED: ' . $e->getMessage() . "\n");
    exit(1);
}

echo "DONE — diverse question types seeded for " . count($levels) . " levels.\n";
