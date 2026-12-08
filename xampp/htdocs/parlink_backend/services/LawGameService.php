<?php

declare(strict_types=1);

namespace Parlink\Services;

use Parlink\Models\LawGame;
use RuntimeException;

final class LawGameService
{
    private const COMBO_BONUS_PER_STEP = 2;

    private readonly LawGameQuestionGrader $grader;

    public function __construct(
        private readonly LawGame $lawGame,
        private readonly ?PointsService $points = null,
    ) {
        $this->grader = new LawGameQuestionGrader();
    }

    public function overview(int $userId): array
    {
        $stats = $this->lawGame->getUserStats($userId);
        $progressMap = $this->lawGame->progressMapForUser($userId);
        $categories = [];

        foreach ($this->lawGame->listCategories() as $category) {
            $levels = $this->lawGame->levelsForCategory((int) $category['id']);
            $resolved = $this->resolveLevelStatuses($userId, $levels, $progressMap);
            $completed = count(array_filter($resolved, static fn (array $l): bool => $l['status'] === 'completed'));
            $categories[] = [
                'id' => (int) $category['id'],
                'slug' => (string) $category['slug'],
                'title' => (string) $category['title'],
                'description' => (string) $category['description'],
                'icon' => (string) $category['icon'],
                'colorHex' => (string) $category['color_hex'],
                'levelCount' => count($resolved),
                'completedCount' => $completed,
                'progressPercent' => count($resolved) > 0
                    ? (int) round(($completed / count($resolved)) * 100)
                    : 0,
            ];
        }

        $daily = $this->lawGame->getDailyLaw();
        $totalXp = (int) ($stats['total_xp'] ?? 0);
        $badges = array_map(static function (array $b): array {
            return [
                'id' => (int) $b['id'],
                'slug' => (string) $b['slug'],
                'title' => (string) $b['title'],
                'description' => (string) $b['description'],
                'icon' => (string) $b['icon'],
                'earnedAt' => (string) ($b['earned_at'] ?? ''),
            ];
        }, $this->lawGame->badgesForUser($userId));

        return [
            'stats' => [
                'totalXp' => $totalXp,
                'level' => $this->computeLevel($totalXp),
                'levelTitle' => $this->levelTitle($totalXp),
                'xpToNextLevel' => $this->xpToNextLevel($totalXp),
                'currentStreak' => (int) ($stats['current_streak'] ?? 0),
                'longestStreak' => (int) ($stats['longest_streak'] ?? 0),
                'completedLevels' => $this->lawGame->countCompletedLevels($userId),
                'badgeCount' => count($badges),
            ],
            'badges' => $badges,
            'dailyLaw' => $daily === null ? null : [
                'title' => (string) $daily['title'],
                'summary' => (string) $daily['summary'],
                'route' => (string) $daily['link_route'],
            ],
            'categories' => $categories,
        ];
    }

    public function categoryDetail(int $userId, int $categoryId): array
    {
        $category = $this->lawGame->findCategory($categoryId);
        if ($category === null) {
            throw new RuntimeException('CATEGORY_NOT_FOUND');
        }

        $levels = $this->lawGame->levelsForCategory($categoryId);
        $progressMap = $this->lawGame->progressMapForUser($userId);
        $resolved = $this->resolveLevelStatuses($userId, $levels, $progressMap);

        return [
            'category' => [
                'id' => (int) $category['id'],
                'slug' => (string) $category['slug'],
                'title' => (string) $category['title'],
                'description' => (string) $category['description'],
                'icon' => (string) $category['icon'],
                'colorHex' => (string) $category['color_hex'],
                'levelCount' => count($resolved),
                'completedCount' => count(array_filter($resolved, static fn (array $l): bool => $l['status'] === 'completed')),
                'progressPercent' => 0,
            ],
            'levels' => $resolved,
        ];
    }

