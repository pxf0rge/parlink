<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

/** پرونده درخواست مردمی دفتر نماینده. */
final class OfficeCitizenCase
{
    public function __construct(private readonly PDO $db)
    {
    }

    /** @param array<string, mixed> $data */
    public function create(array $data): int
    {
        $stmt = $this->db->prepare(
            'INSERT INTO office_citizen_cases
                (tracking_code, rep_user_id, citizen_user_id, citizen_name, citizen_phone,
                 citizen_city, title, description, category, location, status,
                 responses_json, notes_json, timeline_json)
             VALUES
                (:tracking_code, :rep_user_id, :citizen_user_id, :citizen_name, :citizen_phone,
                 :citizen_city, :title, :description, :category, :location, :status,
                 :responses_json, :notes_json, :timeline_json)'
        );
        $stmt->execute([
            'tracking_code' => $data['trackingCode'],
            'rep_user_id' => $data['repUserId'],
            'citizen_user_id' => $data['citizenUserId'] ?? null,
            'citizen_name' => $data['citizenName'],
            'citizen_phone' => $data['citizenPhone'] ?? null,
            'citizen_city' => $data['citizenCity'] ?? null,
            'title' => $data['title'],
            'description' => $data['description'],
            'category' => $data['category'] ?? 'عمومی',
            'location' => $data['location'] ?? null,
            'status' => $data['status'] ?? 'pending',
            'responses_json' => $data['responsesJson'] ?? null,
            'notes_json' => $data['notesJson'] ?? null,
            'timeline_json' => $data['timelineJson'] ?? null,
        ]);
        return (int) $this->db->lastInsertId();
    }

    public function findById(int $id): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT c.* FROM office_citizen_cases c WHERE c.id = :id LIMIT 1'
        );
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch();
        return $row === false ? null : $row;
    }

    public function listForRepresentative(int $repUserId, int $limit = 100): array
    {
        $stmt = $this->db->prepare(
            'SELECT c.* FROM office_citizen_cases c
             WHERE c.rep_user_id = :rep_user_id
             ORDER BY FIELD(c.status, "pending", "reviewing", "following", "responded", "closed"),
                      c.id DESC
             LIMIT :limit'
        );
        $stmt->bindValue('rep_user_id', $repUserId, PDO::PARAM_INT);
        $stmt->bindValue('limit', $limit, PDO::PARAM_INT);
        $stmt->execute();
        return $stmt->fetchAll() ?: [];
    }

    /** @param array<string, mixed> $fields */
    public function update(int $id, array $fields): void
    {
        $allowed = [
            'status', 'referred_to', 'responses_json', 'notes_json', 'timeline_json',
            'citizen_name', 'citizen_phone', 'citizen_city', 'title', 'description',
            'category', 'location',
        ];
        $sets = [];
        $params = ['id' => $id];
        foreach ($allowed as $column) {
            if (array_key_exists($column, $fields)) {
                $sets[] = "$column = :$column";
                $params[$column] = $fields[$column];
            }
        }
        if ($sets === []) {
            return;
        }
        $sql = 'UPDATE office_citizen_cases SET ' . implode(', ', $sets) . ' WHERE id = :id';
        $this->db->prepare($sql)->execute($params);
    }

    public function nextTrackingSequence(): int
    {
        $stmt = $this->db->query('SELECT COUNT(*) FROM office_citizen_cases');
        return ((int) $stmt->fetchColumn()) + 1;
    }
}
