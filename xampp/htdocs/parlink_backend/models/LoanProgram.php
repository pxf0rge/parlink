<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

/**
 * برنامه‌های وام + پروفایل اعتباری سبک کاربر (فاز دمو).
 */
final class LoanProgram
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function listActive(): array
    {
        return $this->db
            ->query('SELECT * FROM loan_programs WHERE is_active = 1 ORDER BY id')
            ->fetchAll();
    }

    public function findById(int $id): ?array
    {
        $stmt = $this->db->prepare('SELECT * FROM loan_programs WHERE id = :id LIMIT 1');
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch();
        return $row === false ? null : $row;
    }

    public function create(array $data): int
    {
        $stmt = $this->db->prepare(
            'INSERT INTO loan_programs
                (title, description, org_name, min_credit_score, max_active_loans,
                 for_rural, min_age, max_age, amount_label, eligibility_notes)
             VALUES
                (:title, :description, :org_name, :min_credit_score, :max_active_loans,
                 :for_rural, :min_age, :max_age, :amount_label, :eligibility_notes)'
        );
        $stmt->execute([
            'title' => $data['title'],
            'description' => $data['description'] ?? null,
            'org_name' => $data['orgName'] ?? null,
            'min_credit_score' => (int) ($data['minCreditScore'] ?? 0),
            'max_active_loans' => (int) ($data['maxActiveLoans'] ?? 99),
            'for_rural' => (int) ($data['forRural'] ?? 0),
            'min_age' => (int) ($data['minAge'] ?? 18),
            'max_age' => (int) ($data['maxAge'] ?? 70),
            'amount_label' => $data['amountLabel'] ?? null,
            'eligibility_notes' => $data['eligibilityNotes'] ?? null,
        ]);
        return (int) $this->db->lastInsertId();
    }

    public function getCreditProfile(int $userId): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT * FROM credit_profiles WHERE user_id = :user_id LIMIT 1'
        );
        $stmt->execute(['user_id' => $userId]);
        $row = $stmt->fetch();
        return $row === false ? null : $row;
    }

    public function saveCreditProfile(array $data): void
    {
        $stmt = $this->db->prepare(
            'INSERT INTO credit_profiles
                (user_id, credit_score, active_loans, income_monthly_label, is_rural_resident, assessed_at)
             VALUES
                (:user_id, :credit_score, :active_loans, :income_monthly_label, :is_rural_resident, NOW())
             ON DUPLICATE KEY UPDATE
                credit_score = VALUES(credit_score),
                active_loans = VALUES(active_loans),
                income_monthly_label = VALUES(income_monthly_label),
                is_rural_resident = VALUES(is_rural_resident),
                assessed_at = NOW()'
        );
        $stmt->execute([
            'user_id' => $data['userId'],
            'credit_score' => (int) $data['creditScore'],
            'active_loans' => (int) $data['activeLoans'],
            'income_monthly_label' => $data['incomeMonthlyLabel'] ?? null,
            'is_rural_resident' => (int) ($data['isRuralResident'] ?? 0),
        ]);
    }
}
