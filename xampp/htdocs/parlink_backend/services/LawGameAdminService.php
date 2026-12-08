<?php

declare(strict_types=1);

namespace Parlink\Services;

use Parlink\Models\LawGame;
use PDO;
use RuntimeException;

final class LawGameAdminService
{
    public function __construct(
        private readonly LawGame $lawGame,
        private readonly PDO $db,
    ) {
    }

    public function tree(): array
    {
        $categories = $this->db->query(
            'SELECT * FROM law_game_categories ORDER BY sort_order ASC, id ASC'
        )->fetchAll() ?: [];

        $out = [];
        foreach ($categories as $category) {
            $cid = (int) $category['id'];
            $levels = $this->db->prepare(
                'SELECT id, title, sort_order, xp_reward, is_active,
                        (SELECT COUNT(*) FROM law_game_questions q WHERE q.level_id = l.id) AS question_count
                 FROM law_game_levels l
                 WHERE category_id = :cid
                 ORDER BY sort_order ASC, id ASC'
            );
            $levels->execute(['cid' => $cid]);
            $levelRows = $levels->fetchAll() ?: [];
            $out[] = [
                'id' => $cid,
                'slug' => (string) $category['slug'],
                'title' => (string) $category['title'],
                'description' => (string) $category['description'],
                'icon' => (string) $category['icon'],
                'colorHex' => (string) $category['color_hex'],
                'sortOrder' => (int) $category['sort_order'],
                'isActive' => (int) $category['is_active'] === 1,
                'levels' => array_map(static function (array $l): array {
                    return [
                        'id' => (int) $l['id'],
                        'title' => (string) $l['title'],
                        'sortOrder' => (int) $l['sort_order'],
                        'xpReward' => (int) $l['xp_reward'],
                        'isActive' => (int) $l['is_active'] === 1,
                        'questionCount' => (int) $l['question_count'],
                    ];
                }, $levelRows),
            ];
        }

        return [
            'categories' => $out,
            'questionTypes' => $this->questionTypes(),
            'badges' => $this->listBadges(),
            'analytics' => $this->analyticsSummary(),
        ];
    }

    /** @return list<array{key:string,label:string}> */
    public function questionTypes(): array
    {
        return [
            ['key' => 'multiple_choice', 'label' => 'چندگزینه‌ای'],
            ['key' => 'true_false', 'label' => 'درست / غلط'],
            ['key' => 'dial', 'label' => 'عقربه'],
            ['key' => 'slider', 'label' => 'اسلایدر'],
            ['key' => 'ranking', 'label' => 'رتبه‌بندی'],
            ['key' => 'matching', 'label' => 'جفت‌سازی'],
            ['key' => 'scenario', 'label' => 'سناریو'],
            ['key' => 'fill_blank', 'label' => 'جای خالی'],
            ['key' => 'multi_select', 'label' => 'چندانتخابی'],
            ['key' => 'ordering', 'label' => 'ترتیب‌دهی'],
            ['key' => 'find_mistake', 'label' => 'پیدا کردن اشتباه'],
            ['key' => 'memory_match', 'label' => 'حافظه'],
        ];
    }

    public function listLevelQuestions(int $levelId): array
    {
        $level = $this->lawGame->findLevel($levelId);
        if ($level === null) {
            // admin can see inactive too
            $stmt = $this->db->prepare('SELECT * FROM law_game_levels WHERE id = :id LIMIT 1');
            $stmt->execute(['id' => $levelId]);
            $level = $stmt->fetch() ?: null;
        }
        if ($level === null) {
            throw new RuntimeException('LEVEL_NOT_FOUND');
        }

        $stmt = $this->db->prepare(
            'SELECT * FROM law_game_questions WHERE level_id = :lid ORDER BY sort_order ASC, id ASC'
        );
        $stmt->execute(['lid' => $levelId]);
        $questions = [];
        foreach ($stmt->fetchAll() ?: [] as $q) {
            $questions[] = $this->serializeQuestionAdmin($q);
        }

        return [
            'level' => [
                'id' => (int) $level['id'],
                'title' => (string) $level['title'],
                'lessonText' => (string) ($level['lesson_text'] ?? ''),
                'xpReward' => (int) ($level['xp_reward'] ?? 0),
                'categoryId' => (int) $level['category_id'],
                'sortOrder' => (int) ($level['sort_order'] ?? 0),
                'isActive' => (int) ($level['is_active'] ?? 1) === 1,
            ],
            'questions' => $questions,
        ];
    }

