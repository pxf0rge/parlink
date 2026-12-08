<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

final class RepNewsMonitor
{
    public function __construct(private readonly PDO $db)
    {
    }

    /**
     * دریافت علایق و کلیدواژه‌های تخصصی نماینده.
     */
    public function getPreferences(int $repUserId): array
    {
        $stmt = $this->db->prepare(
            'SELECT commission, keywords, updated_at
             FROM rep_news_preferences
             WHERE rep_user_id = :rep_user_id LIMIT 1'
        );
        $stmt->execute(['rep_user_id' => $repUserId]);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);

        if (!$row) {
            return [
                'commission' => 'عمومی و مشترک',
                'keywords' => ['مسکن', 'اشتغال', 'آب و انرژی', 'تسهیلات'],
                'updated_at' => null,
            ];
        }

        return [
            'commission' => $row['commission'] ?: 'عمومی و مشترک',
            'keywords' => $row['keywords'] ? json_decode($row['keywords'], true) : [],
            'updated_at' => $row['updated_at'],
        ];
    }

    /**
     * ذخیره یا به‌روزرسانی کمیسیون و کلیدواژه‌های تخصصی نماینده.
     */
    public function savePreferences(int $repUserId, ?string $commission, ?array $keywords): void
    {
        $stmt = $this->db->prepare(
            'INSERT INTO rep_news_preferences (rep_user_id, commission, keywords, updated_at)
             VALUES (:rep_user_id, :commission, :keywords, NOW())
             ON DUPLICATE KEY UPDATE
                commission = VALUES(commission),
                keywords = VALUES(keywords),
                updated_at = NOW()'
        );

        $stmt->execute([
            'rep_user_id' => $repUserId,
            'commission' => $commission,
            'keywords' => $keywords !== null ? json_encode($keywords, JSON_UNESCAPED_UNICODE) : null,
        ]);
    }

    /**
     * فهرست اخبار تخصصی با نشانه‌گذاری پین‌شده برای نماینده جاری.
     */
    public function listNews(
        int $repUserId,
        ?string $domainKey = null,
        ?string $search = null,
        bool $onlyPinned = false,
        int $limit = 40
    ): array {
        $conditions = ['1=1'];
        $params = ['rep_user_id' => $repUserId];

        if ($domainKey !== null && $domainKey !== '' && $domainKey !== 'all') {
            $conditions[] = 'n.domain_key = :domain_key';
            $params['domain_key'] = $domainKey;
        }

        if ($search !== null && trim($search) !== '') {
            $conditions[] = '(n.title LIKE :search OR n.summary LIKE :search)';
            $params['search'] = '%' . trim($search) . '%';
        }

        if ($onlyPinned) {
            $conditions[] = 'p.id IS NOT NULL';
        }

        $sql = 'SELECT n.id, n.domain_key, n.title, n.summary, n.ai_bullet_points, n.source_name, n.source_url, n.published_at,
                       CASE WHEN p.id IS NOT NULL THEN 1 ELSE 0 END AS is_pinned,
                       p.pinned_at
                FROM rep_specialized_news n
                LEFT JOIN rep_pinned_news p ON p.news_id = n.id AND p.rep_user_id = :rep_user_id
                WHERE ' . implode(' AND ', $conditions) . '
                ORDER BY is_pinned DESC, n.published_at DESC
                LIMIT ' . (int) $limit;

        $stmt = $this->db->prepare($sql);
        $stmt->execute($params);
        $rows = $stmt->fetchAll(PDO::FETCH_ASSOC);

        return array_map(function ($row) {
            $row['ai_bullet_points'] = $row['ai_bullet_points'] ? json_decode($row['ai_bullet_points'], true) : [];
            $row['is_pinned'] = (bool) $row['is_pinned'];
            return $row;
        }, $rows);
    }

    /**
     * سنجاق کردن یا برداشتن سنجاق یک خبر (Toggle Pin).
     */
    public function togglePin(int $repUserId, int $newsId): bool
    {
        $stmtCheck = $this->db->prepare(
            'SELECT id FROM rep_pinned_news WHERE rep_user_id = :rep_user_id AND news_id = :news_id LIMIT 1'
        );
        $stmtCheck->execute(['rep_user_id' => $repUserId, 'news_id' => $newsId]);
        $existing = $stmtCheck->fetchColumn();

        if ($existing) {
            $stmtDel = $this->db->prepare(
                'DELETE FROM rep_pinned_news WHERE rep_user_id = :rep_user_id AND news_id = :news_id'
            );
            $stmtDel->execute(['rep_user_id' => $repUserId, 'news_id' => $newsId]);
            return false; // unpinned
        } else {
            $stmtIns = $this->db->prepare(
                'INSERT INTO rep_pinned_news (rep_user_id, news_id, pinned_at) VALUES (:rep_user_id, :news_id, NOW())'
            );
            $stmtIns->execute(['rep_user_id' => $repUserId, 'news_id' => $newsId]);
            return true; // pinned
        }
    }

    /**
     * دریافت تمام اخبار پین‌شده برای نماینده (اهم موضوعات).
     */
    public function getPinnedNews(int $repUserId): array
    {
        return $this->listNews($repUserId, null, null, true, 30);
    }

    /**
     * افزودن خبر تخصصی جدید.
     */
    public function createNews(array $data): int
    {
        $stmt = $this->db->prepare(
            'INSERT INTO rep_specialized_news
             (domain_key, title, summary, ai_bullet_points, source_name, source_url, published_at, created_at)
             VALUES
             (:domain_key, :title, :summary, :ai_bullet_points, :source_name, :source_url, :published_at, NOW())'
        );

        $stmt->execute([
            'domain_key' => $data['domain_key'] ?? 'general',
            'title' => $data['title'],
            'summary' => $data['summary'],
            'ai_bullet_points' => isset($data['ai_bullet_points']) ? json_encode($data['ai_bullet_points'], JSON_UNESCAPED_UNICODE) : null,
            'source_name' => $data['source_name'] ?? 'خبرگزاری خانه ملت',
            'source_url' => $data['source_url'] ?? null,
            'published_at' => $data['published_at'] ?? date('Y-m-d H:i:s'),
        ]);

        return (int) $this->db->lastInsertId();
    }
}