    public function levelDetail(int $userId, int $levelId): array
    {
        $level = $this->lawGame->findLevel($levelId);
        if ($level === null) {
            throw new RuntimeException('LEVEL_NOT_FOUND');
        }

        $this->assertLevelUnlocked($userId, $level);

        $questions = [];
        foreach ($this->lawGame->questionsForLevel($levelId) as $question) {
            $questions[] = $this->serializeQuestionPublic($question);
        }

        $progress = $this->lawGame->getProgress($userId, $levelId);
        if ($progress === null || $progress['status'] === 'available') {
            $this->lawGame->upsertProgress($userId, $levelId, ['status' => 'in_progress']);
        }
        $this->lawGame->createAttempt($userId, $levelId);

        $current = $this->currentLevelStatus($userId, $level);

        return [
            'level' => [
                'id' => $levelId,
                'title' => (string) $level['title'],
                'lessonText' => (string) $level['lesson_text'],
                'xpReward' => (int) $level['xp_reward'],
                'status' => $current,
                'categoryId' => (int) $level['category_id'],
                'categoryTitle' => (string) $level['category_title'],
            ],
            'questions' => $questions,
            'progress' => $this->decodeProgress($progress),
        ];
    }

    public function checkAnswer(int $userId, int $levelId, array $input): array
    {
        $level = $this->lawGame->findLevel($levelId);
        if ($level === null) {
            throw new RuntimeException('LEVEL_NOT_FOUND');
        }
        $this->assertLevelUnlocked($userId, $level);

        $questionId = (int) ($input['questionId'] ?? 0);
        $question = $this->lawGame->findQuestion($questionId);
        if ($question === null || (int) $question['level_id'] !== $levelId) {
            throw new RuntimeException('QUESTION_NOT_FOUND');
        }

        $type = (string) ($input['type'] ?? $question['question_type'] ?? 'multiple_choice');
        $value = $this->normalizeAnswerValue($input);
        $key = $this->lawGame->answerKeyForQuestion($questionId);
        $graded = $this->grader->grade($question, $key, $value, $type);

        return [
            'questionId' => $questionId,
            'type' => $type,
            'isCorrect' => (bool) $graded['isCorrect'],
            'explanation' => (string) ($question['explanation'] ?? ''),
            'lawName' => $question['law_name'] ?? null,
            'lawArticle' => $question['law_article'] ?? null,
            'sourceNote' => $question['source_note'] ?? null,
            'sourceUrl' => $question['source_url'] ?? null,
            'correctReveal' => $graded['correctReveal'],
            'baseXp' => (int) ($question['base_xp'] ?? 10),
            'difficulty' => (int) ($question['difficulty'] ?? 1),
        ];
    }

