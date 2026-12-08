<?php

declare(strict_types=1);

namespace Parlink\Services;

use InvalidArgumentException;
use PDO;
use RuntimeException;
use Parlink\Models\SharafIssue;
use Parlink\Models\SharafParliamentPacket;
use Parlink\Models\SharafRecord;
use Parlink\Models\SharafUser;

/**
 * سرویس مدیریت بسته‌های سیاستی مجلس و تلفیق پیشنهادهای تأییدشده در پنل ادمین شرف.
 */
final class AdminSharafParliamentService
{
    private const ALLOWED_STATUSES = [
        'prepared',
        'submitted_to_commission',
        'question_received',
        'reviewed_by_mp',
        'incorporated',
    ];

    private readonly SharafParliamentPacket $packetModel;
    private readonly SharafRecord $recordModel;
    private readonly SharafIssue $issueModel;
    private readonly SharafUser $userModel;

    public function __construct(private readonly PDO $db)
    {
        $this->packetModel = new SharafParliamentPacket($this->db);
        $this->recordModel = new SharafRecord($this->db);
        $this->issueModel = new SharafIssue($this->db);
        $this->userModel = new SharafUser($this->db);
    }

    /** @return array<string,mixed> */
    public function getOverview(): array
    {
        $counts = [
            'prepared' => 0,
            'submitted_to_commission' => 0,
            'question_received' => 0,
            'reviewed_by_mp' => 0,
            'incorporated' => 0,
        ];
        $stmt = $this->db->query('SELECT status, COUNT(*) AS cnt FROM sharaf_parliament_packets GROUP BY status');
        foreach ($stmt->fetchAll(PDO::FETCH_ASSOC) ?: [] as $row) {
            $st = (string) ($row['status'] ?? '');
            if (array_key_exists($st, $counts)) {
                $counts[$st] = (int) $row['cnt'];
            }
        }

        $totalPackets = array_sum($counts);
        $readyApprovedCount = (int) $this->db->query(
            'SELECT COUNT(*) FROM sharaf_records WHERE status = "approved"'
        )->fetchColumn();
        $packetReadyCount = (int) $this->db->query(
            'SELECT COUNT(*) FROM sharaf_records WHERE status = "packet_ready"'
        )->fetchColumn();

        return [
            'totalPackets' => $totalPackets,
            'preparedCount' => $counts['prepared'] + $counts['submitted_to_commission'],
            'inReviewCount' => $counts['question_received'] + $counts['reviewed_by_mp'],
            'incorporatedCount' => $counts['incorporated'],
            'readyApprovedCount' => $readyApprovedCount,
            'packetReadyCount' => $packetReadyCount,
            'issues' => $this->issueModel->getAll(null, null, null, null, null, true),
        ];
    }

    /**
     * @param array<string,mixed> $query
     * @return array<string,mixed>
     */
    public function listPackets(array $query): array
    {
        $search = trim((string) ($query['q'] ?? ''));
        $issueId = trim((string) ($query['issue_id'] ?? ''));
        $status = trim((string) ($query['status'] ?? ''));
        $page = max(1, (int) ($query['page'] ?? 1));
        $perPage = max(1, min(100, (int) ($query['perPage'] ?? 20)));

        $where = ['1=1'];
        $params = [];

        if ($issueId !== '') {
            $where[] = 'p.issue_id = :issue_id';
            $params['issue_id'] = $issueId;
        }
        if ($status !== '') {
            $where[] = 'p.status = :status';
            $params['status'] = $status;
        }
        if ($search !== '') {
            $where[] = '(p.title_fa LIKE :q1 OR p.summary_fa LIKE :q2 OR p.packet_ref LIKE :q3 OR COALESCE(p.mp_question_text, "") LIKE :q4 OR COALESCE(p.mp_feedback_text, "") LIKE :q5)';
            $like = '%' . $search . '%';
            $params['q1'] = $like;
            $params['q2'] = $like;
            $params['q3'] = $like;
            $params['q4'] = $like;
            $params['q5'] = $like;
        }

        $sqlWhere = implode(' AND ', $where);
        $sql = "SELECT p.*, i.title_fa AS issue_title, i.commission_name
                FROM sharaf_parliament_packets p
                LEFT JOIN sharaf_issues i ON i.id = p.issue_id
                WHERE {$sqlWhere}
                ORDER BY p.updated_at DESC, p.created_at DESC";

        $stmt = $this->db->prepare($sql);
        $stmt->execute($params);
        $all = $stmt->fetchAll(PDO::FETCH_ASSOC) ?: [];

        $total = count($all);
        $totalPages = max(1, (int) ceil($total / $perPage));
        $page = min($page, $totalPages);
        $slice = array_slice($all, ($page - 1) * $perPage, $perPage);

        $items = [];
        foreach ($slice as $row) {
            $items[] = $this->formatPacketRow($row);
        }

        return [
            'items' => $items,
            'page' => $page,
            'perPage' => $perPage,
            'total' => $total,
            'totalPages' => $totalPages,
            'overview' => $this->getOverview(),
        ];
    }

