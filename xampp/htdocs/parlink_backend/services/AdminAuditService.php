<?php

declare(strict_types=1);

namespace Parlink\Services;

use PDO;
use Parlink\Utils\Request;

final class AdminAuditService
{
    private const MUTATION_LIMIT_PER_MINUTE = 90;
    private ?bool $tableExistsCache = null;

    public function __construct(private readonly PDO $db)
    {
    }

    public function ensureTable(): void
    {
        if ($this->tableExists()) {
            return;
        }
        $this->db->exec(
            'CREATE TABLE IF NOT EXISTS admin_audit_logs (
                id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
                actor_id INT UNSIGNED NOT NULL,
                action VARCHAR(80) NOT NULL,
                target_type VARCHAR(60) NOT NULL,
                target_id INT UNSIGNED NULL,
                meta_json JSON NULL,
                ip VARCHAR(45) NULL,
                user_agent VARCHAR(255) NULL,
                created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
                KEY idx_admin_audit_created (created_at),
                KEY idx_admin_audit_actor (actor_id, created_at),
                KEY idx_admin_audit_action (action, created_at),
                KEY idx_admin_audit_target (target_type, target_id)
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci'
        );
        $this->tableExistsCache = true;
    }

    /**
     * @param array<string,mixed> $actor raw user row from JWT resolution
     * @param array<string,mixed>|null $meta
     */
    public function record(
        array $actor,
        string $action,
        string $targetType,
        ?int $targetId = null,
        ?array $meta = null
    ): void {
        $this->ensureTable();
        $metaJson = null;
        if ($meta !== null) {
            $clean = $this->sanitizeMeta($meta);
            $encoded = json_encode($clean, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
            $metaJson = $encoded === false ? null : $encoded;
        }
        $ua = substr((string) ($_SERVER['HTTP_USER_AGENT'] ?? ''), 0, 255);
        $stmt = $this->db->prepare(
            'INSERT INTO admin_audit_logs
                (actor_id, action, target_type, target_id, meta_json, ip, user_agent)
             VALUES
                (:actor_id, :action, :target_type, :target_id, :meta_json, :ip, :ua)'
        );
        $stmt->execute([
            'actor_id' => (int) ($actor['id'] ?? 0),
            'action' => substr($action, 0, 80),
            'target_type' => substr($targetType, 0, 60),
            'target_id' => $targetId,
            'meta_json' => $metaJson,
            'ip' => Request::clientIp(),
            'ua' => $ua !== '' ? $ua : null,
        ]);
    }

    /** محدودیت نرم روی اکشن‌های تغییر‌دهنده ادمین */
    public function enforceMutationRateLimit(int $actorId): void
    {
        if ($actorId <= 0 || !$this->tableExists()) {
            return;
        }
        $stmt = $this->db->prepare(
            'SELECT COUNT(*) FROM admin_audit_logs
             WHERE actor_id = :id AND created_at >= (NOW() - INTERVAL 1 MINUTE)'
        );
        $stmt->execute(['id' => $actorId]);
        $count = (int) $stmt->fetchColumn();
        if ($count >= self::MUTATION_LIMIT_PER_MINUTE) {
            throw new \RuntimeException('ADMIN_RATE_LIMITED');
        }
    }

    /** @param array<string,mixed> $q */
    public function list(array $q): array
    {
        $this->ensureTable();
        $page = max(1, (int) ($q['page'] ?? 1));
        $perPage = min(100, max(1, (int) ($q['perPage'] ?? 30)));
        $offset = ($page - 1) * $perPage;

        $where = ['1=1'];
        $params = [];

        $action = trim((string) ($q['action'] ?? ''));
        if ($action !== '') {
            $where[] = 'a.action = :action';
            $params['action'] = $action;
        }
        $scope = trim((string) ($q['scope'] ?? ''));
        if ($scope === 'sharaf') {
            $where[] = "a.action LIKE 'sharaf.%'";
        } elseif ($scope === 'users') {
            $where[] = "(a.action LIKE 'users.%' OR a.action LIKE 'representative%')";
        } elseif ($scope === 'content') {
            $where[] = "(a.action LIKE 'laws.%' OR a.action LIKE 'law_game.%' OR a.action LIKE 'home_cms.%' OR a.action LIKE 'civic_%' OR a.action LIKE 'suggestions.%')";
        } elseif ($scope === 'ops') {
            $where[] = "(a.action LIKE 'media.%' OR a.action LIKE 'support.%' OR a.action LIKE 'network.%' OR a.action LIKE 'interviews.%' OR a.action LIKE 'virtual_sessions.%' OR a.action LIKE 'meetings.%')";
        }
        $targetType = trim((string) ($q['targetType'] ?? ''));
        if ($targetType !== '') {
            $where[] = 'a.target_type = :tt';
            $params['tt'] = $targetType;
        }
        $actorId = (int) ($q['actorId'] ?? 0);
        if ($actorId > 0) {
            $where[] = 'a.actor_id = :aid';
            $params['aid'] = $actorId;
        }
        $targetId = (int) ($q['targetId'] ?? 0);
        if ($targetId > 0) {
            $where[] = 'a.target_id = :tid';
            $params['tid'] = $targetId;
        }
        $from = trim((string) ($q['from'] ?? ''));
        if ($from !== '' && preg_match('/^\d{4}-\d{2}-\d{2}/', $from)) {
            $where[] = 'a.created_at >= :from';
            $params['from'] = strlen($from) === 10 ? $from . ' 00:00:00' : $from;
        }
        $to = trim((string) ($q['to'] ?? ''));
        if ($to !== '' && preg_match('/^\d{4}-\d{2}-\d{2}/', $to)) {
            $where[] = 'a.created_at <= :to';
            $params['to'] = strlen($to) === 10 ? $to . ' 23:59:59' : $to;
        }
        $search = trim((string) ($q['q'] ?? ''));
        if ($search !== '') {
            $where[] = '(a.action LIKE :q1 OR a.target_type LIKE :q2 OR CAST(a.meta_json AS CHAR) LIKE :q3
                        OR u.phone_number LIKE :q4 OR u.first_name LIKE :q5 OR u.last_name LIKE :q6)';
            $like = '%' . $search . '%';
            $params['q1'] = $like;
            $params['q2'] = $like;
            $params['q3'] = $like;
            $params['q4'] = $like;
            $params['q5'] = $like;
            $params['q6'] = $like;
        }

        $sqlWhere = implode(' AND ', $where);
        $countStmt = $this->db->prepare(
            "SELECT COUNT(*) FROM admin_audit_logs a
             LEFT JOIN users u ON u.id = a.actor_id
             WHERE {$sqlWhere}"
        );
        $countStmt->execute($params);
        $total = (int) $countStmt->fetchColumn();

        $stmt = $this->db->prepare(
            "SELECT a.*, u.first_name, u.last_name, u.phone_number, u.role AS actor_role
             FROM admin_audit_logs a
             LEFT JOIN users u ON u.id = a.actor_id
             WHERE {$sqlWhere}
             ORDER BY a.id DESC
             LIMIT {$perPage} OFFSET {$offset}"
        );
        $stmt->execute($params);
        $rows = $stmt->fetchAll() ?: [];

        $items = [];
        foreach ($rows as $row) {
            $meta = null;
            if (!empty($row['meta_json'])) {
                $decoded = json_decode((string) $row['meta_json'], true);
                $meta = is_array($decoded) ? $decoded : null;
            }
            $items[] = [
                'id' => (int) $row['id'],
                'actorId' => (int) $row['actor_id'],
                'actorName' => trim(($row['first_name'] ?? '') . ' ' . ($row['last_name'] ?? '')),
                'actorPhone' => $row['phone_number'] ?? null,
                'actorRole' => $row['actor_role'] ?? null,
                'action' => (string) $row['action'],
                'targetType' => (string) $row['target_type'],
                'targetId' => $row['target_id'] !== null ? (int) $row['target_id'] : null,
                'meta' => $meta,
                'ip' => $row['ip'] ?? null,
                'userAgent' => $row['user_agent'] ?? null,
                'createdAt' => $row['created_at'],
            ];
        }

        return [
            'items' => $items,
            'page' => $page,
            'perPage' => $perPage,
            'total' => $total,
            'totalPages' => max(1, (int) ceil($total / $perPage)),
            'filters' => [
                'actions' => $this->distinctColumn('action'),
                'targetTypes' => $this->distinctColumn('target_type'),
            ],
        ];
    }

