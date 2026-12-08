<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

final class ContactRequest
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function create(array $data): int
    {
        $stmt = $this->db->prepare(
            'INSERT INTO contact_requests
                (tracking_code, scope, user_id, representative_id, council_member_id, subject, description, priority,
                 city, district, attachments_json, status, timeline_json)
             VALUES
                (:tracking_code, :scope, :user_id, :representative_id, :council_member_id, :subject, :description, :priority,
                 :city, :district, :attachments_json, :status, :timeline_json)'
        );
        $stmt->execute([
            'tracking_code' => $data['trackingCode'],
            'scope' => $data['scope'] ?? 'parliament',
            'user_id' => $data['userId'],
            'representative_id' => $data['representativeId'],
            'council_member_id' => $data['councilMemberId'] ?? null,
            'subject' => $data['subject'],
            'description' => $data['description'],
            'priority' => $data['priority'],
            'city' => $data['city'] ?? null,
            'district' => $data['district'] ?? null,
            'attachments_json' => isset($data['attachments'])
                ? json_encode($data['attachments'], JSON_UNESCAPED_UNICODE)
                : null,
            'status' => $data['status'] ?? 'pending_review',
            'timeline_json' => isset($data['timeline'])
                ? json_encode($data['timeline'], JSON_UNESCAPED_UNICODE)
                : null,
        ]);
        return (int) $this->db->lastInsertId();
    }

    public function findById(int $id): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT r.*,
                    u.first_name AS citizen_first_name, u.last_name AS citizen_last_name,
                    u.phone_number AS citizen_phone,
                    rep.first_name AS rep_first_name, rep.last_name AS rep_last_name,
                    rep.electoral_district AS rep_district, rep.role AS rep_role,
                    cm.role AS council_member_role, cm.commission AS council_commission,
                    c.city_name AS council_city_name
             FROM contact_requests r
             INNER JOIN users u ON u.id = r.user_id
             INNER JOIN users rep ON rep.id = r.representative_id
             LEFT JOIN council_members cm ON (cm.user_id = rep.id OR cm.id = r.council_member_id)
             LEFT JOIN councils c ON c.id = cm.council_id
             WHERE r.id = :id
             LIMIT 1'
        );
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch();
        return $row === false ? null : $row;
    }

    /** @return list<array<string, mixed>> */
    public function listForUser(int $userId, int $limit = 80): array
    {
        $stmt = $this->db->prepare(
            'SELECT r.*,
                    rep.first_name AS rep_first_name, rep.last_name AS rep_last_name,
                    rep.electoral_district AS rep_district, rep.role AS rep_role,
                    cm.role AS council_member_role, cm.commission AS council_commission,
                    c.city_name AS council_city_name
             FROM contact_requests r
             INNER JOIN users rep ON rep.id = r.representative_id
             LEFT JOIN council_members cm ON (cm.user_id = rep.id OR cm.id = r.council_member_id)
             LEFT JOIN councils c ON c.id = cm.council_id
             WHERE r.user_id = :user_id
             ORDER BY r.id DESC
             LIMIT :limit'
        );
        $stmt->bindValue('user_id', $userId, PDO::PARAM_INT);
        $stmt->bindValue('limit', $limit, PDO::PARAM_INT);
        $stmt->execute();
        return $stmt->fetchAll() ?: [];
    }

    /** @return list<array<string, mixed>> */
    public function listForRepresentative(int $repUserId, int $limit = 100): array
    {
        $stmt = $this->db->prepare(
            'SELECT r.*,
                    u.first_name AS citizen_first_name, u.last_name AS citizen_last_name,
                    u.phone_number AS citizen_phone,
                    rep.first_name AS rep_first_name, rep.last_name AS rep_last_name,
                    rep.electoral_district AS rep_district, rep.role AS rep_role,
                    cm.role AS council_member_role, cm.commission AS council_commission,
                    c.city_name AS council_city_name
             FROM contact_requests r
             INNER JOIN users u ON u.id = r.user_id
             INNER JOIN users rep ON rep.id = r.representative_id
             LEFT JOIN council_members cm ON (cm.user_id = rep.id OR cm.id = r.council_member_id)
             LEFT JOIN councils c ON c.id = cm.council_id
             WHERE r.representative_id = :rep_id
             ORDER BY FIELD(r.status,
                "pending_review", "under_review", "needs_info", "accepted", "done", "rejected"
             ), r.id DESC
             LIMIT :limit'
        );
        $stmt->bindValue('rep_id', $repUserId, PDO::PARAM_INT);
        $stmt->bindValue('limit', $limit, PDO::PARAM_INT);
        $stmt->execute();
        return $stmt->fetchAll() ?: [];
    }

    public function updateReview(
        int $id,
        string $status,
        ?string $response,
        ?string $scheduledLabel,
        array $timeline,
    ): void {
        $stmt = $this->db->prepare(
            'UPDATE contact_requests
             SET status = :status,
                 representative_response = :response,
                 scheduled_label = :scheduled_label,
                 timeline_json = :timeline_json
             WHERE id = :id'
        );
        $stmt->execute([
            'id' => $id,
            'status' => $status,
            'response' => $response,
            'scheduled_label' => $scheduledLabel,
            'timeline_json' => json_encode($timeline, JSON_UNESCAPED_UNICODE),
        ]);
    }

    public function nextTrackingSequence(string $prefix = 'PR'): int
    {
        $stmt = $this->db->prepare(
            "SELECT tracking_code FROM contact_requests
             WHERE tracking_code LIKE :prefix
             ORDER BY id DESC LIMIT 50"
        );
        $stmt->execute(['prefix' => "{$prefix}-%"]);
        $max = 0;
        foreach ($stmt->fetchAll() ?: [] as $row) {
            $code = (string) ($row['tracking_code'] ?? '');
            if (preg_match('/' . preg_quote($prefix, '/') . '-\d+-(\d+)/', $code, $m) === 1) {
                $max = max($max, (int) $m[1]);
            }
        }
        return $max + 1;
    }
}