    /** @return array<string,mixed> */
    public function listCompileCandidates(?string $issueId = null): array
    {
        $sql = 'SELECT r.id, r.user_id, r.issue_id, r.kind, r.title, r.status, r.version, r.updated_at,
                       u.full_name AS author_name, u.role_id AS author_role, u.organization AS author_org,
                       i.title_fa AS issue_title, i.commission_name
                FROM sharaf_records r
                JOIN sharaf_users u ON u.id = r.user_id
                JOIN sharaf_issues i ON i.id = r.issue_id
                WHERE r.status IN ("approved", "packet_ready")';
        $params = [];

        if ($issueId !== null && trim($issueId) !== '') {
            $sql .= ' AND r.issue_id = :issue_id';
            $params['issue_id'] = trim($issueId);
        }

        $sql .= ' ORDER BY FIELD(r.status, "approved", "packet_ready"), r.updated_at DESC';

        $stmt = $this->db->prepare($sql);
        $stmt->execute($params);
        $rows = $stmt->fetchAll(PDO::FETCH_ASSOC) ?: [];

        foreach ($rows as &$row) {
            if (((string) ($row['author_role'] ?? '')) === 'school') {
                $row['author_name'] = 'دانش‌آموز پژوهشگر';
                $row['author_org'] = 'مدرسه';
            }
            $row['version'] = (int) ($row['version'] ?? 1);
        }
        unset($row);

        return ['candidates' => $rows];
    }

    /** @return array<string,mixed> */
    public function getPacketDetail(string $packetId): array
    {
        $stmt = $this->db->prepare(
            'SELECT p.*, i.title_fa AS issue_title, i.commission_name
             FROM sharaf_parliament_packets p
             LEFT JOIN sharaf_issues i ON i.id = p.issue_id
             WHERE p.id = :id LIMIT 1'
        );
        $stmt->execute(['id' => $packetId]);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!$row) {
            throw new RuntimeException('PACKET_NOT_FOUND');
        }

        $packet = $this->formatPacketRow($row);
        $recordIds = $packet['included_record_ids'];
        $includedRecords = [];

        if (!empty($recordIds)) {
            $ph = implode(',', array_fill(0, count($recordIds), '?'));
            $recStmt = $this->db->prepare(
                "SELECT r.id, r.user_id, r.issue_id, r.kind, r.title, r.status, r.version, r.updated_at,
                        u.full_name AS author_name, u.role_id AS author_role, u.organization AS author_org
                 FROM sharaf_records r
                 JOIN sharaf_users u ON u.id = r.user_id
                 WHERE r.id IN ({$ph})
                 ORDER BY r.updated_at DESC"
            );
            $recStmt->execute(array_values($recordIds));
            $includedRecords = $recStmt->fetchAll(PDO::FETCH_ASSOC) ?: [];
            foreach ($includedRecords as &$rec) {
                if (((string) ($rec['author_role'] ?? '')) === 'school') {
                    $rec['author_name'] = 'دانش‌آموز پژوهشگر';
                    $rec['author_org'] = 'مدرسه';
                }
            }
            unset($rec);
        }

