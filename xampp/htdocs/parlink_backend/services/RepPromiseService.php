<?php

declare(strict_types=1);

namespace Parlink\Services;

use Parlink\Models\RepPromise;
use PDO;
use RuntimeException;

final class RepPromiseService
{
    private const STATUSES = ['planned', 'inProgress', 'delayed', 'done'];

    public function __construct(
        private readonly RepPromise $promises,
        private readonly PDO $db,
    ) {
    }

    /** @return list<array<string, mixed>> */
    public function list(array $user): array
    {
        $repId = $this->resolveOfficeRepId($user);
        return array_map([$this, 'serialize'], $this->promises->listForRep($repId));
    }

    public function create(array $user, array $body): array
    {
        $this->ensureCanWrite($user);
        $repId = $this->resolveOfficeRepId($user);
        $title = trim((string) ($body['title'] ?? ''));
        $description = trim((string) ($body['description'] ?? ''));
        if ($title === '' || $description === '') {
            throw new RuntimeException('VALIDATION_EMPTY');
        }
        $progress = max(0, min(100, (int) ($body['progress'] ?? 0)));
        $status = (string) ($body['status'] ?? $this->statusFromProgress($progress));
        if (!in_array($status, self::STATUSES, true)) {
            $status = $this->statusFromProgress($progress);
        }
        $id = $this->promises->create([
            'repUserId' => $repId,
            'title' => mb_substr($title, 0, 200),
            'description' => $description,
            'category' => mb_substr(trim((string) ($body['category'] ?? 'عمومی')) ?: 'عمومی', 0, 80),
            'madeLabel' => $this->nullableTrim($body['madeDateLabel'] ?? $body['madeLabel'] ?? null, 40),
            'dueLabel' => $this->nullableTrim($body['dueDateLabel'] ?? $body['dueLabel'] ?? null, 40),
            'progress' => $progress,
            'status' => $status,
            'updatesJson' => null,
            'relatedJson' => isset($body['related']) && is_array($body['related'])
                ? json_encode(array_values($body['related']), JSON_UNESCAPED_UNICODE)
                : null,
        ]);
        $row = $this->promises->findById($id);
        if ($row === null) {
            throw new RuntimeException('PROMISE_NOT_FOUND');
        }
        return $this->serialize($row);
    }

    public function addProgress(array $user, int $id, array $body): array
    {
        $this->ensureCanWrite($user);
        $row = $this->requireOwned($user, $id);
        $title = trim((string) ($body['title'] ?? ''));
        $description = trim((string) ($body['description'] ?? ''));
        if ($title === '') {
            throw new RuntimeException('VALIDATION_EMPTY');
        }
        $progress = max(0, min(100, (int) ($body['progress'] ?? $row['progress'])));
        $status = $this->statusFromProgress($progress);
        $updates = $this->decodeList($row['updates_json'] ?? null);
        $now = date('Y-m-d H:i:s');
        $updates[] = [
            'title' => $title,
            'description' => $description,
            'at' => $now,
            'progressAfter' => $progress,
        ];
        $this->promises->update($id, [
            'progress' => $progress,
            'status' => $status,
            'updates_json' => json_encode($updates, JSON_UNESCAPED_UNICODE),
        ]);
        return $this->serialize($this->promises->findById($id) ?? $row);
    }

    public function patch(array $user, int $id, array $body): array
    {
        $this->ensureCanWrite($user);
        $this->requireOwned($user, $id);
        $fields = [];
        if (isset($body['title'])) {
            $t = trim((string) $body['title']);
            if ($t === '') {
                throw new RuntimeException('VALIDATION_EMPTY');
            }
            $fields['title'] = mb_substr($t, 0, 200);
        }
        if (isset($body['description'])) {
            $fields['description'] = trim((string) $body['description']);
        }
        if (isset($body['category'])) {
            $fields['category'] = mb_substr(trim((string) $body['category']) ?: 'عمومی', 0, 80);
        }
        if (isset($body['status'])) {
            $st = (string) $body['status'];
            if (!in_array($st, self::STATUSES, true)) {
                throw new RuntimeException('INVALID_STATUS');
            }
            $fields['status'] = $st;
        }
        if (isset($body['progress'])) {
            $fields['progress'] = max(0, min(100, (int) $body['progress']));
            if (!isset($fields['status'])) {
                $fields['status'] = $this->statusFromProgress((int) $fields['progress']);
            }
        }
        if ($fields === []) {
            throw new RuntimeException('VALIDATION_EMPTY');
        }
        $this->promises->update($id, $fields);
        $fresh = $this->promises->findById($id);
        if ($fresh === null) {
            throw new RuntimeException('PROMISE_NOT_FOUND');
        }
        return $this->serialize($fresh);
    }

