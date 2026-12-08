<?php

declare(strict_types=1);

namespace Parlink\Api\Points;

use Parlink\Core\Response;
use Parlink\Services\PointsService;
use RuntimeException;

final class PointsController
{
    public function __construct(private readonly PointsService $points)
    {
    }

    public function balance(array $user): void
    {
        try {
            Response::success(['points' => $this->points->balance((int) $user['id'], true)]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function ledger(array $user): void
    {
        try {
            Response::success($this->points->ledger((int) $user['id']));
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function offers(array $user): void
    {
        try {
            Response::success($this->points->listOffers());
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function redeem(array $user, string $offerId): void
    {
        try {
            Response::success($this->points->redeem((int) $user['id'], $offerId));
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function redemptions(array $user): void
    {
        try {
            Response::success($this->points->myRedemptions((int) $user['id']));
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function adminListOffers(): void
    {
        try {
            Response::success($this->points->listOffers());
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function adminUpsertOffer(): void
    {
        try {
            $body = \Parlink\Utils\Request::jsonBody();
            if (empty($body['id']) || empty($body['title']) || !isset($body['points_cost'])) {
                throw new RuntimeException('VALIDATION_EMPTY');
            }
            $this->points->upsertOffer($body);
            Response::success(['message' => 'پاداش با موفقیت ذخیره شد.']);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function adminToggleOffer(string $offerId): void
    {
        try {
            $body = \Parlink\Utils\Request::jsonBody();
            $available = isset($body['available']) ? (int) $body['available'] : 1;
            $this->points->toggleOffer($offerId, $available);
            Response::success(['message' => 'وضعیت پاداش به‌روز شد.']);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function adminCredit(): void
    {
        try {
            $body = \Parlink\Utils\Request::jsonBody();
            $userId = (int) ($body['user_id'] ?? 0);
            $amount = (int) ($body['amount'] ?? 0);
            $reason = (string) ($body['reason'] ?? 'admin_bonus');
            if ($userId <= 0 || $amount === 0) {
                throw new RuntimeException('VALIDATION_EMPTY');
            }
            $res = $this->points->credit($userId, $amount, $reason, 'admin', 'manual');
            Response::success($res);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }


    private function fail(RuntimeException $e): void
    {
        $map = [
            'INSUFFICIENT_POINTS' => [400, 'امتیاز کافی نیست.'],
            'REWARD_NOT_FOUND' => [404, 'جایزه یافت نشد.'],
            'REWARD_UNAVAILABLE' => [400, 'این جایزه فعلاً فعال نیست.'],
            'REWARD_INVALID' => [400, 'جایزه نامعتبر است.'],
            'SERVER_ERROR' => [500, 'خطای سرور.'],
        ];
        [$status, $message] = $map[$e->getMessage()] ?? [400, 'درخواست ناموفق بود.'];
        Response::error($e->getMessage(), $message, $status);
    }
}