    public function submitAnswers(int $userId, int $levelId, array $input): array
    {
        $level = $this->lawGame->findLevel($levelId);
        if ($level === null) {
            throw new RuntimeException('LEVEL_NOT_FOUND');
        }
        $this->assertLevelUnlocked($userId, $level);

        $phase = (string) ($input['phase'] ?? 'first');
        if (!in_array($phase, ['first', 'review'], true)) {
            throw new RuntimeException('INVALID_PHASE');
        }

        $answers = $input['answers'] ?? [];
        if (!is_array($answers) || $answers === []) {
            throw new RuntimeException('ANSWERS_REQUIRED');
        }

        $questions = $this->lawGame->questionsForLevel($levelId);
        $questionsById = [];
        foreach ($questions as $question) {
            $questionsById[(int) $question['id']] = $question;
        }

        $answerPayloads = [];
        foreach ($answers as $answer) {
            if (!is_array($answer)) {
                continue;
            }
            $qid = (int) ($answer['questionId'] ?? 0);
            if ($qid <= 0 || !isset($questionsById[$qid])) {
                continue;
            }
            $answerPayloads[$qid] = [
                'type' => (string) ($answer['type'] ?? $questionsById[$qid]['question_type'] ?? 'multiple_choice'),
                'value' => $this->normalizeAnswerValue($answer),
            ];
        }

        if ($answerPayloads === []) {
            throw new RuntimeException('ANSWERS_REQUIRED');
        }

        $progress = $this->lawGame->getProgress($userId, $levelId);
        $alreadyCompleted = $progress !== null && ($progress['status'] ?? '') === 'completed';

        if ($phase === 'review') {
            return $this->submitReviewPhase(
                $userId,
                $levelId,
                $level,
                $questionsById,
                $answerPayloads,
                $progress,
                $alreadyCompleted
            );
        }

        $results = [];
        $wrongQuestionIds = [];
        $combo = 0;
        $comboMax = 0;
        $questionXp = 0;

        foreach ($questionsById as $qid => $question) {
            $payload = $answerPayloads[$qid] ?? null;
            $type = (string) ($payload['type'] ?? $question['question_type'] ?? 'multiple_choice');
            $value = $payload['value'] ?? [];
            $key = $this->lawGame->answerKeyForQuestion($qid);
            $graded = $this->grader->grade($question, $key, $value, $type);
            $isCorrect = (bool) $graded['isCorrect'];
            if ($isCorrect) {
                $combo++;
                $comboMax = max($comboMax, $combo);
                $base = (int) ($question['base_xp'] ?? 10);
                $diff = max(1, (int) ($question['difficulty'] ?? 1));
                $questionXp += (int) round($base * (1 + ($diff - 1) * 0.25));
                $questionXp += max(0, $combo - 1) * self::COMBO_BONUS_PER_STEP;
            } else {
                $combo = 0;
                $wrongQuestionIds[] = $qid;
            }
            $results[] = [
                'questionId' => $qid,
                'type' => $type,
                'isCorrect' => $isCorrect,
                'explanation' => (string) ($question['explanation'] ?? ''),
                'lawName' => $question['law_name'] ?? null,
                'lawArticle' => $question['law_article'] ?? null,
                'sourceNote' => $question['source_note'] ?? null,
                'correctReveal' => $graded['correctReveal'],
                'selectedValue' => $value,
            ];
        }

        $storedAnswers = [];
        foreach ($answerPayloads as $qid => $payload) {
            $storedAnswers[(string) $qid] = $payload;
        }

        $this->lawGame->upsertProgress($userId, $levelId, [
            'status' => 'in_progress',
            'first_answers' => json_encode($storedAnswers, JSON_UNESCAPED_UNICODE),
        ]);

        if ($wrongQuestionIds === []) {
            return $this->completeLevel(
                $userId,
                $levelId,
                $level,
                $results,
                $storedAnswers,
                $questionXp,
                $comboMax,
                $alreadyCompleted,
                false
            );
        }

        $attemptId = $this->lawGame->createAttempt($userId, $levelId);
        $this->lawGame->finishAttempt(
            $attemptId,
            'needs_review',
            count($results) - count($wrongQuestionIds),
            count($wrongQuestionIds),
            $comboMax,
            0
        );

        return [
            'phase' => 'first',
            'completed' => false,
            'needsReview' => true,
            'results' => $results,
            'wrongQuestionIds' => $wrongQuestionIds,
            'xpEarned' => 0,
            'comboMax' => $comboMax,
            'practiceOnly' => $alreadyCompleted,
        ];
    }

    /**
     * @param array<int,array<string,mixed>> $questionsById
     * @param array<int,array{type:string,value:array<string,mixed>}> $answerPayloads
     */
    private function submitReviewPhase(
        int $userId,
        int $levelId,
        array $level,
        array $questionsById,
        array $answerPayloads,
        ?array $progress,
        bool $alreadyCompleted,
    ): array {
        $firstRaw = $this->decodeJsonFlexible($progress['first_answers'] ?? null);
        $wrongQuestionIds = [];
        foreach ($questionsById as $qid => $question) {
            $first = $firstRaw[(string) $qid] ?? $firstRaw[$qid] ?? null;
            $type = (string) ($question['question_type'] ?? 'multiple_choice');
            $value = is_array($first) ? ($first['value'] ?? $this->legacyValueFromScalar($first)) : [];
            if (is_array($first) && isset($first['type'])) {
                $type = (string) $first['type'];
            }
            $key = $this->lawGame->answerKeyForQuestion($qid);
            $graded = $this->grader->grade($question, $key, is_array($value) ? $value : [], $type);
            if (!(bool) $graded['isCorrect']) {
                $wrongQuestionIds[] = $qid;
            }
        }

        $results = [];
        $combo = 0;
        $comboMax = 0;
        $questionXp = 0;

        // XP from first-pass corrects
        foreach ($questionsById as $qid => $question) {
            if (in_array($qid, $wrongQuestionIds, true)) {
                continue;
            }
            $base = (int) ($question['base_xp'] ?? 10);
            $diff = max(1, (int) ($question['difficulty'] ?? 1));
            $questionXp += (int) round($base * (1 + ($diff - 1) * 0.25));
        }

        foreach ($wrongQuestionIds as $qid) {
            $question = $questionsById[$qid];
            $payload = $answerPayloads[$qid] ?? null;
            $type = (string) ($payload['type'] ?? $question['question_type'] ?? 'multiple_choice');
            $value = $payload['value'] ?? [];
            $key = $this->lawGame->answerKeyForQuestion($qid);
            $graded = $this->grader->grade($question, $key, $value, $type);
            $isCorrect = (bool) $graded['isCorrect'];
            if ($isCorrect) {
                $combo++;
                $comboMax = max($comboMax, $combo);
                $base = (int) ($question['base_xp'] ?? 10);
                $diff = max(1, (int) ($question['difficulty'] ?? 1));
                $questionXp += (int) round($base * (1 + ($diff - 1) * 0.25));
            } else {
                $combo = 0;
            }
            $results[] = [
                'questionId' => $qid,
                'type' => $type,
                'isCorrect' => $isCorrect,
                'explanation' => (string) ($question['explanation'] ?? ''),
                'lawName' => $question['law_name'] ?? null,
                'lawArticle' => $question['law_article'] ?? null,
                'sourceNote' => $question['source_note'] ?? null,
                'correctReveal' => $graded['correctReveal'],
                'selectedValue' => $value,
            ];
        }

        $merged = $firstRaw;
        foreach ($answerPayloads as $qid => $payload) {
            $merged[(string) $qid] = $payload;
        }

        return $this->completeLevel(
            $userId,
            $levelId,
            $level,
            $results,
            $merged,
            $questionXp,
            $comboMax,
            $alreadyCompleted,
            true
        );
    }