    private function requireOwned(array $user, int $id): array
    {
        $row = $this->promises->findById($id);
        if ($row === null) {
            throw new RuntimeException('PROMISE_NOT_FOUND');
        }
        $repId = $this->resolveOfficeRepId($user);
        if ((int) $row['rep_user_id'] !== $repId) {
            throw new RuntimeException('FORBIDDEN');
        }
        return $row;
    }

    private function ensureCanWrite(array $user): void
    {
        $role = (string) ($user['role'] ?? '');
        if (!in_array($role, ['representative', 'office_chief', 'admin'], true)) {
            throw new RuntimeException('FORBIDDEN');
        }
    }

    private function resolveOfficeRepId(array $user): int
    {
        $role = (string) ($user['role'] ?? '');
        $uid = (int) ($user['id'] ?? 0);
        if ($role === 'representative' || $role === 'admin') {
            return $uid;
        }
        if ($role === 'office_chief') {
            $supervisor = isset($user['supervisor_user_id']) && $user['supervisor_user_id'] !== null
                ? (int) $user['supervisor_user_id']
                : 0;
            if ($supervisor <= 0) {
                $stmt = $this->db->prepare(
                    'SELECT supervisor_user_id FROM users WHERE id = :id LIMIT 1'
                );
                $stmt->execute(['id' => $uid]);
                $supervisor = (int) ($stmt->fetchColumn() ?: 0);
            }
            if ($supervisor <= 0) {
                throw new RuntimeException('FORBIDDEN');
            }
            return $supervisor;
        }
        throw new RuntimeException('FORBIDDEN');
    }

    private function statusFromProgress(int $progress): string
    {
        return match (true) {
            $progress >= 100 => 'done',
            $progress <= 0 => 'planned',
            default => 'inProgress',
        };
    }

    /** @param array<string, mixed> $row */
    private function serialize(array $row): array
    {
        $updates = [];
        foreach ($this->decodeList($row['updates_json'] ?? null) as $item) {
            $at = (string) ($item['at'] ?? '');
            $updates[] = [
                'title' => (string) ($item['title'] ?? ''),
                'description' => (string) ($item['description'] ?? ''),
                'dateLabel' => $at !== '' ? $at : (string) ($item['dateLabel'] ?? ''),
                'progressAfter' => (int) ($item['progressAfter'] ?? 0),
            ];
        }
        $related = [];
        foreach ($this->decodeList($row['related_json'] ?? null) as $item) {
            $related[] = is_string($item) ? $item : (string) ($item['title'] ?? '');
        }

        return [
            'id' => (int) $row['id'],
            'title' => (string) $row['title'],
            'description' => (string) $row['description'],
            'category' => (string) ($row['category'] ?? 'عمومی'),
            'madeDateLabel' => (string) ($row['made_label'] ?? ''),
            'dueDateLabel' => (string) ($row['due_label'] ?? ''),
            'progress' => (int) ($row['progress'] ?? 0),
            'status' => (string) ($row['status'] ?? 'planned'),
            'updates' => $updates,
            'related' => $related,
            'createdAt' => (string) ($row['created_at'] ?? ''),
        ];
    }

    /** @return list<mixed> */
    private function decodeList(mixed $raw): array
    {
        if ($raw === null || $raw === '') {
            return [];
        }
        if (is_array($raw)) {
            return $raw;
        }
        $decoded = json_decode((string) $raw, true);
        return is_array($decoded) ? $decoded : [];
    }

    private function nullableTrim(mixed $value, int $max): ?string
    {
        if ($value === null) {
            return null;
        }
        $text = trim((string) $value);
        return $text === '' ? null : mb_substr($text, 0, $max);
    }
}
