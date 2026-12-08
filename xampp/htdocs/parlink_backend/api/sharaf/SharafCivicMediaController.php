<?php

declare(strict_types=1);

namespace Parlink\Api\Sharaf;

use PDO;
use Throwable;
use Parlink\Core\Response;
use Parlink\Utils\Request;
use Parlink\Services\SharafCivicMediaService;

final class SharafCivicMediaController
{
    private readonly SharafCivicMediaService $civicMediaService;

    public function __construct(
        private readonly PDO $db,
        private readonly array $config
    ) {
        $this->civicMediaService = new SharafCivicMediaService($this->db);
    }

    public function fieldBoard(array $currentUser): void
    {
        $issueId = Request::query('issue_id');
        $province = Request::query('province');

        $issueId = is_string($issueId) && $issueId !== '' ? trim($issueId) : null;
        $province = is_string($province) && $province !== '' ? trim($province) : null;

        try {
            $board = $this->civicMediaService->getFieldBoard($issueId, $province);
            Response::success(['data' => $board]);
        } catch (Throwable $e) {
            Response::error('FIELD_BOARD_FAILED', $e->getMessage(), 500);
        }
    }

    public function submitFieldReport(array $currentUser): void
    {
        $body = Request::jsonBody();

        try {
            $result = $this->civicMediaService->submitFieldReport($currentUser, $body);
            Response::success($result);
        } catch (Throwable $e) {
            Response::error('FIELD_REPORT_FAILED', $e->getMessage(), 422);
        }
    }

    public function presskit(string $issueId): void
    {
        try {
            $presskit = $this->civicMediaService->getPresskit($issueId);
            Response::success(['data' => $presskit]);
        } catch (Throwable $e) {
            Response::error('PRESSKIT_FAILED', $e->getMessage(), 404);
        }
    }

    public function inquiry(array $currentUser): void
    {
        $body = Request::jsonBody();

        try {
            $result = $this->civicMediaService->submitJournalisticInquiry($currentUser, $body);
            Response::success($result);
        } catch (Throwable $e) {
            Response::error('INQUIRY_FAILED', $e->getMessage(), 422);
        }
    }

    public function downloadDigestPdf(string $issueId): void
    {
        try {
            $pdfBytes = $this->civicMediaService->generateDigestPdfBinary($issueId);

            header('Content-Type: application/pdf');
            header('Content-Disposition: inline; filename="sharaf_policy_digest_' . $issueId . '.pdf"');
            header('Content-Length: ' . strlen($pdfBytes));
            header('Cache-Control: public, max-age=3600');
            echo $pdfBytes;
            exit;
        } catch (Throwable $e) {
            Response::error('PDF_GENERATION_FAILED', $e->getMessage(), 500);
        }
    }

    public function upload(array $currentUser): void
    {
        $file = $_FILES['file'] ?? $_FILES['attachment'] ?? null;
        if (!is_array($file)) {
            Response::error('NO_FILE', 'هیچ فایلی برای بارگذاری ارسال نشده است.', 422);
            return;
        }

        try {
            $result = $this->civicMediaService->handleFileUpload($file, $this->config);
            Response::success($result);
        } catch (Throwable $e) {
            Response::error('UPLOAD_FAILED', $e->getMessage(), 422);
        }
    }
}