    /**
     * @param list<array<string,mixed>> $results
     * @param array<string,mixed> $storedAnswers
     */
    private function completeLevel(
        int $userId,
        int $levelId,
        array $level,
        array $results,
        array $storedAnswers,
        int $questionXp,
        int $comboMax,
        bool $alreadyCompleted,
        bool $isReview,
    ): array {
        $levelXp = (int) $level['xp_reward'];
        $totalXp = $alreadyCompleted ? 0 : ($levelXp + $questionXp);

        if (!$alreadyCompleted) {
            $this->lawGame->upsertProgress($userId, $levelId, [
                'status' => 'completed',
                'review_answers' => json_encode($storedAnswers, JSON_UNESCAPED_UNICODE),
                'xp_earned' => $totalXp,
                'completed_at' => date('Y-m-d H:i:s'),
            ]);
            if ($totalXp > 0) {
                $this->lawGame->addXp($userId, $totalXp);
            }
            $this->lawGame->touchStreak($userId);
            $this->unlockNextLevel($userId, (int) $level['category_id'], $levelId);
        }

        $correctCount = count(array_filter($results, static fn (array $r): bool => !empty($r['isCorrect'])));
        $wrongCount = count($results) - $correctCount;
        $newBadges = $alreadyCompleted ? [] : $this->evaluateBadges($userId, $correctCount, $wrongCount === 0);

        $badgeXp = 0;
        foreach ($newBadges as $badge) {
            $badgeXp += (int) ($badge['xpBonus'] ?? 0);
        }
        if ($badgeXp > 0 && !$alreadyCompleted) {
            $this->lawGame->addXp($userId, $badgeXp);
            $totalXp += $badgeXp;
        }

        if (!$alreadyCompleted && $totalXp > 0 && $this->points !== null) {
            $this->points->creditLawGame($userId, $totalXp, $levelId);
        }

        $attemptId = $this->lawGame->createAttempt($userId, $levelId);
        $this->lawGame->finishAttempt(
            $attemptId,
            'completed',
            $correctCount,
            $wrongCount,
            $comboMax,
            $totalXp,
            null,
            ['practiceOnly' => $alreadyCompleted]
        );

        return [
            'phase' => $isReview ? 'review' : 'first',
            'completed' => true,
            'needsReview' => false,
            'results' => $results,
            'wrongQuestionIds' => [],
            'xpEarned' => $totalXp,
            'comboMax' => $comboMax,
            'practiceOnly' => $alreadyCompleted,
            'newBadges' => $newBadges,
            'stats' => $this->overview($userId)['stats'],
        ];
    }

