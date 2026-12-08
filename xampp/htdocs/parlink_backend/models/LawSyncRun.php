<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

final class LawSyncRun
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function start(string $triggerType = 'manual', ?int $startSourceId = null): int
    {
        $stmt = $this->db->prepare(
            'INSERT INTO law_sync_runs (started_at, status, trigger_type, start_source_id)
             VALUES (NOW(), \'running\', :trigger_type, :start_source_id)'
        );
        $stmt->execute([
            'trigger_type' => $triggerType,
            'start_source_id' => $startSourceId,
        ]);
        return (int) $this->db->lastInsertId();
    }

    public function finish(int $id, string $status, array $stats, ?string $error = null): void
    {
        $details = $stats['details'] ?? null;
        $detailsJson = is_array($details)
            ? json_encode($details, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES)
            : null;

        $stmt = $this->db->prepare(
            'UPDATE law_sync_runs
             SET finished_at = NOW(), status = :status, pages_scanned = :pages_scanned,
                 laws_found = :laws_found, laws_saved = :laws_saved,
                 start_source_id = COALESCE(:start_source_id, start_source_id),
                 end_source_id = :end_source_id,
                 ai_rewritten_count = :ai_rewritten_count,
                 details_json = :details_json,
                 error_message = :error_message
             WHERE id = :id'
        );
        $stmt->execute([
            'id' => $id,
            'status' => $status,
            'pages_scanned' => $stats['pagesScanned'] ?? 0,
            'laws_found' => $stats['lawsFound'] ?? 0,
            'laws_saved' => $stats['lawsSaved'] ?? 0,
            'start_source_id' => $stats['startSourceId'] ?? null,
            'end_source_id' => $stats['endSourceId'] ?? null,
            'ai_rewritten_count' => $stats['aiRewrittenCount'] ?? 0,
            'details_json' => $detailsJson,
            'error_message' => $error,
        ]);
    }
}
