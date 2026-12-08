<?php

declare(strict_types=1);

namespace Parlink\Api\Sharaf;

use PDO;
use Throwable;
use Parlink\Core\Response;
use Parlink\Utils\Request;
use Parlink\Services\SharafRecordService;

final class SharafRecordsController
{
    private readonly SharafRecordService $recordService;

    public function __construct(
        private readonly PDO $db,
        private readonly array $config
    ) {
        $this->recordService = new SharafRecordService($this->db);
    }

    public function create(array $currentUser): void
    {
        $body = Request::jsonBody();

        try {
            $result = $this->recordService->create($currentUser, $body);
            Response::success($result);
        } catch (Throwable $e) {
            Response::error('RECORD_CREATE_FAILED', $e->getMessage(), 422);
        }
    }

    public function update(string $id, array $currentUser): void
    {
        $body = Request::jsonBody();

        try {
            $result = $this->recordService->update($currentUser, $id, $body);
            Response::success($result);
        } catch (Throwable $e) {
            $msg = $e->getMessage();
            $status = (str_contains($msg, 'قابل ویرایش نیست') || str_contains($msg, 'دسترسی ندارید'))
                ? 403
                : 422;
            Response::error('RECORD_UPDATE_FAILED', $msg, $status);
        }
    }

    public function detail(string $id, array $currentUser): void
    {
        try {
            $result = $this->recordService->getDetail($id, $currentUser);
            Response::success(['data' => $result]);
        } catch (Throwable $e) {
            Response::error('RECORD_NOT_FOUND', $e->getMessage(), 404);
        }
    }

    public function myRecords(array $currentUser): void
    {
        $issueId = Request::query('issue_id');
        $issueId = is_string($issueId) && $issueId !== '' ? trim($issueId) : null;

        try {
            $records = $this->recordService->getMyRecords((int) $currentUser['id'], $issueId);
            Response::success(['data' => $records]);
        } catch (Throwable $e) {
            Response::error('RECORDS_FETCH_FAILED', $e->getMessage(), 500);
        }
    }

    public function byIssue(string $issueId, array $currentUser): void
    {
        $status = Request::query('status');
        $status = is_string($status) && $status !== '' ? trim($status) : null;

        try {
            $records = $this->recordService->getRecordsByIssue($issueId, $status);
            Response::success(['data' => $records]);
        } catch (Throwable $e) {
            Response::error('RECORDS_FETCH_FAILED', $e->getMessage(), 500);
        }
    }
}
