<?php

declare(strict_types=1);

namespace Parlink\Services;

use Parlink\Models\RepVoteStance;
use PDO;
use RuntimeException;

final class RepVoteStanceService
{
    private const TYPES = ['vote', 'stance'];
    private const RESULTS = ['for', 'against', 'abstain', 'unavailable'];

    public function __construct(
        private readonly RepVoteStance $model,
        private readonly PDO $db,
    ) {
    }

    /** @return list<array<string, mixed>> */
    public function listPublic(int $repUserId, ?string $type = null, ?string $query = null): array
    {
        if ($repUserId <= 0) {
            throw new RuntimeException('REP_NOT_FOUND');
        }
        return array_map(
            [$this, 'serialize'],
            $this->model->listForRep($repUserId, $type, $query)
        );
    }

    /** @return list<array<string, mixed>> */
    public function listMine(array $user, ?string $type = null, ?string $query = null): array
    {
        $repId = $this->resolveOfficeRepId($user);
        return $this->listPublic($repId, $type, $query);
    }

    public function create(array $user, array $body): array
    {
        $this->ensureCanWrite($user);
        $repId = $this->resolveOfficeRepId($user);
        $title = trim((string) ($body['title'] ?? ''));
        if ($title === '') {
            throw new RuntimeException('VALIDATION_EMPTY');
        }
        $type = (string) ($body['entryType'] ?? $body['type'] ?? 'vote');
        if (!in_array($type, self::TYPES, true)) {
            $type = 'vote';
        }
        $result = null;
        if ($type === 'vote') {
            $raw = strtolower(trim((string) ($body['voteResult'] ?? $body['result'] ?? 'for')));
            $result = in_array($raw, self::RESULTS, true) ? $raw : 'for';
        }
        $id = $this->model->create([
            'repUserId' => $repId,
            'entryType' => $type,
            'title' => mb_substr($title, 0, 220),
            'body' => $this->nullableTrim($body['body'] ?? $body['description'] ?? null),
            'voteResult' => $result,
            'stageLabel' => $this->nullableTrim($body['stageLabel'] ?? $body['stage'] ?? null, 160),
            'sourceLabel' => $this->nullableTrim($body['sourceLabel'] ?? $body['source'] ?? null, 220),
            'sourceUrl' => $this->nullableTrim($body['sourceUrl'] ?? null, 500),
            'actionLabel' => $this->nullableTrim($body['actionLabel'] ?? null, 120),
            'publishedAt' => $this->parseDate($body['publishedAt'] ?? null) ?? date('Y-m-d H:i:s'),
        ]);
        $row = $this->model->findById($id);
        if ($row === null) {
            throw new RuntimeException('ENTRY_NOT_FOUND');
        }
        return $this->serialize($row);
    }

    public function update(array $user, int $id, array $body): array
    {
        $this->ensureCanWrite($user);
        $row = $this->requireOwned($user, $id);
        $fields = [];
        if (isset($body['title'])) {
            $t = trim((string) $body['title']);
            if ($t === '') {
                throw new RuntimeException('VALIDATION_EMPTY');
            }
            $fields['title'] = mb_substr($t, 0, 220);
        }
        if (array_key_exists('body', $body) || array_key_exists('description', $body)) {
            $fields['body'] = $this->nullableTrim($body['body'] ?? $body['description'] ?? null);
        }
        if (isset($body['entryType']) || isset($body['type'])) {
            $type = (string) ($body['entryType'] ?? $body['type']);
            if (!in_array($type, self::TYPES, true)) {
                throw new RuntimeException('INVALID_TYPE');
            }
            $fields['entry_type'] = $type;
        }
        if (isset($body['voteResult']) || isset($body['result'])) {
            $raw = strtolower(trim((string) ($body['voteResult'] ?? $body['result'])));
            if (!in_array($raw, self::RESULTS, true)) {
                throw new RuntimeException('INVALID_RESULT');
            }
            $fields['vote_result'] = $raw;
        }
        if (array_key_exists('stageLabel', $body) || array_key_exists('stage', $body)) {
            $fields['stage_label'] = $this->nullableTrim($body['stageLabel'] ?? $body['stage'] ?? null, 160);
        }
        if (array_key_exists('sourceLabel', $body) || array_key_exists('source', $body)) {
            $fields['source_label'] = $this->nullableTrim($body['sourceLabel'] ?? $body['source'] ?? null, 220);
        }
        if (array_key_exists('sourceUrl', $body)) {
            $fields['source_url'] = $this->nullableTrim($body['sourceUrl'] ?? null, 500);
        }
        if (array_key_exists('actionLabel', $body)) {
            $fields['action_label'] = $this->nullableTrim($body['actionLabel'] ?? null, 120);
        }
        if (isset($body['publishedAt'])) {
            $fields['published_at'] = $this->parseDate($body['publishedAt']) ?? $row['published_at'];
        }
        if ($fields === []) {
            throw new RuntimeException('VALIDATION_EMPTY');
        }
        $this->model->update($id, $fields);
        return $this->serialize($this->model->findById($id) ?? $row);
    }

    public function delete(array $user, int $id): void
    {
        $this->ensureCanWrite($user);
        $this->requireOwned($user, $id);
        $this->model->delete($id);
    }

    /** @return array<string, mixed> */
    private function serialize(array $row): array
    {
        return [
            'id' => (int) ($row['id'] ?? 0),
            'repUserId' => (int) ($row['rep_user_id'] ?? 0),
            'entryType' => (string) ($row['entry_type'] ?? 'vote'),
            'title' => (string) ($row['title'] ?? ''),
            'body' => $row['body'] ?? null,
            'voteResult' => $row['vote_result'] ?? null,
            'stageLabel' => $row['stage_label'] ?? null,
            'sourceLabel' => $row['source_label'] ?? null,
            'sourceUrl' => $row['source_url'] ?? null,
            'actionLabel' => $row['action_label'] ?? null,
            'publishedAt' => $row['published_at'] ?? $row['created_at'] ?? null,
            'createdAt' => $row['created_at'] ?? null,
        ];
    }

    private function requireOwned(array $user, int $id): array
    {
        $row = $this->model->findById($id);
        if ($row === null) {
            throw new RuntimeException('ENTRY_NOT_FOUND');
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
        $selfId = (int) ($user['id'] ?? 0);
        if ($role === 'office_chief') {
            $supervisorId = isset($user['supervisor_user_id']) && $user['supervisor_user_id'] !== null
                ? (int) $user['supervisor_user_id']
                : 0;
            if ($supervisorId <= 0) {
                $stmt = $this->db->prepare(
                    'SELECT supervisor_user_id FROM users WHERE id = :id LIMIT 1'
                );
                $stmt->execute(['id' => $selfId]);
                $supervisorId = (int) ($stmt->fetchColumn() ?: 0);
            }
            if ($supervisorId <= 0) {
                throw new RuntimeException('FORBIDDEN');
            }
            return $supervisorId;
        }
        return $selfId;
    }

    private function nullableTrim(mixed $value, int $max = 0): ?string
    {
        if ($value === null) {
            return null;
        }
        $s = trim((string) $value);
        if ($s === '') {
            return null;
        }
        if ($max > 0) {
            return mb_substr($s, 0, $max);
        }
        return $s;
    }

    private function parseDate(mixed $value): ?string
    {
        if ($value === null) {
            return null;
        }
        $s = trim((string) $value);
        if ($s === '') {
            return null;
        }
        $ts = strtotime($s);
        if ($ts === false) {
            return null;
        }
        return date('Y-m-d H:i:s', $ts);
    }
}
