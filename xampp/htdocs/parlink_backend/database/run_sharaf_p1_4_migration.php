<?php

declare(strict_types=1);

/**
 * مهاجرت ایمن و تکرارپذیر P1.4:
 * افزودن ستون مجازی active_lead_marker و قید یکتای uk_sharaf_wg_single_active_lead
 * به جدول sharaf_workgroup_members جهت تضمین وجود حداکثر یک سرگروه فعال در هر کارگروه.
 */

require_once __DIR__ . '/../core/Database.php';

use Parlink\Core\Database;

$config = require __DIR__ . '/../config/config.php';
if (is_file(__DIR__ . '/../config/config.local.php')) {
    $config = array_replace_recursive($config, require __DIR__ . '/../config/config.local.php');
}

$pdo = Database::connection($config);
echo "Running Sharaf P1.4 Single-Active-Lead Constraint Migration...\n";

function sharafP14ColumnExists(PDO $pdo, string $table, string $column): bool
{
    $stmt = $pdo->prepare(
        'SELECT 1 FROM INFORMATION_SCHEMA.COLUMNS
         WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = :t AND COLUMN_NAME = :c LIMIT 1'
    );
    $stmt->execute(['t' => $table, 'c' => $column]);
    return (bool) $stmt->fetchColumn();
}

function sharafP14IndexExists(PDO $pdo, string $table, string $indexName): bool
{
    $stmt = $pdo->prepare(
        'SELECT 1 FROM INFORMATION_SCHEMA.STATISTICS
         WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = :t AND INDEX_NAME = :i LIMIT 1'
    );
    $stmt->execute(['t' => $table, 'i' => $indexName]);
    return (bool) $stmt->fetchColumn();
}

if (!sharafP14ColumnExists($pdo, 'sharaf_workgroup_members', 'active_lead_marker')) {
    $pdo->exec(
        'ALTER TABLE sharaf_workgroup_members
         ADD COLUMN active_lead_marker TINYINT(1)
         GENERATED ALWAYS AS (CASE WHEN status = "active" AND role = "lead" THEN 1 ELSE NULL END) VIRTUAL AFTER role'
    );
    echo "  + Added virtual column sharaf_workgroup_members.active_lead_marker\n";
}

if (!sharafP14IndexExists($pdo, 'sharaf_workgroup_members', 'uk_sharaf_wg_single_active_lead')) {
    $pdo->exec(
        'ALTER TABLE sharaf_workgroup_members
         ADD UNIQUE KEY uk_sharaf_wg_single_active_lead (workgroup_id, active_lead_marker)'
    );
    echo "  + Added unique key sharaf_workgroup_members.uk_sharaf_wg_single_active_lead\n";
}

echo "Sharaf P1.4 Migration completed safely.\n";
