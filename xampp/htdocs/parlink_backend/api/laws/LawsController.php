<?php

declare(strict_types=1);

namespace Parlink\Api\Laws;

use Parlink\Core\Response;
use Parlink\Services\LawService;
use Parlink\Utils\Request;
use RuntimeException;

final class LawsController
{
    public function __construct(
        private readonly array $config,
        private readonly LawService $laws,
    ) {
    }

    public function index(?array $user = null): void
    {
        try {
            $page = (int) Request::query('page', 1);
            $perPage = (int) Request::query('perPage', 20);
            $query = Request::query('q');
            Response::success($this->laws->list($page, $perPage, is_string($query) ? $query : null));
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function show(?array $user = null, string $id = ''): void
    {
        try {
            Response::success($this->laws->show((int) $id));
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function sync(): void
    {
        $expected = (string) ($this->config['laws']['cron_token'] ?? '');
        $provided = (string) (Request::query('token') ?? $_SERVER['HTTP_X_CRON_TOKEN'] ?? '');
        if ($expected === '' || !hash_equals($expected, $provided)) {
            Response::error('FORBIDDEN', 'توکن همگام‌سازی نامعتبر است.', 403);
        }
        try {
            Response::success($this->laws->sync());
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    private function handle(RuntimeException $e): void
    {
        $map = [
            'LAW_NOT_FOUND' => [404, 'قانون یافت نشد.'],
            'SYNC_IN_PROGRESS' => [409, 'همگام‌سازی قوانین در حال اجرا است.'],
            'SOURCE_BLOCKED' => [502, 'دسترسی به سامانه قوانین مجلس مسدود شد. بعداً دوباره تلاش کنید.'],
        ];
        [$status, $message] = $map[$e->getMessage()] ?? [400, 'درخواست ناموفق بود.'];
        Response::error($e->getMessage(), $message, $status);
    }
}