        return [
            'packet' => $packet,
            'included_records' => $includedRecords,
            'digest_pdf_url' => '/api/sharaf/parliament/digest/' . rawurlencode((string) $packet['issue_id']) . '.pdf',
        ];
    }

    /**
     * @param array<string,mixed> $data
     * @return array<string,mixed>
     */
    public function compilePacket(array $data): array
    {
        $issueId = trim((string) ($data['issue_id'] ?? ''));
        $title = trim((string) ($data['title_fa'] ?? ($data['title'] ?? '')));
        $summary = trim((string) ($data['summary_fa'] ?? ($data['summary'] ?? '')));
        $rawIds = array_values(array_unique(array_filter(array_map(
            static fn ($v): string => trim((string) $v),
            (array) ($data['record_ids'] ?? [])
        ))));
        $targetStatus = trim((string) ($data['status'] ?? 'prepared'));
        if (!in_array($targetStatus, ['prepared', 'submitted_to_commission'], true)) {
            $targetStatus = 'prepared';
        }

        if ($issueId === '' || $title === '' || $summary === '' || empty($rawIds)) {
            throw new InvalidArgumentException('PACKET_VALIDATION');
        }
        if (!$this->issueModel->findById($issueId, null, null, true)) {
            throw new InvalidArgumentException('ISSUE_NOT_FOUND');
        }

        $this->db->beginTransaction();
        try {
            $packetId = $this->packetModel->createPacket($issueId, $title, $summary, $rawIds);
            if ($targetStatus !== 'prepared') {
                $this->db->prepare('UPDATE sharaf_parliament_packets SET status = :st WHERE id = :id')
                    ->execute(['st' => $targetStatus, 'id' => $packetId]);
            }

            foreach ($rawIds as $recId) {
                $rec = $this->recordModel->findById($recId);
                if (!$rec) {
                    continue;
                }
                $wasPacketReady = ((string) ($rec['status'] ?? '')) === 'packet_ready';
                $this->recordModel->setStatus($recId, 'packet_ready');
                if (!$wasPacketReady) {
                    $authorId = (int) $rec['user_id'];
                    $this->userModel->awardBadge($authorId, 'parliament_bridge');
                    $this->userModel->addImpactPoints($authorId, 30);
                }
            }

            $this->db->commit();
        } catch (\Throwable $e) {
            $this->db->rollBack();
            throw $e;
        }

        return $this->getPacketDetail($packetId);
    }

    /**
     * @param array<string,mixed> $data
     * @return array<string,mixed>
     */
    public function updatePacket(string $packetId, array $data): array
    {
        $existing = $this->findRawPacket($packetId);
        if (!$existing) {
            throw new RuntimeException('PACKET_NOT_FOUND');
        }

        $title = array_key_exists('title_fa', $data) || array_key_exists('title', $data)
            ? trim((string) ($data['title_fa'] ?? ($data['title'] ?? '')))
            : (string) $existing['title_fa'];
        $summary = array_key_exists('summary_fa', $data) || array_key_exists('summary', $data)
            ? trim((string) ($data['summary_fa'] ?? ($data['summary'] ?? '')))
            : (string) $existing['summary_fa'];
        $status = array_key_exists('status', $data)
            ? trim((string) $data['status'])
            : (string) $existing['status'];

        if ($title === '' || $summary === '') {
            throw new InvalidArgumentException('PACKET_VALIDATION');
        }
        if (!in_array($status, self::ALLOWED_STATUSES, true)) {
            throw new InvalidArgumentException('INVALID_PACKET_STATUS');
        }

        $mpQuestion = array_key_exists('mp_question_text', $data)
            ? trim((string) $data['mp_question_text'])
            : (string) ($existing['mp_question_text'] ?? '');
        $mpFeedback = array_key_exists('mp_feedback_text', $data)
            ? trim((string) $data['mp_feedback_text'])
            : (string) ($existing['mp_feedback_text'] ?? '');

        $stmt = $this->db->prepare(
            'UPDATE sharaf_parliament_packets
             SET title_fa = :title,
                 summary_fa = :summary,
                 status = :status,
                 mp_question_text = :mp_q,
                 mp_feedback_text = :mp_fb,
                 updated_at = CURRENT_TIMESTAMP
             WHERE id = :id'
        );
        $stmt->execute([
            'title' => $title,
            'summary' => $summary,
            'status' => $status,
            'mp_q' => $mpQuestion !== '' ? $mpQuestion : null,
            'mp_fb' => $mpFeedback !== '' ? $mpFeedback : null,
            'id' => $packetId,
        ]);

        return $this->getPacketDetail($packetId);
    }

    /**
     * @param array<string,mixed> $data
     * @return array<string,mixed>
     */
    public function attachFeedback(string $packetId, array $data): array
    {
        $existing = $this->findRawPacket($packetId);
        if (!$existing) {
            throw new RuntimeException('PACKET_NOT_FOUND');
        }

        $feedback = trim((string) ($data['mp_feedback_text'] ?? ($data['feedback_text'] ?? '')));
        if ($feedback === '') {
            throw new InvalidArgumentException('PACKET_FEEDBACK_REQUIRED');
        }

        $this->packetModel->attachMpFeedback($packetId, $feedback);

        $requestedStatus = trim((string) ($data['status'] ?? ''));
        if ($requestedStatus === 'incorporated') {
            $this->db->prepare('UPDATE sharaf_parliament_packets SET status = "incorporated" WHERE id = :id')
                ->execute(['id' => $packetId]);
        }

        return $this->getPacketDetail($packetId);
    }

    public function deletePacket(string $packetId): void
    {
        $existing = $this->findRawPacket($packetId);
        if (!$existing) {
            throw new RuntimeException('PACKET_NOT_FOUND');
        }

        $formatted = $this->formatPacketRow($existing);
        $recordIds = $formatted['included_record_ids'];

        $this->db->beginTransaction();
        try {
            $this->db->prepare('DELETE FROM sharaf_parliament_packets WHERE id = :id')->execute(['id' => $packetId]);

            if (!empty($recordIds)) {
                $otherStmt = $this->db->prepare('SELECT included_record_ids FROM sharaf_parliament_packets WHERE issue_id = :issue');
                $otherStmt->execute(['issue' => (string) $existing['issue_id']]);
                $stillIncluded = [];
                foreach ($otherStmt->fetchAll(\PDO::FETCH_COLUMN) ?: [] as $jsonList) {
                    $decoded = json_decode((string) $jsonList, true);
                    if (is_array($decoded)) {
                        foreach ($decoded as $rid) {
                            $stillIncluded[(string) $rid] = true;
                        }
                    }
                }
                foreach ($recordIds as $rid) {
                    if (!isset($stillIncluded[(string) $rid])) {
                        $rec = $this->recordModel->findById((string) $rid);
                        if ($rec && (string) ($rec['status'] ?? '') === 'packet_ready') {
                            $this->recordModel->setStatus((string) $rid, 'approved');
                        }
                    }
                }
            }

            $this->db->commit();
        } catch (\Throwable $e) {
            $this->db->rollBack();
            throw $e;
        }
    }

    private function findRawPacket(string $packetId): ?array
    {
        $stmt = $this->db->prepare('SELECT * FROM sharaf_parliament_packets WHERE id = :id LIMIT 1');
        $stmt->execute(['id' => $packetId]);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);
        return $row ?: null;
    }

    /**
     * @param array<string,mixed> $row
     * @return array<string,mixed>
     */
    private function formatPacketRow(array $row): array
    {
        $decodedIds = json_decode((string) ($row['included_record_ids'] ?? '[]'), true);
        if (!is_array($decodedIds)) {
            $decodedIds = [];
        }
        $row['included_record_ids'] = array_values(array_map('strval', $decodedIds));
        $row['included_count'] = count($row['included_record_ids']);
        return $row;
    }
}
