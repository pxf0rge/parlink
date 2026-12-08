<?php

declare(strict_types=1);

namespace Parlink\Services;

use Parlink\Models\RepGamification;
use RuntimeException;

final class RepGamificationService
{
    public function __construct(private readonly RepGamification $gamification)
    {
    }

    public function submitFeedback(int $userId, int $repId, array $payload): array
    {
        $rating = (int) ($payload['rating'] ?? 0);
        if ($rating < 1 || $rating > 5) {
            throw new RuntimeException('INVALID_RATING');
        }

        $tags = isset($payload['tags']) && is_array($payload['tags']) ? $payload['tags'] : [];
        $comment = isset($payload['comment']) ? trim((string) $payload['comment']) : null;
        $interactionType = (string) ($payload['interactionType'] ?? 'chat');
        $interactionId = isset($payload['interactionId']) ? (string) $payload['interactionId'] : null;

        $id = $this->gamification->submitFeedback(
            $userId,
            $repId,
            $rating,
            $tags,
            $comment,
            $interactionType,
            $interactionId
        );

        return [
            'feedbackId' => $id,
            'message' => 'نظر و امتیاز شما با موفقیت ثبت شد.',
        ];
    }

    public function getScoreboard(int $page = 1, int $perPage = 20, ?int $provinceId = null): array
    {
        return $this->gamification->getScoreboard($page, $perPage, $provinceId);
    }

    public function getProfile(int $repId): array
    {
        $data = $this->gamification->getRepGamificationProfile($repId);
        if ($data === null) {
            throw new RuntimeException('REPRESENTATIVE_NOT_FOUND');
        }
        return ['gamification' => $data];
    }

    public function recalculate(): void
    {
        $this->gamification->recalculateAllRanks();
    }
}