    public function getQuestion(int $id): array
    {
        $stmt = $this->db->prepare('SELECT * FROM law_game_questions WHERE id = :id LIMIT 1');
        $stmt->execute(['id' => $id]);
        $q = $stmt->fetch();
        if (!$q) {
            throw new RuntimeException('QUESTION_NOT_FOUND');
        }
        return $this->serializeQuestionAdmin($q);
    }

    public function saveCategory(array $input, ?int $id = null): array
    {
        $slug = trim((string) ($input['slug'] ?? ''));
        $title = trim((string) ($input['title'] ?? ''));
        if ($title === '') {
            throw new RuntimeException('VALIDATION');
        }
        if ($slug === '') {
            $slug = 'cat-' . substr(md5($title . microtime()), 0, 8);
        }
        $fields = [
            'slug' => $slug,
            'title' => $title,
            'description' => (string) ($input['description'] ?? ''),
            'icon' => (string) ($input['icon'] ?? 'menu_book'),
            'color_hex' => (string) ($input['colorHex'] ?? '#8B5CF6'),
            'sort_order' => (int) ($input['sortOrder'] ?? 0),
            'is_active' => !empty($input['isActive']) ? 1 : 0,
        ];
        if ($id === null) {
            $stmt = $this->db->prepare(
                'INSERT INTO law_game_categories (slug, title, description, icon, color_hex, sort_order, is_active)
                 VALUES (:slug, :title, :description, :icon, :color_hex, :sort_order, :is_active)'
            );
            $stmt->execute($fields);
            $id = (int) $this->db->lastInsertId();
        } else {
            $fields['id'] = $id;
            $stmt = $this->db->prepare(
                'UPDATE law_game_categories SET
                    slug=:slug, title=:title, description=:description, icon=:icon,
                    color_hex=:color_hex, sort_order=:sort_order, is_active=:is_active
                 WHERE id=:id'
            );
            $stmt->execute($fields);
        }
        return ['id' => $id];
    }

    public function deleteCategory(int $id): void
    {
        $stmt = $this->db->prepare('DELETE FROM law_game_categories WHERE id = :id');
        $stmt->execute(['id' => $id]);
    }

    public function saveLevel(array $input, ?int $id = null): array
    {
        $title = trim((string) ($input['title'] ?? ''));
        $categoryId = (int) ($input['categoryId'] ?? 0);
        if ($title === '' || $categoryId <= 0) {
            throw new RuntimeException('VALIDATION');
        }
        $fields = [
            'category_id' => $categoryId,
            'title' => $title,
            'lesson_text' => (string) ($input['lessonText'] ?? ''),
            'xp_reward' => (int) ($input['xpReward'] ?? 50),
            'sort_order' => (int) ($input['sortOrder'] ?? 0),
            'is_active' => !empty($input['isActive']) ? 1 : 0,
        ];
        if ($id === null) {
            $stmt = $this->db->prepare(
                'INSERT INTO law_game_levels (category_id, title, lesson_text, xp_reward, sort_order, is_active)
                 VALUES (:category_id, :title, :lesson_text, :xp_reward, :sort_order, :is_active)'
            );
            $stmt->execute($fields);
            $id = (int) $this->db->lastInsertId();
        } else {
            $fields['id'] = $id;
            $stmt = $this->db->prepare(
                'UPDATE law_game_levels SET
                    category_id=:category_id, title=:title, lesson_text=:lesson_text,
                    xp_reward=:xp_reward, sort_order=:sort_order, is_active=:is_active
                 WHERE id=:id'
            );
            $stmt->execute($fields);
        }
        return ['id' => $id];
    }

