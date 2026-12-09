<?php

declare(strict_types=1);

namespace Parlink\Api\Representatives;

use Parlink\Core\Response;
use Parlink\Services\AiPerformanceReportService;
use Parlink\Services\RepNewsMonitorService;
use Parlink\Utils\Request;
use RuntimeException;
use Throwable;

final class AiAssistantController
{
    public function __construct(
        private readonly AiPerformanceReportService $reportService,
        private readonly RepNewsMonitorService $newsService,
    ) {
    }

    public function generateReport(?array $user, string $repId): void
    {
        try {
            $repUserId = (int) $repId;
            $body = Request::jsonBody() ?? [];
            $periodType = (string) ($body['period_type'] ?? 'last_30_days');
            $customStart = isset($body['start_date']) ? (string) $body['start_date'] : null;
            $customEnd = isset($body['end_date']) ? (string) $body['end_date'] : null;

            $report = $this->reportService->generateReport($repUserId, $periodType, $customStart, $customEnd);
            Response::success(['data' => $report]);
        } catch (Throwable $e) {
            $this->handle($e);
        }
    }

    public function listReports(?array $user, string $repId): void
    {
        try {
            $repUserId = (int) $repId;
            $limit = (int) Request::query('limit', 20);
            $reports = $this->reportService->listReports($repUserId, $limit);
            Response::success(['data' => $reports]);
        } catch (Throwable $e) {
            $this->handle($e);
        }
    }

    public function getReport(?array $user, string $repId, string $reportId): void
    {
        try {
            $report = $this->reportService->getReport((int) $reportId);
            if (!$report) {
                Response::error('REPORT_NOT_FOUND', 'گزارش یافت نشد.', 404);
                return;
            }
            Response::success(['data' => $report]);
        } catch (Throwable $e) {
            $this->handle($e);
        }
    }

    public function listNews(?array $user, string $repId): void
    {
        try {
            $repUserId = (int) $repId;
            $domain = Request::query('domain');
            $search = Request::query('search');
            $onlyPinned = (bool) Request::query('only_pinned', false);
            $limit = (int) Request::query('limit', 40);

            $news = $this->newsService->listNews($repUserId, $domain, $search, $onlyPinned, $limit);
            Response::success(['data' => $news]);
        } catch (Throwable $e) {
            $this->handle($e);
        }
    }

    public function togglePinNews(?array $user, string $repId, string $newsId): void
    {
        try {
            $repUserId = (int) $repId;
            $nId = (int) $newsId;
            $isPinned = $this->newsService->togglePin($repUserId, $nId);
            Response::success(['data' => ['news_id' => $nId, 'is_pinned' => $isPinned]]);
        } catch (Throwable $e) {
            $this->handle($e);
        }
    }

    public function getPreferences(?array $user, string $repId): void
    {
        try {
            $repUserId = (int) $repId;
            $prefs = $this->newsService->getPreferences($repUserId);
            Response::success(['data' => $prefs]);
        } catch (Throwable $e) {
            $this->handle($e);
        }
    }

    public function savePreferences(?array $user, string $repId): void
    {
        try {
            $repUserId = (int) $repId;
            $body = Request::jsonBody() ?? [];
            $commission = isset($body['commission']) ? (string) $body['commission'] : null;
            $keywords = isset($body['keywords']) && is_array($body['keywords']) ? $body['keywords'] : null;

            $this->newsService->savePreferences($repUserId, $commission, $keywords);
            Response::success(['saved' => true]);
        } catch (Throwable $e) {
            $this->handle($e);
        }
    }

    public function generateExecutiveDigest(?array $user, string $repId): void
    {
        try {
            $repUserId = (int) $repId;
            $digest = $this->newsService->generateExecutiveDigest($repUserId);
            Response::success(['data' => $digest]);
        } catch (Throwable $e) {
            $this->handle($e);
        }
    }

    private function handle(Throwable $e): void
    {
        $status = $e instanceof \RuntimeException ? 400 : 500;
        Response::error($status === 400 ? 'BAD_REQUEST' : 'SERVER_ERROR', $e->getMessage(), $status);
    }
}
