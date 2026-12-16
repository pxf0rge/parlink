<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;
use JsonException;

final class SharafParliamentPacket
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function findById(string $packetId): ?array
    {
        $stmt = $this->db->prepare('SELECT * FROM sharaf_parliament_packets WHERE id = :id LIMIT 1');
        $stmt->execute(['id' => $packetId]);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!$row) {
            return null;
        }
        $row['included_record_ids'] = $this->decodeJson($row['included_record_ids']);
        return $row;
    }

    public function findByIssue(string $issueId): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT p.*, i.title_fa AS issue_title
             FROM sharaf_parliament_packets p
             JOIN sharaf_issues i ON i.id = p.issue_id
             WHERE p.issue_id = :issue_id
             ORDER BY p.updated_at DESC LIMIT 1'
        );
        $stmt->execute(['issue_id' => $issueId]);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!$row) {
            return null;
        }
        $row['included_record_ids'] = $this->decodeJson($row['included_record_ids']);
        return $row;
    }

    public function createPacket(
        string $issueId,
        string $title,
        string $summary,
        array $recordIds
    ): string {
        $randHex = bin2hex(random_bytes(4));
        $packetId = 'pkt_' . $issueId . '_' . $randHex;
        $ref = 'p' . dechex(time()) . '-' . substr($issueId, 0, 3) . '-' . substr($randHex, 0, 4);
        $jsonRecords = json_encode($recordIds, JSON_UNESCAPED_UNICODE);

        $stmt = $this->db->prepare(
            'INSERT INTO sharaf_parliament_packets (
                id, issue_id, title_fa, summary_fa, packet_ref, status, included_record_ids
            ) VALUES (
                :id, :issue_id, :title, :summary, :ref, "prepared", :records
            )'
        );
        $stmt->execute([
            'id' => $packetId,
            'issue_id' => $issueId,
            'title' => $title,
            'summary' => $summary,
            'ref' => $ref,
            'records' => $jsonRecords,
        ]);

        return $packetId;
    }

    public function attachMpQuestion(string $packetId, string $question): bool
    {
        $stmt = $this->db->prepare(
            'UPDATE sharaf_parliament_packets 
             SET mp_question_text = :q, status = "question_received", updated_at = CURRENT_TIMESTAMP
             WHERE id = :id
               AND (mp_question_text IS NULL OR TRIM(mp_question_text) = "")'
        );
        return $stmt->execute(['id' => $packetId, 'q' => $question]) && $stmt->rowCount() > 0;
    }

    public function attachMpFeedback(string $packetId, string $feedback): bool
    {
        $stmt = $this->db->prepare(
            'UPDATE sharaf_parliament_packets 
             SET mp_feedback_text = :fb, status = "reviewed_by_mp", updated_at = CURRENT_TIMESTAMP
             WHERE id = :id'
        );
        return $stmt->execute(['id' => $packetId, 'fb' => $feedback]) && $stmt->rowCount() > 0;
    }

    private function decodeJson(?string $json): array
    {
        if (!$json) {
            return [];
        }
        try {
            return json_decode($json, true, 512, JSON_THROW_ON_ERROR) ?: [];
        } catch (JsonException) {
            return [];
        }
    }
}
