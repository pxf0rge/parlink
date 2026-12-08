<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

final class ReportSyncRun
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function start(): int
    {
        $stmt = $this->db->prepare(
            "INSERT INTO report_sync_runs (started_at, status) VALUES (NOW(), 'running')"
        );
        $stmt->execute();
        return (int) $this->db->lastInsertId();
    }

    public function finish(int $id, string $status, array $stats, ?string $error = null): void
    {
        $stmt = $this->db->prepare(
            'UPDATE report_sync_runs
             SET finished_at = NOW(), status = :status, pages_scanned = :pages_scanned,
                 reports_found = :reports_found, reports_saved = :reports_saved, error_message = :error_message
             WHERE id = :id'
        );
        $stmt->execute([
            'id' => $id,
            'status' => $status,
            'pages_scanned' => $stats['pagesScanned'] ?? 0,
            'reports_found' => $stats['reportsFound'] ?? 0,
            'reports_saved' => $stats['reportsSaved'] ?? 0,
            'error_message' => $error,
        ]);
    }
}