    public function deleteLevel(int $id): void
    {
        $stmt = $this->db->prepare('DELETE FROM law_game_levels WHERE id = :id');
        $stmt->execute(['id' => $id]);
    }

    public function saveQuestion(array $input, ?int $id = null): array
    {
        $levelId = (int) ($input['levelId'] ?? 0);
        $text = trim((string) ($input['text'] ?? $input['prompt'] ?? ''));
        $type = trim((string) ($input['type'] ?? 'multiple_choice'));
        if ($levelId <= 0 || $text === '') {
            throw new RuntimeException('VALIDATION');
        }

        $payload = $input['payload'] ?? [];
        if (!is_array($payload)) {
            $payload = [];
        }
        $correctKey = $input['correctKey'] ?? null;
        if (!is_array($correctKey)) {
            $correctKey = null;
        }

        $fields = [
            'level_id' => $levelId,
            'sort_order' => (int) ($input['sortOrder'] ?? 0),
            'question_type' => $type,
            'question_text' => $text,
            'explanation' => (string) ($input['explanation'] ?? ''),
            'payload_json' => $payload === [] ? null : json_encode($payload, JSON_UNESCAPED_UNICODE),
            'difficulty' => max(1, min(5, (int) ($input['difficulty'] ?? 1))),
            'base_xp' => max(1, (int) ($input['baseXp'] ?? 10)),
            'hint' => $input['help'] ?? $input['hint'] ?? null,
            'law_name' => $input['lawName'] ?? null,
            'law_article' => $input['lawArticle'] ?? null,
            'source_note' => $input['sourceNote'] ?? null,
            'source_url' => $input['sourceUrl'] ?? null,
            'is_active' => array_key_exists('isActive', $input) ? (!empty($input['isActive']) ? 1 : 0) : 1,
        ];

        if ($id === null) {
            $stmt = $this->db->prepare(
                'INSERT INTO law_game_questions
                (level_id, sort_order, question_type, question_text, explanation, payload_json,
                 difficulty, base_xp, hint, law_name, law_article, source_note, source_url, is_active)
                 VALUES
                (:level_id, :sort_order, :question_type, :question_text, :explanation, :payload_json,
                 :difficulty, :base_xp, :hint, :law_name, :law_article, :source_note, :source_url, :is_active)'
            );
            $stmt->execute($fields);
            $id = (int) $this->db->lastInsertId();
        } else {
            $fields['id'] = $id;
            $stmt = $this->db->prepare(
                'UPDATE law_game_questions SET
                    level_id=:level_id, sort_order=:sort_order, question_type=:question_type,
                    question_text=:question_text, explanation=:explanation, payload_json=:payload_json,
                    difficulty=:difficulty, base_xp=:base_xp, hint=:hint, law_name=:law_name,
                    law_article=:law_article, source_note=:source_note, source_url=:source_url,
                    is_active=:is_active
                 WHERE id=:id'
            );
            $stmt->execute($fields);
        }

        $this->syncOptions($id, $type, $input['options'] ?? [], $correctKey);
        if ($correctKey !== null) {
            $this->upsertAnswerKey($id, $correctKey);
        }

        return $this->getQuestion($id);
    }

    public function duplicateQuestion(int $id): array
    {
        $original = $this->getQuestion($id);
        $original['text'] = ($original['text'] ?? '') . ' (کپی)';
        $original['sortOrder'] = ((int) ($original['sortOrder'] ?? 0)) + 1;
        unset($original['id']);
        return $this->saveQuestion($original);
    }

    public function deleteQuestion(int $id): void
    {
        $stmt = $this->db->prepare('DELETE FROM law_game_questions WHERE id = :id');
        $stmt->execute(['id' => $id]);
    }

    public function reorderQuestions(int $levelId, array $orderedIds): void
    {
        $stmt = $this->db->prepare(
            'UPDATE law_game_questions SET sort_order = :sort_order WHERE id = :id AND level_id = :level_id'
        );
        foreach (array_values($orderedIds) as $index => $qid) {
            $stmt->execute([
                'sort_order' => $index + 1,
                'id' => (int) $qid,
                'level_id' => $levelId,
            ]);
        }
    }

