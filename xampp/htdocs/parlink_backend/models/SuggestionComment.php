<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

final class SuggestionComment
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function listBySuggestion(int $suggestionId, int $limit = 100): array
    {
        $limit = max(1, min(200, $limit));
        $stmt = $this->db->prepare(
            'SELECT c.*,
                    u.first_name,
                    u.last_name,
                    u.avatar_url,
                    u.role AS user_role
             FROM suggestion_comments c
             INNER JOIN users u ON u.id = c.author_id
             WHERE c.suggestion_id = :sugg_id AND c.deleted_at IS NULL
             ORDER BY c.id ASC
             LIMIT :limit'
        );
        $stmt->bindValue('sugg_id', $suggestionId, PDO::PARAM_INT);
        $stmt->bindValue('limit', $limit, PDO::PARAM_INT);
        $stmt->execute();
        return $stmt->fetchAll(PDO::FETCH_ASSOC);
    }

    public function findById(int $id): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT c.*,
                    u.first_name,
                    u.last_name,
                    u.avatar_url,
                    u.role AS user_role
             FROM suggestion_comments c
             INNER JOIN users u ON u.id = c.author_id
             WHERE c.id = :id AND c.deleted_at IS NULL
             LIMIT 1'
        );
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);
        return $row === false ? null : $row;
    }

    public function create(
        int $suggestionId,
        int $authorId,
        string $body,
        bool $isOffice = false,
        ?string $officeTitle = null,
        ?int $parentCommentId = null
    ): int {
        $stmt = $this->db->prepare(
            'INSERT INTO suggestion_comments
                (suggestion_id, author_id, body, is_office, office_title, parent_comment_id, created_at)
             VALUES
                (:suggestion_id, :author_id, :body, :is_office, :office_title, :parent_comment_id, NOW())'
        );
        $stmt->execute([
            'suggestion_id' => $suggestionId,
            'author_id' => $authorId,
            'body' => $body,
            'is_office' => $isOffice ? 1 : 0,
            'office_title' => $officeTitle,
            'parent_comment_id' => $parentCommentId,
        ]);
        return (int) $this->db->lastInsertId();
    }
}