    /** @return list<array<string,mixed>> */
    private function evaluateBadges(int $userId, int $correctInLevel, bool $perfect): array
    {
        $awarded = [];
        $completed = $this->lawGame->countCompletedLevels($userId);
        $stats = $this->lawGame->getUserStats($userId);
        $streak = (int) ($stats['current_streak'] ?? 0);

        foreach ($this->lawGame->listBadges() as $badge) {
            $rule = json_decode((string) ($badge['rule_json'] ?? '{}'), true);
            if (!is_array($rule)) {
                continue;
            }
            $type = (string) ($rule['type'] ?? '');
            $min = (int) ($rule['min'] ?? 1);
            $ok = match ($type) {
                'levels_completed' => $completed >= $min,
                'correct_in_level' => $correctInLevel >= $min,
                'perfect_level' => $perfect,
                'streak' => $streak >= $min,
                default => false,
            };
            if (!$ok) {
                continue;
            }
            if ($this->lawGame->awardBadge($userId, (int) $badge['id'])) {
                $awarded[] = [
                    'id' => (int) $badge['id'],
                    'slug' => (string) $badge['slug'],
                    'title' => (string) $badge['title'],
                    'description' => (string) $badge['description'],
                    'icon' => (string) $badge['icon'],
                    'xpBonus' => (int) ($badge['xp_bonus'] ?? 0),
                ];
            }
        }
        return $awarded;
    }

    /** @param array<string,mixed> $level */
    private function assertLevelUnlocked(int $userId, array $level): void
    {
        $status = $this->currentLevelStatus($userId, $level);
        if ($status === 'locked') {
            throw new RuntimeException('LEVEL_LOCKED');
        }
    }

    /** @param array<string,mixed> $level */
    private function currentLevelStatus(int $userId, array $level): string
    {
        $progressMap = $this->lawGame->progressMapForUser($userId);
        $levels = $this->lawGame->levelsForCategory((int) $level['category_id']);
        $resolved = $this->resolveLevelStatuses($userId, $levels, $progressMap);
        foreach ($resolved as $item) {
            if ($item['id'] === (int) $level['id']) {
                return (string) $item['status'];
            }
        }
        return 'locked';
    }

    /** @param array<string,mixed> $question */
    private function serializeQuestionPublic(array $question): array
    {
        $qid = (int) $question['id'];
        $type = (string) ($question['question_type'] ?? 'multiple_choice');
        $payload = [];
        if (!empty($question['payload_json'])) {
            $decoded = json_decode((string) $question['payload_json'], true);
            if (is_array($decoded)) {
                $payload = $decoded;
            }
        }

        $options = array_map(
            static fn (array $option): array => [
                'id' => (int) $option['id'],
                'label' => (string) $option['label'],
            ],
            $this->lawGame->optionsForQuestion($qid)
        );

        return [
            'id' => $qid,
            'type' => $type,
            'text' => (string) $question['question_text'],
            'prompt' => (string) $question['question_text'],
            'help' => $question['hint'] ?? null,
            'explanation' => null, // after answer only
            'options' => $options,
            // آرایه خالی PHP در JSON به [] تبدیل می‌شود؛ کلاینت انتظار object دارد
            'payload' => $payload === [] ? new \stdClass() : $payload,
            'difficulty' => (int) ($question['difficulty'] ?? 1),
            'baseXp' => (int) ($question['base_xp'] ?? 10),
            'lawName' => $question['law_name'] ?? null,
            'lawArticle' => $question['law_article'] ?? null,
            'sourceNote' => $question['source_note'] ?? null,
            'sourceUrl' => $question['source_url'] ?? null,
        ];
    }

    /** @param array<string,mixed> $answer @return array<string,mixed> */
    private function normalizeAnswerValue(array $answer): array
    {
        if (isset($answer['value']) && is_array($answer['value'])) {
            return $answer['value'];
        }
        // legacy: optionId at root
        if (isset($answer['optionId'])) {
            return ['optionId' => (int) $answer['optionId']];
        }
        if (isset($answer['optionIds']) && is_array($answer['optionIds'])) {
            return ['optionIds' => array_map('intval', $answer['optionIds'])];
        }
        if (isset($answer['selected'])) {
            return ['selected' => (float) $answer['selected']];
        }
        if (isset($answer['text'])) {
            return ['text' => (string) $answer['text']];
        }
        if (isset($answer['orderedIds']) && is_array($answer['orderedIds'])) {
            return ['orderedIds' => array_map('strval', $answer['orderedIds'])];
        }
        if (isset($answer['pairs']) && is_array($answer['pairs'])) {
            return ['pairs' => $answer['pairs']];
        }
        if (isset($answer['segmentId'])) {
            return ['segmentId' => (string) $answer['segmentId']];
        }
        if (isset($answer['matchedPairIds']) && is_array($answer['matchedPairIds'])) {
            return ['matchedPairIds' => array_map('strval', $answer['matchedPairIds'])];
        }
        return [];
    }

