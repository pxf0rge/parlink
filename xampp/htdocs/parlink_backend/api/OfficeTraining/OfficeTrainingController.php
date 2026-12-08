<?php

declare(strict_types=1);

namespace Parlink\Api\OfficeTraining;

use Parlink\Core\Response;
use Parlink\Services\OfficeTrainingService;
use Parlink\Utils\Request;
use RuntimeException;

/**
 * آموزش مسئولان دفتر — فهرست درس‌ها، تکمیل و ساخت آموزش جدید توسط نماینده.
 */
final class OfficeTrainingController
{
    public function __construct(private readonly OfficeTrainingService $trainings)
    {
    }

    public function index(array $user): void
    {
        try {
            $audience = Request::query('target_audience') ?: Request::query('audience');
            Response::success(['trainings' => $this->trainings->listFor((int) $user['id'], $audience)]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function show(array $user, string $id): void
    {
        try {
            Response::success(['training' => $this->trainings->detail((int) $user['id'], (int) $id)]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function complete(array $user, string $id): void
    {
        try {
            Response::success([
                'training' => $this->trainings->markCompleted((int) $user['id'], (int) $id),
            ]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function create(array $user): void
    {
        try {
            $this->ensureRepresentative($user);
            Response::success([
                'training' => $this->trainings->create((int) $user['id'], Request::jsonBody()),
            ], 201);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    private function ensureRepresentative(array $user): void
    {
        $role = (string) ($user['role'] ?? '');
        if ($role !== 'representative' && $role !== 'admin') {
            Response::error('FORBIDDEN', 'این بخش مخصوص نمایندگان است.', 403);
        }
    }

    private function fail(RuntimeException $e): void
    {
        $map = [
            'TRAINING_NOT_FOUND' => [404, 'درس آموزشی یافت نشد.'],
            'VALIDATION_EMPTY' => [422, 'عنوان آموزش نمی‌تواند خالی باشد.'],
        ];
        [$status, $message] = $map[$e->getMessage()] ?? [400, 'درخواست ناموفق بود.'];
        Response::error($e->getMessage(), $message, $status);
    }
}
