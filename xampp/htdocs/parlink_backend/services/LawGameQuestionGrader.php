<?php

declare(strict_types=1);

namespace Parlink\Services;

/**
 * Server-side multi-type answer grader. Correct keys never leave this layer on GET.
 */
final class LawGameQuestionGrader
{
    /**
     * @param array<string,mixed> $question row
     * @param array<string,mixed>|null $correctPayload
     * @param array<string,mixed> $value user answer value
     */
    public function grade(array $question, ?array $correctPayload, array $value, string $type): array
    {
        if ($correctPayload === null) {
            return [
                'isCorrect' => false,
                'correctReveal' => null,
            ];
        }

        $type = strtolower(trim($type !== '' ? $type : (string) ($question['question_type'] ?? 'multiple_choice')));
        $isCorrect = match ($type) {
            'multiple_choice', 'true_false', 'scenario', 'mcq', 'single' => $this->gradeOption($correctPayload, $value),
            'multi_select', 'multi' => $this->gradeMultiOption($correctPayload, $value),
            'dial', 'slider' => $this->gradeNumber($correctPayload, $value),
            'fill_blank', 'blank' => $this->gradeText($correctPayload, $value),
            'ranking', 'ordering', 'sequence' => $this->gradeOrder($correctPayload, $value),
            'matching', 'match' => $this->gradeMatching($correctPayload, $value),
            'find_mistake', 'mistake' => $this->gradeSegment($correctPayload, $value),
            'memory_match', 'memory' => $this->gradeMemory($correctPayload, $value),
            default => $this->gradeOption($correctPayload, $value),
        };

        return [
            'isCorrect' => $isCorrect,
            'correctReveal' => $this->reveal($type, $correctPayload),
        ];
    }

    /** @param array<string,mixed> $correctPayload */
    private function gradeOption(array $correctPayload, array $value): bool
    {
        $expected = (int) ($correctPayload['optionId'] ?? $correctPayload['correctOptionId'] ?? 0);
        $actual = (int) ($value['optionId'] ?? 0);
        return $expected > 0 && $actual === $expected;
    }

    /** @param array<string,mixed> $correctPayload */
    private function gradeMultiOption(array $correctPayload, array $value): bool
    {
        $expected = array_map('intval', (array) ($correctPayload['optionIds'] ?? []));
        $actual = array_map('intval', (array) ($value['optionIds'] ?? []));
        sort($expected);
        sort($actual);
        return $expected !== [] && $expected === $actual;
    }

    /** @param array<string,mixed> $correctPayload */
    private function gradeNumber(array $correctPayload, array $value): bool
    {
        $expected = (float) ($correctPayload['correctValue'] ?? $correctPayload['selected'] ?? 0);
        $tolerance = (float) ($correctPayload['tolerance'] ?? 0);
        $actual = (float) ($value['selected'] ?? $value['value'] ?? NAN);
        if (is_nan($actual)) {
            return false;
        }
        return abs($actual - $expected) <= $tolerance;
    }

    /** @param array<string,mixed> $correctPayload */
    private function gradeText(array $correctPayload, array $value): bool
    {
        $expected = $this->normalize((string) ($correctPayload['correct'] ?? $correctPayload['text'] ?? ''));
        $actual = $this->normalize((string) ($value['text'] ?? $value['selected'] ?? ''));
        return $expected !== '' && $expected === $actual;
    }

    /** @param array<string,mixed> $correctPayload */
    private function gradeOrder(array $correctPayload, array $value): bool
    {
        $expected = array_map('strval', (array) ($correctPayload['correctOrder'] ?? []));
        $actual = array_map('strval', (array) ($value['orderedIds'] ?? []));
        return $expected !== [] && $expected === $actual;
    }

    /** @param array<string,mixed> $correctPayload */
    private function gradeMatching(array $correctPayload, array $value): bool
    {
        $expected = (array) ($correctPayload['pairs'] ?? $correctPayload['correctPairs'] ?? []);
        $actual = (array) ($value['pairs'] ?? []);
        if ($expected === [] || count($expected) !== count($actual)) {
            return false;
        }
        foreach ($expected as $left => $right) {
            if (!array_key_exists((string) $left, $actual) || (string) $actual[(string) $left] !== (string) $right) {
                return false;
            }
        }
        return true;
    }

    /** @param array<string,mixed> $correctPayload */
    private function gradeSegment(array $correctPayload, array $value): bool
    {
        $expected = (string) ($correctPayload['segmentId'] ?? $correctPayload['mistakeId'] ?? '');
        $actual = (string) ($value['segmentId'] ?? '');
        return $expected !== '' && $expected === $actual;
    }

    /** @param array<string,mixed> $correctPayload */
    private function gradeMemory(array $correctPayload, array $value): bool
    {
        $expected = array_map('strval', (array) ($correctPayload['matchedPairIds'] ?? $correctPayload['pairIds'] ?? []));
        $actual = array_map('strval', (array) ($value['matchedPairIds'] ?? []));
        sort($expected);
        sort($actual);
        return $expected !== [] && $expected === $actual;
    }

    /** @param array<string,mixed> $correctPayload @return array<string,mixed> */
    private function reveal(string $type, array $correctPayload): array
    {
        return match ($type) {
            'multiple_choice', 'true_false', 'scenario', 'mcq', 'single' => [
                'optionId' => (int) ($correctPayload['optionId'] ?? $correctPayload['correctOptionId'] ?? 0),
            ],
            'multi_select', 'multi' => [
                'optionIds' => array_map('intval', (array) ($correctPayload['optionIds'] ?? [])),
            ],
            'dial', 'slider' => [
                'correctValue' => (float) ($correctPayload['correctValue'] ?? $correctPayload['selected'] ?? 0),
            ],
            'fill_blank', 'blank' => [
                'correct' => (string) ($correctPayload['correct'] ?? $correctPayload['text'] ?? ''),
            ],
            'ranking', 'ordering', 'sequence' => [
                'correctOrder' => array_map('strval', (array) ($correctPayload['correctOrder'] ?? [])),
            ],
            'matching', 'match' => [
                'pairs' => (array) ($correctPayload['pairs'] ?? $correctPayload['correctPairs'] ?? []),
            ],
            'find_mistake', 'mistake' => [
                'segmentId' => (string) ($correctPayload['segmentId'] ?? $correctPayload['mistakeId'] ?? ''),
            ],
            'memory_match', 'memory' => [
                'matchedPairIds' => array_map('strval', (array) ($correctPayload['matchedPairIds'] ?? $correctPayload['pairIds'] ?? [])),
            ],
            default => $correctPayload,
        };
    }

    private function normalize(string $value): string
    {
        $value = trim($value);
        $value = str_replace(['ي', 'ك'], ['ی', 'ک'], $value);
        return $value;
    }
}