    public function saveBadge(array $input, ?int $id = null): array
    {
        $slug = trim((string) ($input['slug'] ?? ''));
        $title = trim((string) ($input['title'] ?? ''));
        if ($slug === '' || $title === '') {
            throw new RuntimeException('VALIDATION');
        }
        $rule = $input['rule'] ?? ['type' => 'levels_completed', 'min' => 1];
        $fields = [
            'slug' => $slug,
            'title' => $title,
            'description' => (string) ($input['description'] ?? ''),
            'icon' => (string) ($input['icon'] ?? 'emoji_events'),
            'rule_json' => json_encode($rule, JSON_UNESCAPED_UNICODE),
            'xp_bonus' => (int) ($input['xpBonus'] ?? 0),
            'is_active' => !empty($input['isActive']) ? 1 : 0,
        ];
        if ($id === null) {
            $stmt = $this->db->prepare(
                'INSERT INTO law_game_badges (slug, title, description, icon, rule_json, xp_bonus, is_active)
                 VALUES (:slug, :title, :description, :icon, :rule_json, :xp_bonus, :is_active)'
            );
            $stmt->execute($fields);
            $id = (int) $this->db->lastInsertId();
        } else {
            $fields['id'] = $id;
            $stmt = $this->db->prepare(
                'UPDATE law_game_badges SET
                    slug=:slug, title=:title, description=:description, icon=:icon,
                    rule_json=:rule_json, xp_bonus=:xp_bonus, is_active=:is_active
                 WHERE id=:id'
            );
            $stmt->execute($fields);
        }
        return ['id' => $id];
    }

    private function listBadges(): array
    {
        if (!$this->tableExists('law_game_badges')) {
            return [];
        }
        $rows = $this->db->query('SELECT * FROM law_game_badges ORDER BY id ASC')->fetchAll() ?: [];
        return array_map(static function (array $b): array {
            return [
                'id' => (int) $b['id'],
                'slug' => (string) $b['slug'],
                'title' => (string) $b['title'],
                'description' => (string) $b['description'],
                'icon' => (string) $b['icon'],
                'rule' => json_decode((string) $b['rule_json'], true) ?: [],
                'xpBonus' => (int) $b['xp_bonus'],
                'isActive' => (int) $b['is_active'] === 1,
            ];
        }, $rows);
    }

    private function analyticsSummary(): array
    {
        if (!$this->tableExists('law_game_attempts')) {
            return [
                'attempts' => 0,
                'completed' => 0,
                'avgCombo' => 0,
            ];
        }
        $attempts = (int) $this->db->query('SELECT COUNT(*) FROM law_game_attempts')->fetchColumn();
        $completed = (int) $this->db->query("SELECT COUNT(*) FROM law_game_attempts WHERE status='completed'")->fetchColumn();
        $avgCombo = (float) $this->db->query('SELECT COALESCE(AVG(combo_max),0) FROM law_game_attempts')->fetchColumn();
        return [
            'attempts' => $attempts,
            'completed' => $completed,
            'avgCombo' => round($avgCombo, 1),
        ];
    }

