<?php

declare(strict_types=1);

namespace Parlink\Api\Representatives;

use Parlink\Core\Response;
use Parlink\Services\RepresentativeService;
use Parlink\Utils\Request;
use RuntimeException;

final class RepresentativesController
{
    public function __construct(
        private readonly array $config,
        private readonly RepresentativeService $representatives,
    ) {
    }

    public function index(?array $user = null): void
    {
        try {
            $page = (int) Request::query('page', 1);
            $perPage = (int) Request::query('perPage', 24);
            $query = Request::query('q');
            $province = Request::query('province');
            Response::success($this->representatives->list(
                $page,
                $perPage,
                is_string($query) ? $query : null,
                is_string($province) ? $province : null,
            ));
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    /** نمایندگان دارای اکانت فعال در پارلینک (نه کاتالوگ مجلس). */
    public function onParlink(?array $user = null): void
    {
        try {
            $page = (int) Request::query('page', 1);
            $perPage = (int) Request::query('perPage', 50);
            $query = Request::query('q');
            $province = Request::query('province');
            Response::success($this->representatives->listOnParlink(
                $page,
                $perPage,
                is_string($query) ? $query : null,
                is_string($province) ? $province : null,
                (int) ($user['id'] ?? 0) ?: null,
            ));
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function show(?array $user = null, string $id = ''): void
    {
        try {
            Response::success($this->representatives->show((int) $id));
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function sync(): void
    {
        $expected = (string) ($this->config['representatives']['cron_token'] ?? '');
        $provided = (string) (Request::query('token') ?? $_SERVER['HTTP_X_CRON_TOKEN'] ?? '');
        if ($expected === '' || !hash_equals($expected, $provided)) {
            Response::error('FORBIDDEN', 'توکن همگام‌سازی نامعتبر است.', 403);
        }
        try {
            Response::success($this->representatives->sync());
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    private function handle(RuntimeException $e): void
    {
        $map = [
            'REPRESENTATIVE_NOT_FOUND' => [404, 'نماینده یافت نشد.'],
            'SYNC_IN_PROGRESS' => [409, 'همگام‌سازی نمایندگان در حال اجرا است.'],
            'SOURCE_BLOCKED' => [502, 'دسترسی به سامانه نمایندگان مجلس مسدود شد. بعداً دوباره تلاش کنید.'],
        ];
        [$status, $message] = $map[$e->getMessage()] ?? [400, 'درخواست ناموفق بود.'];
        Response::error($e->getMessage(), $message, $status);
    }
}
