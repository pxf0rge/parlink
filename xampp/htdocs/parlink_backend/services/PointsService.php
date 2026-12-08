<?php

declare(strict_types=1);

namespace Parlink\Services;

use Parlink\Models\LawGame;
use Parlink\Models\RewardOffer;
use Parlink\Models\UserPoints;
use RuntimeException;

final class PointsService
{
    public const REASON_LAW_GAME = 'law_game_level';
    public const REASON_PROFILE = 'profile_complete';
    public const REASON_SUGGESTION_PUBLISHED = 'suggestion_published';
    public const REASON_SUGGESTION_SUPPORT = 'suggestion_support';
    public const REASON_DAILY = 'daily_checkin';
    public const REASON_REDEEM = 'reward_redeem';

    private const PROFILE_BONUS = 50;
    private const SUGGESTION_PUBLISH_BONUS = 50;
    private const SUPPORT_BONUS = 3;
    private const SUPPORT_DAILY_CAP = 15;
    private const DAILY_BONUS = 5;

    public function __construct(
        private readonly UserPoints $points,
        private readonly RewardOffer $rewards,
        private readonly ?LawGame $lawGame = null,
    ) {
    }

    public function balance(int $userId, bool $claimDaily = true): array
    {
        $wallet = $this->points->ensureWallet($userId);
        $daily = null;
        if ($claimDaily) {
            $daily = $this->claimDaily($userId);
            if ($daily['applied']) {
                $wallet = $this->points->ensureWallet($userId);
            }
        }

        $badgeCount = 0;
        if ($this->lawGame !== null) {
            try {
                $badgeCount = count($this->lawGame->badgesForUser($userId));
            } catch (\Throwable) {
                $badgeCount = 0;
            }
        }

        return [
            'balance' => (int) $wallet['balance'],
            'lifetimeEarned' => (int) $wallet['lifetime_earned'],
            'lifetimeSpent' => (int) $wallet['lifetime_spent'],
            'badgeCount' => $badgeCount,
            'dailyCheckin' => $daily,
        ];
    }

    public function ledger(int $userId, int $limit = 30): array
    {
        return [
            'entries' => array_map(
                static fn (array $row): array => [
                    'id' => (int) $row['id'],
                    'delta' => (int) $row['delta'],
                    'balanceAfter' => (int) $row['balance_after'],
                    'reason' => (string) $row['reason'],
                    'refType' => $row['ref_type'],
                    'refId' => $row['ref_id'],
                    'createdAt' => (string) $row['created_at'],
                    'label' => self::reasonLabel((string) $row['reason']),
                ],
                $this->points->ledger($userId, $limit)
            ),
        ];
    }

    /** @return array{applied:bool,balance:int,delta:int} */
    public function credit(
        int $userId,
        int $amount,
        string $reason,
        ?string $refType = null,
        ?string $refId = null,
        ?array $meta = null,
    ): array {
        if ($amount <= 0) {
            $w = $this->points->ensureWallet($userId);
            return ['applied' => false, 'balance' => (int) $w['balance'], 'delta' => 0];
        }
        return $this->points->apply($userId, $amount, $reason, $refType, $refId, $meta);
    }

    public function creditLawGame(int $userId, int $xp, int $levelId): void
    {
        if ($xp <= 0) {
            return;
        }
        $this->credit($userId, $xp, self::REASON_LAW_GAME, 'level', (string) $levelId);
    }

    public function creditProfileComplete(int $userId): void
    {
        $this->credit($userId, self::PROFILE_BONUS, self::REASON_PROFILE, 'profile', 'complete');
    }

    public function creditSuggestionPublished(int $authorId, int $suggestionId): void
    {
        if ($authorId <= 0 || $suggestionId <= 0) {
            return;
        }
        $this->credit(
            $authorId,
            self::SUGGESTION_PUBLISH_BONUS,
            self::REASON_SUGGESTION_PUBLISHED,
            'suggestion',
            (string) $suggestionId
        );
    }

    public function creditSuggestionSupport(int $userId, int $suggestionId): void
    {
        if ($userId <= 0 || $suggestionId <= 0) {
            return;
        }
        $today = $this->points->sumTodayByReason($userId, self::REASON_SUGGESTION_SUPPORT);
        if ($today >= self::SUPPORT_DAILY_CAP) {
            return;
        }
        $remaining = self::SUPPORT_DAILY_CAP - $today;
        $amount = min(self::SUPPORT_BONUS, $remaining);
        $this->credit(
            $userId,
            $amount,
            self::REASON_SUGGESTION_SUPPORT,
            'suggestion',
            (string) $suggestionId
        );
    }