    /** @param array<string,mixed> $q */
    private function serializeQuestionAdmin(array $q): array
    {
        $qid = (int) $q['id'];
        $payload = [];
        if (!empty($q['payload_json'])) {
            $decoded = json_decode((string) $q['payload_json'], true);
            if (is_array($decoded)) {
                $payload = $decoded;
            }
        }
        $options = [];
        $optStmt = $this->db->prepare(
            'SELECT id, label, is_correct, sort_order FROM law_game_question_options
             WHERE question_id = :qid ORDER BY sort_order ASC, id ASC'
        );
        $optStmt->execute(['qid' => $qid]);
        foreach ($optStmt->fetchAll() ?: [] as $opt) {
            $options[] = [
                'id' => (int) $opt['id'],
                'label' => (string) $opt['label'],
                'isCorrect' => (int) $opt['is_correct'] === 1,
                'sortOrder' => (int) $opt['sort_order'],
            ];
        }
        $correctKey = $this->lawGame->answerKeyForQuestion($qid);

        return [
            'id' => $qid,
            'levelId' => (int) $q['level_id'],
            'type' => (string) ($q['question_type'] ?? 'multiple_choice'),
            'text' => (string) $q['question_text'],
            'prompt' => (string) $q['question_text'],
            'explanation' => (string) ($q['explanation'] ?? ''),
            'help' => $q['hint'] ?? null,
            'payload' => $payload === [] ? new \stdClass() : $payload,
            'options' => $options,
            'correctKey' => $correctKey,
            'difficulty' => (int) ($q['difficulty'] ?? 1),
            'baseXp' => (int) ($q['base_xp'] ?? 10),
            'lawName' => $q['law_name'] ?? null,
            'lawArticle' => $q['law_article'] ?? null,
            'sourceNote' => $q['source_note'] ?? null,
            'sourceUrl' => $q['source_url'] ?? null,
            'sortOrder' => (int) ($q['sort_order'] ?? 0),
            'isActive' => (int) ($q['is_active'] ?? 1) === 1,
        ];
    }

    /** @param list<mixed> $options */
    private function syncOptions(int $questionId, string $type, array $options, ?array &$correctKey): void
    {
        $optionTypes = [
            'multiple_choice', 'true_false', 'scenario', 'multi_select', 'fill_blank',
        ];
        $this->db->prepare('DELETE FROM law_game_question_options WHERE question_id = :qid')
            ->execute(['qid' => $questionId]);

        if (!in_array($type, $optionTypes, true) || $options === []) {
            return;
        }

        $insert = $this->db->prepare(
            'INSERT INTO law_game_question_options (question_id, label, is_correct, sort_order)
             VALUES (:qid, :label, :is_correct, :sort_order)'
        );
        $correctOptionId = null;
        $correctOptionIds = [];
        foreach (array_values($options) as $index => $option) {
            if (!is_array($option)) {
                continue;
            }
            $label = trim((string) ($option['label'] ?? ''));
            if ($label === '') {
                continue;
            }
            $isCorrect = !empty($option['isCorrect']) ? 1 : 0;
            $insert->execute([
                'qid' => $questionId,
                'label' => $label,
                'is_correct' => $isCorrect,
                'sort_order' => (int) ($option['sortOrder'] ?? $index + 1),
            ]);
            $newId = (int) $this->db->lastInsertId();
            if ($isCorrect === 1) {
                $correctOptionId ??= $newId;
                $correctOptionIds[] = $newId;
            }
        }

        if ($type === 'multi_select' && $correctOptionIds !== []) {
            $correctKey = ['optionIds' => $correctOptionIds];
        } elseif ($correctOptionId !== null && ($type === 'multiple_choice' || $type === 'true_false' || $type === 'scenario' || $type === 'fill_blank')) {
            if ($type === 'fill_blank') {
                // keep text correct if provided; also map option
                $label = null;
                foreach ($options as $option) {
                    if (is_array($option) && !empty($option['isCorrect'])) {
                        $label = (string) ($option['label'] ?? '');
                        break;
                    }
                }
                $correctKey = ['correct' => $label ?? '', 'optionId' => $correctOptionId];
            } else {
                $correctKey = ['optionId' => $correctOptionId];
            }
        }
    }

    private function upsertAnswerKey(int $questionId, array $correctKey): void
    {
        $stmt = $this->db->prepare(
            'INSERT INTO law_game_answer_keys (question_id, correct_payload_json)
             VALUES (:qid, :payload)
             ON DUPLICATE KEY UPDATE correct_payload_json = VALUES(correct_payload_json)'
        );
        $stmt->execute([
            'qid' => $questionId,
            'payload' => json_encode($correctKey, JSON_UNESCAPED_UNICODE),
        ]);
    }

    private function tableExists(string $table): bool
    {
        $stmt = $this->db->prepare(
            'SELECT COUNT(*) FROM information_schema.TABLES
             WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = :t'
        );
        $stmt->execute(['t' => $table]);
        return (int) $stmt->fetchColumn() > 0;
    }
}