    /** @return array<string,mixed> */
    public function securityOverview(): array
    {
        $admins = (int) $this->db->query(
            "SELECT COUNT(*) FROM users WHERE role='admin' AND deleted_at IS NULL AND is_active=1"
        )->fetchColumn();
        $inactiveAdmins = (int) $this->db->query(
            "SELECT COUNT(*) FROM users WHERE role='admin' AND deleted_at IS NULL AND is_active=0"
        )->fetchColumn();

        $auditTotal = 0;
        $last24h = 0;
        if ($this->tableExists()) {
            $auditTotal = (int) $this->db->query('SELECT COUNT(*) FROM admin_audit_logs')->fetchColumn();
            $last24h = (int) $this->db->query(
                'SELECT COUNT(*) FROM admin_audit_logs WHERE created_at >= (NOW() - INTERVAL 1 DAY)'
            )->fetchColumn();
        }

        return [
            'activeAdmins' => $admins,
            'inactiveAdmins' => $inactiveAdmins,
            'auditTotal' => $auditTotal,
            'auditLast24h' => $last24h,
            'mutationRateLimitPerMinute' => self::MUTATION_LIMIT_PER_MINUTE,
            'checks' => [
                ['id' => 'admin_role_gate', 'label' => 'دروازه نقش admin روی /api/admin/*', 'ok' => true],
                ['id' => 'inactive_block', 'label' => 'مسدودسازی ادمین غیرفعال', 'ok' => true],
                ['id' => 'audit_log', 'label' => 'جدول admin_audit_logs', 'ok' => $this->tableExists()],
                ['id' => 'rate_limit', 'label' => 'محدودیت نرخ اکشن‌های تغییردهنده', 'ok' => true],
                ['id' => 'last_admin_guard', 'label' => 'محافظ آخرین ادمین فعال', 'ok' => true],
                ['id' => 'fine_grained_roles', 'label' => 'نقش‌های ریز (moderator)', 'ok' => false, 'note' => 'تعویق تا نیاز محصول'],
            ],
        ];
    }

