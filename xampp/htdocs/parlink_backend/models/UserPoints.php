<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

final class UserPoints
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function ensureWallet(int $userId): array
    {
        $this->db->prepare(
            'INSERT IGNORE INTO user_points (user_id, balance, lifetime_earned, lifetime_spent)
             VALUES (:uid, 0, 0, 0)'
        )->execute(['uid' => $userId]);
        $row = $this->find($userId);
        return $row ?? [
            'user_id' => $userId,
            'balance' => 0,
            'lifetime_earned' => 0,
            'lifetime_spent' => 0,
        ];
    }

    public function find(int $userId): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT user_id, balance, lifetime_earned, lifetime_spent, updated_at
             FROM user_points WHERE user_id = :uid LIMIT 1'
        );
        $stmt->execute(['uid' => $userId]);
        $row = $stmt->fetch();
        return $row === false ? null : $row;
    }

    /** @return array{applied:bool,balance:int,delta:int} */
    public function apply(
        int $userId,
        int $delta,
        string $reason,
        ?string $refType = null,
        ?string $refId = null,
        ?array $meta = null,
    ): array {
        if ($delta === 0) {
            $w = $this->ensureWallet($userId);
            return ['applied' => false, 'balance' => (int) $w['balance'], 'delta' => 0];
        }

        $this->db->beginTransaction();
        try {
            $this->ensureWallet($userId);
            $lock = $this->db->prepare(
                'SELECT balance, lifetime_earned, lifetime_spent
                 FROM user_points WHERE user_id = :uid FOR UPDATE'
            );
            $lock->execute(['uid' => $userId]);
            $wallet = $lock->fetch();
            if ($wallet === false) {
                throw new \RuntimeException('WALLET_NOT_FOUND');
            }

            $balance = (int) $wallet['balance'];
            $earned = (int) $wallet['lifetime_earned'];
            $spent = (int) $wallet['lifetime_spent'];

            if ($delta < 0 && $balance + $delta < 0) {
                $this->db->rollBack();
                throw new \RuntimeException('INSUFFICIENT_POINTS');
            }

            // ایدم‌پوتنت: اگر قبلاً ثبت شده، دوباره اعمال نکن
            if ($refType !== null && $refId !== null) {
                $exists = $this->db->prepare(
                    'SELECT id, balance_after FROM point_ledger
                     WHERE user_id = :uid AND reason = :reason
                       AND ref_type = :ref_type AND ref_id = :ref_id
                     LIMIT 1'
                );
                $exists->execute([
                    'uid' => $userId,
                    'reason' => $reason,
                    'ref_type' => $refType,
                    'ref_id' => $refId,
                ]);
                $prev = $exists->fetch();
                if ($prev !== false) {
                    $this->db->commit();
                    return [
                        'applied' => false,
                        'balance' => (int) $prev['balance_after'],
                        'delta' => 0,
                    ];
                }
            }

            $newBalance = $balance + $delta;
            if ($delta > 0) {
                $earned += $delta;
            } else {
                $spent += abs($delta);
            }

            $this->db->prepare(
                'UPDATE user_points
                 SET balance = :b, lifetime_earned = :e, lifetime_spent = :s
                 WHERE user_id = :uid'
            )->execute([
                'b' => $newBalance,
                'e' => $earned,
                's' => $spent,
                'uid' => $userId,
            ]);

            $this->db->prepare(
                'INSERT INTO point_ledger
                    (user_id, delta, balance_after, reason, ref_type, ref_id, meta_json)
                 VALUES
                    (:uid, :delta, :balance_after, :reason, :ref_type, :ref_id, :meta)'
            )->execute([
                'uid' => $userId,
                'delta' => $delta,
                'balance_after' => $newBalance,
                'reason' => $reason,
                'ref_type' => $refType,
                'ref_id' => $refId,
                'meta' => $meta === null ? null : json_encode($meta, JSON_UNESCAPED_UNICODE),
            ]);

            $this->db->commit();
            return ['applied' => true, 'balance' => $newBalance, 'delta' => $delta];
        } catch (\Throwable $e) {
            if ($this->db->inTransaction()) {
                $this->db->rollBack();
            }
            throw $e;
        }
    }

    /** @return list<array<string,mixed>> */
    public function ledger(int $userId, int $limit = 30): array
    {
        $limit = max(1, min(100, $limit));
        $stmt = $this->db->prepare(
            'SELECT id, delta, balance_after, reason, ref_type, ref_id, created_at
             FROM point_ledger
             WHERE user_id = :uid
             ORDER BY id DESC
             LIMIT ' . $limit
        );
        $stmt->execute(['uid' => $userId]);
        return $stmt->fetchAll() ?: [];
    }

    public function sumTodayByReason(int $userId, string $reason): int
    {
        $stmt = $this->db->prepare(
            'SELECT COALESCE(SUM(delta), 0) FROM point_ledger
             WHERE user_id = :uid AND reason = :reason
               AND created_at >= CURDATE()'
        );
        $stmt->execute(['uid' => $userId, 'reason' => $reason]);
        return (int) $stmt->fetchColumn();
    }
}