    /** @return array<string,mixed> */
    private function legacyValueFromScalar(mixed $first): array
    {
        if (is_int($first) || is_numeric($first)) {
            return ['optionId' => (int) $first];
        }
        return [];
    }

    private function unlockNextLevel(int $userId, int $categoryId, int $completedLevelId): void
    {
        $levels = $this->lawGame->levelsForCategory($categoryId);
        $found = false;
        foreach ($levels as $level) {
            $id = (int) $level['id'];
            if ($found) {
                $progress = $this->lawGame->getProgress($userId, $id);
                if ($progress === null || $progress['status'] === 'locked') {
                    $this->lawGame->upsertProgress($userId, $id, ['status' => 'available']);
                }
                break;
            }
            if ($id === $completedLevelId) {
                $found = true;
            }
        }
    }

    /**
     * @param list<array<string,mixed>> $levels
     * @param array<int,array<string,mixed>> $progressMap
     * @return list<array<string,mixed>>
     */
    private function resolveLevelStatuses(int $userId, array $levels, array $progressMap): array
    {
        $resolved = [];
        $previousCompleted = true;

        foreach ($levels as $index => $level) {
            $id = (int) $level['id'];
            $stored = $progressMap[$id] ?? null;
            $status = 'locked';

            if ($stored !== null) {
                $status = (string) $stored['status'];
            } elseif ($index === 0 || $previousCompleted) {
                $status = 'available';
                $this->lawGame->upsertProgress($userId, $id, ['status' => 'available']);
            }

            $previousCompleted = $status === 'completed';
            $resolved[] = [
                'id' => $id,
                'title' => (string) $level['title'],
                'sortOrder' => (int) $level['sort_order'],
                'xpReward' => (int) $level['xp_reward'],
                'status' => $status,
            ];
        }

        return $resolved;
    }

    private function decodeProgress(?array $progress): ?array
    {
        if ($progress === null) {
            return null;
        }

        return [
            'status' => (string) $progress['status'],
            'xpEarned' => (int) ($progress['xp_earned'] ?? 0),
            'firstAnswers' => $this->decodeJsonFlexible($progress['first_answers'] ?? null),
            'reviewAnswers' => $this->decodeJsonFlexible($progress['review_answers'] ?? null),
        ];
    }

    /** @return array<string,mixed> */
    private function decodeJsonFlexible(mixed $json): array
    {
        if (!is_string($json) || $json === '') {
            return [];
        }
        $decoded = json_decode($json, true);
        return is_array($decoded) ? $decoded : [];
    }

    private function computeLevel(int $xp): int
    {
        $thresholds = [0, 100, 250, 500, 900, 1400, 2000, 2800];
        $level = 1;
        foreach ($thresholds as $index => $threshold) {
            if ($xp >= $threshold) {
                $level = $index + 1;
            }
        }
        return min($level, count($thresholds));
    }

    private function levelTitle(int $xp): string
    {
        $level = $this->computeLevel($xp);
        return match ($level) {
            1 => 'شهروند تازه‌کار',
            2 => 'آگاه حقوقی',
            3 => 'مدافع قانون',
            4 => 'قانون‌شناس',
            5 => 'حامی عدالت',
            6 => 'استاد قوانین',
            7 => 'قهرمان مدنی',
            default => 'افسانه پارلینک',
        };
    }

    private function xpToNextLevel(int $xp): int
    {
        $thresholds = [100, 250, 500, 900, 1400, 2000, 2800, 4000];
        foreach ($thresholds as $threshold) {
            if ($xp < $threshold) {
                return $threshold - $xp;
            }
        }
        return 0;
    }
}