    /** @return array{applied:bool,balance:int,delta:int} */
    public function claimDaily(int $userId): array
    {
        $day = date('Y-m-d');
        return $this->credit($userId, self::DAILY_BONUS, self::REASON_DAILY, 'day', $day);
    }

    public function listOffers(): array
    {
        return [
            'offers' => array_map([$this, 'presentOffer'], $this->rewards->listAll()),
        ];
    }

    public function redeem(int $userId, string $offerId): array
    {
        $offer = $this->rewards->findById($offerId);
        if ($offer === null) {
            throw new RuntimeException('REWARD_NOT_FOUND');
        }
        if (!(int) ($offer['available'] ?? 0)) {
            throw new RuntimeException('REWARD_UNAVAILABLE');
        }
        $cost = (int) $offer['points_cost'];
        if ($cost <= 0) {
            throw new RuntimeException('REWARD_INVALID');
        }

        $code = $this->generateCode($offerId);
        $result = $this->points->apply(
            $userId,
            -$cost,
            self::REASON_REDEEM,
            'reward',
            $offerId . ':' . $code,
            ['offerId' => $offerId, 'code' => $code]
        );

        $redemptionId = $this->rewards->createRedemption($userId, $offerId, $cost, $code);

        return [
            'redemption' => [
                'id' => $redemptionId,
                'offerId' => $offerId,
                'offerTitle' => (string) $offer['title'],
                'pointsSpent' => $cost,
                'code' => $code,
                'status' => 'issued',
            ],
            'balance' => $result['balance'],
        ];
    }

    public function myRedemptions(int $userId): array
    {
        return [
            'redemptions' => array_map(
                static fn (array $r): array => [
                    'id' => (int) $r['id'],
                    'offerId' => (string) $r['offer_id'],
                    'offerTitle' => (string) $r['offer_title'],
                    'partnerLabel' => (string) $r['partner_label'],
                    'pointsSpent' => (int) $r['points_spent'],
                    'code' => (string) $r['redemption_code'],
                    'status' => (string) $r['status'],
                    'createdAt' => (string) $r['created_at'],
                ],
                $this->rewards->listRedemptions($userId)
            ),
        ];
    }

    private function presentOffer(array $row): array
    {
        return [
            'id' => (string) $row['id'],
            'title' => (string) $row['title'],
            'subtitle' => (string) $row['subtitle'],
            'partnerLabel' => (string) $row['partner_label'],
            'partner' => (string) $row['partner_key'],
            'pointsCost' => (int) $row['points_cost'],
            'badge' => (string) $row['badge'],
            'expiresInDays' => $row['expires_in_days'] !== null ? (int) $row['expires_in_days'] : null,
            'available' => (bool) $row['available'],
            'featured' => (bool) $row['featured'],
        ];
    }

    private function generateCode(string $offerId): string
    {
        $prefix = strtoupper(substr(preg_replace('/[^a-z0-9]/i', '', $offerId) ?: 'PRL', 0, 4));
        return sprintf(
            'PRL-%s-%s',
            $prefix,
            strtoupper(bin2hex(random_bytes(3)))
        );
    }

    public static function reasonLabel(string $reason): string
    {
        return match ($reason) {
            self::REASON_LAW_GAME => 'تکمیل مرحله بازی قوانین',
            self::REASON_PROFILE => 'تکمیل پروفایل',
            self::REASON_SUGGESTION_PUBLISHED => 'انتشار پیشنهاد',
            self::REASON_SUGGESTION_SUPPORT => 'حمایت از پیشنهاد مردمی',
            self::REASON_DAILY => 'ورود روزانه',
            self::REASON_REDEEM => 'دریافت جایزه',
            'legacy_xp_import' => 'انتقال امتیاز بازی',
            default => 'فعالیت پارلینک',
        };
    }

    public function upsertOffer(array $data): void
    {
        $this->rewards->upsertOffer($data);
    }

    public function toggleOffer(string $offerId, int $available): void
    {
        $this->rewards->toggleAvailable($offerId, $available);
    }
}