    /** @return list<string> */
    private function distinctColumn(string $column): array
    {
        if (!in_array($column, ['action', 'target_type'], true)) {
            return [];
        }
        $rows = $this->db->query(
            "SELECT DISTINCT {$column} AS v FROM admin_audit_logs ORDER BY v ASC LIMIT 200"
        )->fetchAll() ?: [];
        $out = [];
        foreach ($rows as $row) {
            $out[] = (string) $row['v'];
        }
        return $out;
    }

    /** @param array<string,mixed> $meta */
    private function sanitizeMeta(array $meta): array
    {
        $blocked = ['password', 'token', 'accessToken', 'refreshToken', 'code', 'otp', 'secret'];
        $out = [];
        foreach ($meta as $key => $value) {
            $k = (string) $key;
            if (in_array($k, $blocked, true)) {
                continue;
            }
            if (is_array($value)) {
                $out[$k] = $this->sanitizeMeta($value);
            } elseif (is_string($value)) {
                $out[$k] = mb_substr($value, 0, 500);
            } elseif (is_scalar($value) || $value === null) {
                $out[$k] = $value;
            }
        }
        return $out;
    }

    private function tableExists(): bool
    {
        if ($this->tableExistsCache !== null) {
            return $this->tableExistsCache;
        }
        $rows = $this->db->query("SHOW TABLES LIKE 'admin_audit_logs'")->fetchAll();
        $this->tableExistsCache = !empty($rows);
        return $this->tableExistsCache;
    }
}
