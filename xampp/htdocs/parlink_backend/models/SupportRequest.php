<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

/**
 * درخواست‌های حمایتی مردمی —
 * شهروند ثبت می‌کند → ادمین تأیید/رد → نماینده تأیید/رد (ظرفیت فقط با تأیید نماینده).
 */
final class SupportRequest
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function create(array $data): int
    {
        $stmt = $this->db->prepare(
            'INSERT INTO support_requests
                (user_id, resource_id, category, people_count, representative_id, form_data, tracking_code, status)
             VALUES
                (:user_id, :resource_id, :category, :people_count, :representative_id, :form_data, :tracking_code, :status)'
        );
        $stmt->execute([
            'user_id' => $data['userId'],
            'resource_id' => $data['resourceId'] ?? null,
            'category' => $data['category'],
            'people_count' => isset($data['peopleCount']) ? max(1, (int) $data['peopleCount']) : 1,
            'representative_id' => $data['representativeId'] ?? null,
            'form_data' => isset($data['formData']) ? json_encode($data['formData'], JSON_UNESCAPED_UNICODE) : null,
            'tracking_code' => $data['trackingCode'],
            'status' => $data['status'] ?? 'submitted',
        ]);
        return (int) $this->db->lastInsertId();
    }

    public function statusOf(int $id): ?string
    {
        $stmt = $this->db->prepare('SELECT status FROM support_requests WHERE id = :id LIMIT 1');
        $stmt->execute(['id' => $id]);
        $value = $stmt->fetchColumn();
        return $value === false ? null : (string) $value;
    }

    public function findById(int $id): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT r.*, u.first_name, u.last_name, u.phone_number,
                    sr.title AS resource_title, sr.capacity AS resource_capacity
             FROM support_requests r
             INNER JOIN users u ON u.id = r.user_id
             LEFT JOIN support_resources sr ON sr.id = r.resource_id
             WHERE r.id = :id LIMIT 1'
        );
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch();
        return $row === false ? null : $row;
    }

    public function listForUser(int $userId, int $limit = 50): array
    {
        $stmt = $this->db->prepare(
            'SELECT r.*, sr.title AS resource_title
             FROM support_requests r
             LEFT JOIN support_resources sr ON sr.id = r.resource_id
             WHERE r.user_id = :user_id
             ORDER BY r.id DESC LIMIT :limit'
        );
        $stmt->bindValue('user_id', $userId, PDO::PARAM_INT);
        $stmt->bindValue('limit', $limit, PDO::PARAM_INT);
        $stmt->execute();
        return $stmt->fetchAll();
    }

    /**
     * صف نماینده — فقط پس از تأیید ادمین (under_review و بعد).
     * درخواست‌های submitted هنوز در صف ادمین‌اند و اینجا دیده نمی‌شوند.
     */
    public function listForRepresentative(int $repUserId, int $limit = 60): array
    {
        $stmt = $this->db->prepare(
            'SELECT r.*, u.first_name, u.last_name, sr.title AS resource_title
             FROM support_requests r
             INNER JOIN users u ON u.id = r.user_id
             LEFT JOIN support_resources sr ON sr.id = r.resource_id
             WHERE (r.representative_id = :rep_user_id OR r.representative_id IS NULL)
               AND r.status IN ("under_review", "approved", "rejected", "completed")
             ORDER BY FIELD(r.status, "under_review", "approved", "completed", "rejected"), r.id DESC
             LIMIT :limit'
        );
        $stmt->bindValue('rep_user_id', $repUserId, PDO::PARAM_INT);
        $stmt->bindValue('limit', $limit, PDO::PARAM_INT);
        $stmt->execute();
        return $stmt->fetchAll();
    }

    public function updateAdminDecision(int $id, string $status, ?string $adminNote, ?int $representativeId = null): void
    {
        $sql = 'UPDATE support_requests SET status = :status, admin_note = :admin_note';
        $params = [
            'status' => $status,
            'admin_note' => $adminNote,
            'id' => $id,
        ];
        if ($representativeId !== null) {
            $sql .= ', representative_id = :representative_id';
            $params['representative_id'] = $representativeId;
        }
        $sql .= ' WHERE id = :id';
        $this->db->prepare($sql)->execute($params);
    }

    public function updateRepDecision(int $id, string $status, ?string $note = null): void
    {
        $stmt = $this->db->prepare(
            'UPDATE support_requests SET status = :status, rep_note = COALESCE(:note, rep_note) WHERE id = :id'
        );
        $stmt->execute(['status' => $status, 'note' => $note, 'id' => $id]);
    }

    /** اختصاص درخواست به نماینده در اولین رسیدگی (اگر هنوز خالی باشد). */
    public function claimRepresentative(int $id, int $repUserId): void
    {
        $stmt = $this->db->prepare(
            'UPDATE support_requests
                SET representative_id = :rep_id
              WHERE id = :id AND representative_id IS NULL'
        );
        $stmt->execute(['rep_id' => $repUserId, 'id' => $id]);
    }

    /** @deprecated use updateRepDecision / updateAdminDecision */
    public function updateStatus(int $id, string $status, ?string $note = null): void
    {
        $this->updateRepDecision($id, $status, $note);
    }
}
