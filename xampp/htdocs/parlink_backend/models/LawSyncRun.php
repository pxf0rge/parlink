<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

final class LawSyncRun
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function start(): int
    {
        $stmt = $this->db->prepare(
            'INSERT INTO law_sync_runs (started_at, status) VALUES (NOW(), \'running\')'
        );
        $stmt->execute();
        return (int) $this->db->lastInsertId();
    }

    public function finish(int $id, string $status, array $stats, ?string $error = null): void
    {
        $stmt = $this->db->prepare(
            'UPDATE law_sync_runs
             SET finished_at = NOW(), status = :status, pages_scanned = :pages_scanned,
                 laws_found = :laws_found, laws_saved = :laws_saved, error_message = :error_message
             WHERE id = :id'
        );
        $stmt->execute([
            'id' => $id,
            'status' => $status,
            'pages_scanned' => $stats['pagesScanned'] ?? 0,
            'laws_found' => $stats['lawsFound'] ?? 0,
            'laws_saved' => $stats['lawsSaved'] ?? 0,
            'error_message' => $error,
        ]);
    }
}
