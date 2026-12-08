<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

final class RepresentativeSyncRun
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function start(): int
    {
        $stmt = $this->db->prepare(
            'INSERT INTO representative_sync_runs (started_at, status) VALUES (NOW(), \'running\')'
        );
        $stmt->execute();
        return (int) $this->db->lastInsertId();
    }

    public function finish(int $id, string $status, array $stats, ?string $error = null): void
    {
        $stmt = $this->db->prepare(
            'UPDATE representative_sync_runs
             SET finished_at = NOW(), status = :status, pages_scanned = :pages_scanned,
                 reps_found = :reps_found, reps_saved = :reps_saved,
                 photos_saved = :photos_saved, error_message = :error_message
             WHERE id = :id'
        );
        $stmt->execute([
            'id' => $id,
            'status' => $status,
            'pages_scanned' => $stats['pagesScanned'] ?? 0,
            'reps_found' => $stats['repsFound'] ?? 0,
            'reps_saved' => $stats['repsSaved'] ?? 0,
            'photos_saved' => $stats['photosSaved'] ?? 0,
            'error_message' => $error,
        ]);
    }
}
