<?php

declare(strict_types=1);

namespace Parlink\Services;

use Parlink\Models\OfficeTraining;
use RuntimeException;

/**
 * آموزش مسئولان دفتر — درس‌هایی که پارلینک یا خود نمایندگان می‌سازند.
 */
final class OfficeTrainingService
{
    public function __construct(private readonly OfficeTraining $trainings)
    {
    }

    /** @return list<array<string, mixed>> */
    public function listFor(int $userId, ?string $audience = null): array
    {
        $completed = $this->trainings->completedIdsForUser($userId);
        $items = [];
        foreach ($this->trainings->listAll($audience) as $row) {
            $row['completed'] = in_array((int) $row['id'], $completed, true);
            $items[] = $this->present($row);
        }
        return $items;
    }

    public function detail(int $userId, int $id): array
    {
        $training = $this->trainings->findById($id);
        if ($training === null) {
            throw new RuntimeException('TRAINING_NOT_FOUND');
        }
        $training['completed'] = in_array($id, $this->trainings->completedIdsForUser($userId), true);
        return $this->present($training);
    }

    public function markCompleted(int $userId, int $id): array
    {
        $training = $this->trainings->findById($id);
        if ($training === null) {
            throw new RuntimeException('TRAINING_NOT_FOUND');
        }
        $this->trainings->markCompleted($id, $userId);
        return $this->detail($userId, $id);
    }

    /** نماینده (یا ادمین) برای مسئولان دفتر آموزش جدید می‌سازد. */
    public function create(int $authorUserId, array $body): array
    {
        $title = trim((string) ($body['title'] ?? ''));
        if ($title === '') {
            throw new RuntimeException('VALIDATION_EMPTY');
        }

        $content = trim((string) ($body['content'] ?? ''));
        if ($content === '' && isset($body['steps']) && is_array($body['steps'])) {
            $parts = [];
            foreach ($body['steps'] as $step) {
                $line = trim((string) $step);
                if ($line !== '') {
                    $parts[] = $line;
                }
            }
            $content = implode("\n", $parts);
        }

        $id = $this->trainings->create([
            'title' => $title,
            'category' => trim((string) ($body['category'] ?? 'عمومی')) ?: 'عمومی',
            'summary' => trim((string) ($body['summary'] ?? '')),
            'content' => $content,
            'durationMin' => max(1, (int) ($body['durationMin'] ?? 15)),
            'target_audience' => $body['target_audience'] ?? $body['targetAudience'] ?? 'both',
            'authorUserId' => $authorUserId,
        ]);
        $row = $this->trainings->findById($id) ?? [];
        $row['completed'] = false;
        return $this->present($row);
    }

    /** @param array<string, mixed> $row */
    private function present(array $row): array
    {
        if ($row === []) {
            return [];
        }
        $content = (string) ($row['content'] ?? '');
        $steps = preg_split('/\r\n|\r|\n/', $content) ?: [];
        $steps = array_values(array_filter(array_map('trim', $steps), static fn ($s) => $s !== ''));

        return [
            'id' => (int) $row['id'],
            'title' => (string) ($row['title'] ?? ''),
            'category' => (string) ($row['category'] ?? 'عمومی'),
            'summary' => (string) ($row['summary'] ?? ''),
            'content' => $content,
            'steps' => $steps,
            'durationMin' => max(1, (int) ($row['duration_min'] ?? 15)),
            'targetAudience' => (string) ($row['target_audience'] ?? 'both'),
            'authorUserId' => isset($row['author_user_id']) && $row['author_user_id'] !== null
                ? (int) $row['author_user_id']
                : null,
            'authorLabel' => !empty($row['author_user_id']) ? 'نماینده' : 'تیم پارلینک',
            'completed' => !empty($row['completed']),
        ];
    }
}
