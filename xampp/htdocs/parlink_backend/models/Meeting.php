<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

final class Meeting
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function create(array $data): int
    {
        $stmt = $this->db->prepare(
            'INSERT INTO meetings
                (request_number, citizen_user_id, rep_user_id, staff_user_id,
                 method, subject, note, attachment_url, status,
                 meeting_day, meeting_slot, deadline_at, coordinator_name,
                 coordinator_phone, location_address, online_lobby_room, reminder_enabled)
             VALUES
                (:request_number, :citizen_user_id, :rep_user_id, :staff_user_id,
                 :method, :subject, :note, :attachment_url, :status,
                 :meeting_day, :meeting_slot, :deadline_at, :coordinator_name,
                 :coordinator_phone, :location_address, :online_lobby_room, :reminder_enabled)'
        );
        $stmt->execute([
            'request_number' => $data['request_number'],
            'citizen_user_id' => $data['citizen_user_id'],
            'rep_user_id' => $data['rep_user_id'],
            'staff_user_id' => $data['staff_user_id'] ?? null,
            'method' => $data['method'] ?? 'in_person',
            'subject' => $data['subject'],
            'note' => $data['note'] ?? null,
            'attachment_url' => $data['attachment_url'] ?? null,
            'status' => $data['status'] ?? 'pending',
            'meeting_day' => $data['meeting_day'] ?? null,
            'meeting_slot' => $data['meeting_slot'] ?? null,
            'deadline_at' => $data['deadline_at'] ?? null,
            'coordinator_name' => $data['coordinator_name'] ?? null,
            'coordinator_phone' => $data['coordinator_phone'] ?? null,
            'location_address' => $data['location_address'] ?? null,
            'online_lobby_room' => $data['online_lobby_room'] ?? null,
            'reminder_enabled' => (int) ($data['reminder_enabled'] ?? 1),
        ]);
        return (int) $this->db->lastInsertId();
    }

    public function findById(int $id): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT m.*,
                    u.first_name AS citizen_first_name,
                    u.last_name AS citizen_last_name,
                    u.phone_number AS citizen_phone,
                    u.avatar_url AS citizen_avatar_url,
                    r.first_name AS rep_first_name,
                    r.last_name AS rep_last_name,
                    r.avatar_url AS rep_avatar_url
             FROM meetings m
             LEFT JOIN users u ON u.id = m.citizen_user_id
             LEFT JOIN users r ON r.id = m.rep_user_id
             WHERE m.id = :id
             LIMIT 1'
        );
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);
        return $row ?: null;
    }

    public function listByCitizen(int $citizenUserId): array
    {
        $stmt = $this->db->prepare(
            'SELECT m.*,
                    r.first_name AS rep_first_name,
                    r.last_name AS rep_last_name,
                    r.avatar_url AS rep_avatar_url
             FROM meetings m
             LEFT JOIN users r ON r.id = m.rep_user_id
             WHERE m.citizen_user_id = :cid
             ORDER BY m.id DESC'
        );
        $stmt->execute(['cid' => $citizenUserId]);
        return $stmt->fetchAll(PDO::FETCH_ASSOC) ?: [];
    }

    public function hasPendingRequest(int $citizenUserId, ?int $repUserId = null): bool
    {
        $sql = 'SELECT COUNT(*) FROM meetings WHERE citizen_user_id = :cid AND status = "pending"';
        $params = ['cid' => $citizenUserId];
        if ($repUserId !== null && $repUserId > 0) {
            $sql .= ' AND rep_user_id = :rid';
            $params['rid'] = $repUserId;
        }
        $sql .= ' LIMIT 1';
        $stmt = $this->db->prepare($sql);
        $stmt->execute($params);
        return ((int) $stmt->fetchColumn()) > 0;
    }

    public function findPendingByCitizen(int $citizenUserId, ?int $repUserId = null): ?array
    {
        $sql = 'SELECT m.*,
                    r.first_name AS rep_first_name,
                    r.last_name AS rep_last_name,
                    r.avatar_url AS rep_avatar_url
             FROM meetings m
             LEFT JOIN users r ON r.id = m.rep_user_id
             WHERE m.citizen_user_id = :cid AND m.status = "pending"';
        $params = ['cid' => $citizenUserId];
        if ($repUserId !== null && $repUserId > 0) {
            $sql .= ' AND m.rep_user_id = :rid';
            $params['rid'] = $repUserId;
        }
        $sql .= ' ORDER BY m.id DESC LIMIT 1';
        $stmt = $this->db->prepare($sql);
        $stmt->execute($params);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);
        return $row ?: null;
    }

    public function listByRep(int $repUserId): array
    {
        $stmt = $this->db->prepare(
            'SELECT m.*,
                    u.first_name AS citizen_first_name,
                    u.last_name AS citizen_last_name,
                    u.phone_number AS citizen_phone,
                    u.avatar_url AS citizen_avatar_url
             FROM meetings m
             LEFT JOIN users u ON u.id = m.citizen_user_id
             WHERE m.rep_user_id = :rid
             ORDER BY m.id DESC'
        );
        $stmt->execute(['rid' => $repUserId]);
        return $stmt->fetchAll(PDO::FETCH_ASSOC) ?: [];
    }

    public function update(int $id, array $fields): void
    {
        if (empty($fields)) {
            return;
        }
        $sets = [];
        $params = ['id' => $id];
        foreach ($fields as $key => $val) {
            $sets[] = "`$key` = :$key";
            $params[$key] = $val;
        }
        $sql = 'UPDATE meetings SET ' . implode(', ', $sets) . ' WHERE id = :id';
        $stmt = $this->db->prepare($sql);
        $stmt->execute($params);
    }

    public function log(int $meetingId, int $actorUserId, string $action, ?string $description = null): void
    {
        $stmt = $this->db->prepare(
            'INSERT INTO meeting_logs (meeting_id, actor_user_id, action, description)
             VALUES (:meeting_id, :actor_user_id, :action, :description)'
        );
        $stmt->execute([
            'meeting_id' => $meetingId,
            'actor_user_id' => $actorUserId,
            'action' => $action,
            'description' => $description,
        ]);
    }

    public function logs(int $meetingId): array
    {
        $stmt = $this->db->prepare(
            'SELECT ml.*, u.first_name, u.last_name
             FROM meeting_logs ml
             INNER JOIN users u ON u.id = ml.actor_user_id
             WHERE ml.meeting_id = :mid
             ORDER BY ml.id ASC'
        );
        $stmt->execute(['mid' => $meetingId]);
        return $stmt->fetchAll(PDO::FETCH_ASSOC) ?: [];
    }

    public function listAllForAdmin(?string $status = null, int $limit = 100): array
    {
        $sql = 'SELECT m.*,
                       u.first_name AS citizen_first_name,
                       u.last_name AS citizen_last_name,
                       u.phone_number AS citizen_phone,
                       r.first_name AS rep_first_name,
                       r.last_name AS rep_last_name
                FROM meetings m
                LEFT JOIN users u ON u.id = m.citizen_user_id
                LEFT JOIN users r ON r.id = m.rep_user_id';
        $params = [];
        if ($status !== null && $status !== '') {
            $sql .= ' WHERE m.status = :status';
            $params['status'] = $status;
        }
        $sql .= ' ORDER BY m.id DESC LIMIT ' . (int)$limit;
        $stmt = $this->db->prepare($sql);
        $stmt->execute($params);
        return $stmt->fetchAll(PDO::FETCH_ASSOC) ?: [];
    }
}
