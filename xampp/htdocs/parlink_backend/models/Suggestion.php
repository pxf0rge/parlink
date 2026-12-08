<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

final class Suggestion
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function getDb(): PDO
    {
        return $this->db;
    }

    public function create(array $data): int
    {
        $stmt = $this->db->prepare(
            'INSERT INTO suggestions
                (author_id, suggestion_type, location_scope, title, description,
                 publish_to_people_network, status, rep_status, related_domains,
                 city_id, province_id, province_name, city_name, neighborhood_name,
                 target_representative_id, target_office_name,
                 attachment_url, attachment_name, attachment_size, attachment_mime, attachments_json,
                 timeline_json)
             VALUES
                (:author_id, :suggestion_type, :location_scope, :title, :description,
                 :publish_to_people_network, :status, :rep_status, :related_domains,
                 :city_id, :province_id, :province_name, :city_name, :neighborhood_name,
                 :target_representative_id, :target_office_name,
                 :attachment_url, :attachment_name, :attachment_size, :attachment_mime, :attachments_json,
                 :timeline_json)'
        );

        $timeline = $data['timeline'] ?? [
            [
                'status' => 'pending',
                'title' => 'پیشنهاد ثبت شد',
                'description' => 'پیشنهاد توسط کاربر در سامانه پارلینک ثبت گردید.',
                'date' => date('Y-m-d H:i:s'),
                'isDone' => true,
            ]
        ];

        $stmt->execute([
            'author_id' => $data['authorId'],
            'suggestion_type' => $data['suggestionType'],
            'location_scope' => $data['locationScope'] ?? 'city',
            'title' => $data['title'],
            'description' => $data['description'],
            'publish_to_people_network' => (int) ($data['publishToPeopleNetwork'] ?? 0),
            'status' => $data['status'] ?? 'pending',
            'rep_status' => $data['repStatus'] ?? 'fresh',
            'related_domains' => isset($data['relatedDomains'])
                ? json_encode($data['relatedDomains'], JSON_UNESCAPED_UNICODE)
                : null,
            'city_id' => $data['cityId'] ?? null,
            'province_id' => $data['provinceId'] ?? null,
            'province_name' => $data['provinceName'] ?? null,
            'city_name' => $data['cityName'] ?? null,
            'neighborhood_name' => $data['neighborhoodName'] ?? null,
            'target_representative_id' => $data['targetRepresentativeId'] ?? null,
            'target_office_name' => $data['targetOfficeName'] ?? null,
            'attachment_url' => $data['attachmentUrl'] ?? null,
            'attachment_name' => $data['attachmentName'] ?? null,
            'attachment_size' => $data['attachmentSize'] ?? null,
            'attachment_mime' => $data['attachmentMime'] ?? null,
            'attachments_json' => isset($data['attachments'])
                ? json_encode($data['attachments'], JSON_UNESCAPED_UNICODE)
                : null,
            'timeline_json' => json_encode($timeline, JSON_UNESCAPED_UNICODE),
        ]);
        return (int) $this->db->lastInsertId();
    }

    public function findById(int $id): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT s.*,
                    u.first_name AS author_first_name,
                    u.last_name AS author_last_name,
                    u.avatar_url AS author_avatar_url,
                    u.phone_number AS author_phone,
                    c.name AS city_name_rel
             FROM suggestions s
             INNER JOIN users u ON u.id = s.author_id
             LEFT JOIN cities c ON c.id = s.city_id
             WHERE s.id = :id
             LIMIT 1'
        );
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch();
        return $row === false ? null : $row;
    }

    public function listPublished(array $options = []): array
    {
        $viewerId = isset($options['viewerId']) ? (int) $options['viewerId'] : null;
        $repViewerId = isset($options['repViewerId']) && $options['repViewerId'] !== null
            ? (int) $options['repViewerId']
            : null;
        $popularFirst = (bool) ($options['popularFirst'] ?? false);
        $limit = max(1, min(100, (int) ($options['limit'] ?? 50)));

        $supported = $viewerId !== null
            ? ', EXISTS (SELECT 1 FROM suggestion_supports ss WHERE ss.suggestion_id = s.id AND ss.user_id = :viewer_id) AS supported_by_viewer'
            : ', 0 AS supported_by_viewer';
        $order = $popularFirst ? 's.support_count DESC, s.id DESC' : 's.id DESC';
        $where = $repViewerId !== null && $repViewerId > 0
            ? "(s.status = :status OR (s.target_representative_id = :rep_id AND s.status IN ('pending', 'under_review', 'approved', 'published')))"
            : 's.status = :status';

        $sql = 'SELECT s.*,
                       u.first_name AS author_first_name,
                       u.last_name AS author_last_name,
                       u.avatar_url AS author_avatar_url,
                       c.name AS city_name_rel' .
            $supported .
            ' FROM suggestions s
               INNER JOIN users u ON u.id = s.author_id
               LEFT JOIN cities c ON c.id = s.city_id
               WHERE ' . $where .
            ' ORDER BY ' . $order .
            ' LIMIT :limit';

        $stmt = $this->db->prepare($sql);
        $stmt->bindValue('status', 'published', PDO::PARAM_STR);
        if ($repViewerId !== null && $repViewerId > 0) {
            $stmt->bindValue('rep_id', $repViewerId, PDO::PARAM_INT);
        }
        if ($viewerId !== null) {
            $stmt->bindValue('viewer_id', $viewerId, PDO::PARAM_INT);
        }
        $stmt->bindValue('limit', $limit, PDO::PARAM_INT);
        $stmt->execute();
        return $stmt->fetchAll();
    }

    public function listByAuthor(int $authorId, int $limit = 50): array
    {
        $limit = max(1, min(100, $limit));
        $stmt = $this->db->prepare(
            'SELECT s.*,
                    u.first_name AS author_first_name,
                    u.last_name AS author_last_name,
                    u.avatar_url AS author_avatar_url,
                    c.name AS city_name_rel,
                    EXISTS (
                        SELECT 1 FROM suggestion_supports ss
                        WHERE ss.suggestion_id = s.id AND ss.user_id = :viewer_id
                    ) AS supported_by_viewer
             FROM suggestions s
             INNER JOIN users u ON u.id = s.author_id
             LEFT JOIN cities c ON c.id = s.city_id
             WHERE s.author_id = :author_id
             ORDER BY s.id DESC
             LIMIT :limit'
        );
        $stmt->bindValue('author_id', $authorId, PDO::PARAM_INT);
        $stmt->bindValue('viewer_id', $authorId, PDO::PARAM_INT);
        $stmt->bindValue('limit', $limit, PDO::PARAM_INT);
        $stmt->execute();
        return $stmt->fetchAll();
    }

    public function incrementSupportCount(int $id, int $delta): void
    {
        $stmt = $this->db->prepare(
            'UPDATE suggestions
             SET support_count = GREATEST(0, CAST(support_count AS SIGNED) + :delta)
             WHERE id = :id'
        );
        $stmt->execute(['delta' => $delta, 'id' => $id]);
    }

    public function updateRepStatus(int $id, string $repStatus): void
    {
        $stmt = $this->db->prepare(
            'UPDATE suggestions SET rep_status = :rep_status WHERE id = :id'
        );
        $stmt->execute(['rep_status' => $repStatus, 'id' => $id]);
    }

    public function appendTimelineStep(int $id, array $step): void
    {
        $row = $this->findById($id);
        if ($row === null) return;
        $timeline = [];
        if (!empty($row['timeline_json'])) {
            $decoded = json_decode((string) $row['timeline_json'], true);
            if (is_array($decoded)) {
                $timeline = $decoded;
            }
        }
        $timeline[] = $step;
        $stmt = $this->db->prepare('UPDATE suggestions SET timeline_json = :timeline WHERE id = :id');
        $stmt->execute([
            'timeline' => json_encode($timeline, JSON_UNESCAPED_UNICODE),
            'id' => $id,
        ]);
    }

    public function setOfficialResponse(int $id, string $response, ?string $responderName = null): void
    {
        $stmt = $this->db->prepare(
            'UPDATE suggestions
             SET official_response = :response,
                 official_response_at = NOW(),
                 official_responder_name = :responder_name
             WHERE id = :id'
        );
        $stmt->execute([
            'response' => $response,
            'responder_name' => $responderName,
            'id' => $id,
        ]);
    }

    public function setClarificationRequest(int $id, string $question): void
    {
        $stmt = $this->db->prepare(
            'UPDATE suggestions
             SET clarification_requested = 1,
                 clarification_question = :question,
                 rep_status = \'needs_clarification\'
             WHERE id = :id'
        );
        $stmt->execute([
            'question' => $question,
            'id' => $id,
        ]);
    }

    public function answerClarification(int $id, string $answer, ?string $attachmentUrl = null, ?string $attachmentName = null): void
    {
        $stmt = $this->db->prepare(
            'UPDATE suggestions
             SET clarification_answer = :answer,
                 clarification_attachment_url = :attachment_url,
                 clarification_attachment_name = :attachment_name,
                 clarification_answered_at = NOW(),
                 rep_status = \'under_review\'
             WHERE id = :id'
        );
        $stmt->execute([
            'answer' => $answer,
            'attachment_url' => $attachmentUrl,
            'attachment_name' => $attachmentName,
            'id' => $id,
        ]);
    }

    public function listSupportedByUser(int $userId, int $limit = 50): array
    {
        $limit = max(1, min(100, $limit));
        $stmt = $this->db->prepare(
            'SELECT s.*,
                    u.first_name AS author_first_name,
                    u.last_name AS author_last_name,
                    u.avatar_url AS author_avatar_url,
                    c.name AS city_name_rel,
                    1 AS supported_by_viewer
             FROM suggestions s
             INNER JOIN suggestion_supports ss ON ss.suggestion_id = s.id
             INNER JOIN users u ON u.id = s.author_id
             LEFT JOIN cities c ON c.id = s.city_id
             WHERE ss.user_id = :user_id
             ORDER BY ss.created_at DESC
             LIMIT :limit'
        );
        $stmt->bindValue('user_id', $userId, PDO::PARAM_INT);
        $stmt->bindValue('limit', $limit, PDO::PARAM_INT);
        $stmt->execute();
        return $stmt->fetchAll(PDO::FETCH_ASSOC);
    }

    public function listSavedByUser(int $userId, int $limit = 50): array
    {
        $limit = max(1, min(100, $limit));
        $stmt = $this->db->prepare(
            'SELECT s.*,
                    u.first_name AS author_first_name,
                    u.last_name AS author_last_name,
                    u.avatar_url AS author_avatar_url,
                    c.name AS city_name_rel,
                    EXISTS (SELECT 1 FROM suggestion_supports ss WHERE ss.suggestion_id = s.id AND ss.user_id = :viewer_id) AS supported_by_viewer,
                    1 AS saved_by_viewer
             FROM suggestions s
             INNER JOIN suggestion_saves sv ON sv.suggestion_id = s.id
             INNER JOIN users u ON u.id = s.author_id
             LEFT JOIN cities c ON c.id = s.city_id
             WHERE sv.user_id = :user_id
             ORDER BY sv.created_at DESC
             LIMIT :limit'
        );
        $stmt->bindValue('user_id', $userId, PDO::PARAM_INT);
        $stmt->bindValue('viewer_id', $userId, PDO::PARAM_INT);
        $stmt->bindValue('limit', $limit, PDO::PARAM_INT);
        $stmt->execute();
        return $stmt->fetchAll(PDO::FETCH_ASSOC);
    }

    public function save(int $suggestionId, int $userId): bool
    {
        $stmt = $this->db->prepare(
            'INSERT IGNORE INTO suggestion_saves (suggestion_id, user_id, created_at) VALUES (:sid, :uid, NOW())'
        );
        return $stmt->execute(['sid' => $suggestionId, 'uid' => $userId]);
    }

    public function unsave(int $suggestionId, int $userId): bool
    {
        $stmt = $this->db->prepare(
            'DELETE FROM suggestion_saves WHERE suggestion_id = :sid AND user_id = :uid'
        );
        return $stmt->execute(['sid' => $suggestionId, 'uid' => $userId]);
    }

    public function isSavedByUser(int $suggestionId, int $userId): bool
    {
        $stmt = $this->db->prepare('SELECT 1 FROM suggestion_saves WHERE suggestion_id = :sid AND user_id = :uid LIMIT 1');
        $stmt->execute(['sid' => $suggestionId, 'uid' => $userId]);
        return $stmt->fetchColumn() !== false;
    }
}
