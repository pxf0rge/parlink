<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;
use JsonException;

final class SharafRecord
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function findById(string $id): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT r.*, u.full_name AS author_name, u.role_id AS author_role, u.organization AS author_org,
                    i.title_fa AS issue_title
             FROM sharaf_records r
             JOIN sharaf_users u ON u.id = r.user_id
             JOIN sharaf_issues i ON i.id = r.issue_id
             WHERE r.id = :id LIMIT 1'
        );
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!$row) {
            return null;
        }
        $row['fields_data'] = $this->decodeJson($row['fields_data']);
        return $row;
    }

    public function getByUser(int $userId, ?string $issueId = null): array
    {
        $sql = 'SELECT r.*, i.title_fa AS issue_title
                FROM sharaf_records r
                JOIN sharaf_issues i ON i.id = r.issue_id
                WHERE r.user_id = :user_id';
        $params = ['user_id' => $userId];

        if ($issueId) {
            $sql .= ' AND r.issue_id = :issue_id';
            $params['issue_id'] = $issueId;
        }

        $sql .= ' ORDER BY r.updated_at DESC';

        $stmt = $this->db->prepare($sql);
        $stmt->execute($params);
        $rows = $stmt->fetchAll(PDO::FETCH_ASSOC);

        foreach ($rows as &$row) {
            $row['fields_data'] = $this->decodeJson($row['fields_data']);
        }
        return $rows;
    }

    public function getByIssue(string $issueId, ?string $status = null): array
    {
        $sql = 'SELECT r.*, u.full_name AS author_name, u.role_id AS author_role, u.organization AS author_org
                FROM sharaf_records r
                JOIN sharaf_users u ON u.id = r.user_id
                WHERE r.issue_id = :issue_id';
        $params = ['issue_id' => $issueId];

        if ($status) {
            $sql .= ' AND r.status = :status';
            $params['status'] = $status;
        }

        $sql .= ' ORDER BY r.updated_at DESC';

        $stmt = $this->db->prepare($sql);
        $stmt->execute($params);
        $rows = $stmt->fetchAll(PDO::FETCH_ASSOC);

        foreach ($rows as &$row) {
            $row['fields_data'] = $this->decodeJson($row['fields_data']);
        }
        return $rows;
    }

    public function createRecord(
        int $userId,
        string $issueId,
        string $kind,
        string $title,
        array $fields,
        string $visibility = 'group_only',
        string $status = 'submitted'
    ): string {
        $recordId = 'rec_' . $issueId . '_' . bin2hex(random_bytes(6));
        $jsonFields = json_encode($fields, JSON_UNESCAPED_UNICODE);
        $resolvedStatus = $status === 'draft' ? 'draft' : 'submitted';
        $versionSummary = $resolvedStatus === 'draft' ? 'ذخیره پیش‌نویس' : 'ثبت نگارش اولیه';

        $this->db->beginTransaction();
        try {
            // 1. Insert main record
            $stmt = $this->db->prepare(
                'INSERT INTO sharaf_records (
                    id, user_id, issue_id, kind, title, version, status, visibility, fields_data
                ) VALUES (
                    :id, :user_id, :issue_id, :kind, :title, 1, :status, :visibility, :fields_data
                )'
            );
            $stmt->execute([
                'id' => $recordId,
                'user_id' => $userId,
                'issue_id' => $issueId,
                'kind' => $kind,
                'title' => $title,
                'status' => $resolvedStatus,
                'visibility' => $visibility,
                'fields_data' => $jsonFields,
            ]);

            // 2. Snapshot Version 1
            $vStmt = $this->db->prepare(
                'INSERT INTO sharaf_record_versions (
                    record_id, version_number, title, fields_data, change_summary
                ) VALUES (
                    :record_id, 1, :title, :fields_data, :change_summary
                )'
            );
            $vStmt->execute([
                'record_id' => $recordId,
                'title' => $title,
                'fields_data' => $jsonFields,
                'change_summary' => $versionSummary,
            ]);

            $this->db->commit();
            return $recordId;
        } catch (\Throwable $e) {
            $this->db->rollBack();
            throw $e;
        }
    }

    public function updateDraft(
        string $recordId,
        string $title,
        array $newFields,
        string $visibility = 'group_only',
        bool $submitNow = false
    ): int {
        $record = $this->findById($recordId);
        if (!$record) {
            throw new \InvalidArgumentException("Record not found: {$recordId}");
        }

        $version = max(1, (int) ($record['version'] ?? 1));
        $targetStatus = $submitNow ? 'submitted' : 'draft';
        $jsonFields = json_encode($newFields, JSON_UNESCAPED_UNICODE);
        $summary = $submitNow ? 'ثبت و ارسال نهایی به کارگروه' : 'به‌روزرسانی پیش‌نویس';

        $this->db->beginTransaction();
        try {
            $this->db->prepare(
                'UPDATE sharaf_records
                 SET title = :title,
                     status = :status,
                     visibility = :visibility,
                     fields_data = :fields_data,
                     updated_at = CURRENT_TIMESTAMP
                 WHERE id = :id'
            )->execute([
                'id' => $recordId,
                'title' => $title,
                'status' => $targetStatus,
                'visibility' => $visibility,
                'fields_data' => $jsonFields,
            ]);

            $this->db->prepare(
                'UPDATE sharaf_record_versions
                 SET title = :title,
                     fields_data = :fields_data,
                     change_summary = :change_summary
                 WHERE record_id = :record_id AND version_number = :version_number'
            )->execute([
                'record_id' => $recordId,
                'version_number' => $version,
                'title' => $title,
                'fields_data' => $jsonFields,
                'change_summary' => $summary,
            ]);

            $this->db->commit();
            return $version;
        } catch (\Throwable $e) {
            $this->db->rollBack();
            throw $e;
        }
    }

    public function submitRevision(
        string $recordId,
        string $title,
        array $newFields,
        ?string $changeSummary = null,
        ?string $visibility = null
    ): int {
        $record = $this->findById($recordId);
        if (!$record) {
            throw new \InvalidArgumentException("Record not found: {$recordId}");
        }

        $newVersion = ((int) $record['version']) + 1;
        $jsonFields = json_encode($newFields, JSON_UNESCAPED_UNICODE);
        $summary = $changeSummary ?: "اعمال اصلاحات نگارش {$newVersion}";
        $targetVisibility = $visibility ?: (string) ($record['visibility'] ?: 'group_only');

        $this->db->beginTransaction();
        try {
            // 1. Update main record with new version and reset status to 'submitted'
            $stmt = $this->db->prepare(
                'UPDATE sharaf_records 
                 SET title = :title, 
                     version = :version, 
                     status = "submitted", 
                     visibility = :visibility,
                     fields_data = :fields_data,
                     updated_at = CURRENT_TIMESTAMP
                 WHERE id = :id'
            );
            $stmt->execute([
                'id' => $recordId,
                'title' => $title,
                'version' => $newVersion,
                'visibility' => $targetVisibility,
                'fields_data' => $jsonFields,
            ]);

            // 2. Insert into version history
            $vStmt = $this->db->prepare(
                'INSERT INTO sharaf_record_versions (
                    record_id, version_number, title, fields_data, change_summary
                ) VALUES (
                    :record_id, :version_number, :title, :fields_data, :change_summary
                )'
            );
            $vStmt->execute([
                'record_id' => $recordId,
                'version_number' => $newVersion,
                'title' => $title,
                'fields_data' => $jsonFields,
                'change_summary' => $summary,
            ]);

            $this->db->commit();
            return $newVersion;
        } catch (\Throwable $e) {
            $this->db->rollBack();
            throw $e;
        }
    }

    public function setStatus(string $recordId, string $newStatus): bool
    {
        $stmt = $this->db->prepare('UPDATE sharaf_records SET status = :status WHERE id = :id');
        return $stmt->execute(['id' => $recordId, 'status' => $newStatus]);
    }

    public function getReviewQueue(?string $issueId = null, ?string $kind = null, ?string $submissionDate = null): array
    {
        $sql = 'SELECT r.*, u.full_name AS author_name, u.role_id AS author_role, u.organization AS author_org,
                       i.title_fa AS issue_title
                FROM sharaf_records r
                JOIN sharaf_users u ON u.id = r.user_id
                JOIN sharaf_issues i ON i.id = r.issue_id
                WHERE r.status = "submitted"';
        $params = [];

        if ($issueId) {
            $sql .= ' AND r.issue_id = :issue_id';
            $params['issue_id'] = $issueId;
        }

        if ($kind) {
            $sql .= ' AND r.kind = :kind';
            $params['kind'] = $kind;
        }

        if ($submissionDate) {
            $sql .= ' AND DATE(r.updated_at) = :sub_date';
            $params['sub_date'] = $submissionDate;
        }

        $sql .= ' ORDER BY r.updated_at ASC';

        $stmt = $this->db->prepare($sql);
        $stmt->execute($params);
        $rows = $stmt->fetchAll(PDO::FETCH_ASSOC);

        foreach ($rows as &$row) {
            $row['fields_data'] = $this->decodeJson($row['fields_data']);
        }
        return $rows;
    }

    public function getVersions(string $recordId): array
    {
        $stmt = $this->db->prepare(
            'SELECT * FROM sharaf_record_versions WHERE record_id = :id ORDER BY version_number ASC'
        );
        $stmt->execute(['id' => $recordId]);
        $rows = $stmt->fetchAll(PDO::FETCH_ASSOC);

        foreach ($rows as &$r) {
            $r['fields_data'] = $this->decodeJson($r['fields_data']);
        }
        return $rows;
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
