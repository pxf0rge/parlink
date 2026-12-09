<?php

declare(strict_types=1);

namespace Parlink\Api\Reports;

use Parlink\Core\Response;
use Parlink\Services\ResearchReportService;
use Parlink\Utils\Request;
use RuntimeException;

final class ReportsController
{
    public function __construct(
        private readonly array $config,
        private readonly ResearchReportService $reports,
    ) {
    }

    public function index(?array $user = null): void
    {
        try {
            $page = (int) Request::query('page', 1);
            $perPage = (int) Request::query('perPage', 20);
            $query = Request::query('q');
            $office = Request::query('office');
            $reportType = Request::query('reportType');
            $year = Request::query('year') ? (int) Request::query('year') : null;

            $result = $this->reports->list(
                $page,
                $perPage,
                is_string($query) ? $query : null,
                is_string($office) ? $office : null,
                is_string($reportType) ? $reportType : null,
                $year
            );

            Response::success($result);
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function show(?array $user = null, string $id = ''): void
    {
        try {
            Response::success($this->reports->show((int) $id));
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function filters(?array $user = null): void
    {
        try {
            Response::success($this->reports->getFilters());
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function analytics(?array $user = null): void
    {
        try {
            $year = Request::query('year') ? (int) Request::query('year') : null;
            $office = Request::query('office');
            $data = $this->reports->analytics($year, is_string($office) ? $office : null);
            Response::success($data);
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function sync(): void
    {
        $expected = (string) ($this->config['laws']['cron_token'] ?? 'parlink-cron-secret-token');
        $provided = (string) (Request::query('token') ?? $_SERVER['HTTP_X_CRON_TOKEN'] ?? '');
        if ($expected !== '' && !hash_equals($expected, $provided)) {
            Response::error('FORBIDDEN', 'توکن همگام‌سازی نامعتبر است.', 403);
            return;
        }

        try {
            $maxPages = Request::query('maxPages') ? (int) Request::query('maxPages') : 5;
            Response::success($this->reports->sync($maxPages));
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function adminSync(): void
    {
        try {
            $maxPages = Request::query('maxPages') ? (int) Request::query('maxPages') : 3;
            Response::success($this->reports->sync($maxPages));
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    private function handle(RuntimeException $e): void
    {
        $map = [
            'REPORT_NOT_FOUND' => [404, 'گزارش پژوهشی یافت نشد.'],
            'SYNC_IN_PROGRESS' => [409, 'همگام‌سازی گزارش‌ها در حال اجرا است.'],
            'SOURCE_BLOCKED' => [502, 'دسترسی به مرکز پژوهش‌ها مسدود شد.'],
        ];
        [$status, $message] = $map[$e->getMessage()] ?? [400, 'درخواست ناموفق بود.'];
        Response::error($e->getMessage(), $message, $status);
    }
}
