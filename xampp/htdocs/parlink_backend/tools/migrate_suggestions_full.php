<?php

declare(strict_types=1);

/**
 * Migration to add attachments, geographic scope, target office, timeline,
 * official response, and clarification fields to the suggestions table.
 *
 * Usage: php tools/migrate_suggestions_full.php
 */

require dirname(__DIR__) . '/bootstrap.php';
$config = $GLOBALS['config'];
$db = \Parlink\Core\Database::connection($config);

$columnsToAdd = [
    'attachment_url' => 'VARCHAR(500) NULL DEFAULT NULL AFTER description',
    'attachment_name' => 'VARCHAR(255) NULL DEFAULT NULL AFTER attachment_url',
    'attachment_size' => 'BIGINT UNSIGNED NULL DEFAULT NULL AFTER attachment_name',
    'attachment_mime' => 'VARCHAR(128) NULL DEFAULT NULL AFTER attachment_size',
    'attachments_json' => 'JSON NULL DEFAULT NULL AFTER attachment_mime',
    'province_id' => 'INT UNSIGNED NULL DEFAULT NULL AFTER city_id',
    'province_name' => 'VARCHAR(100) NULL DEFAULT NULL AFTER province_id',
    'city_name' => 'VARCHAR(100) NULL DEFAULT NULL AFTER province_name',
    'neighborhood_name' => 'VARCHAR(150) NULL DEFAULT NULL AFTER city_name',
    'target_representative_id' => 'BIGINT UNSIGNED NULL DEFAULT NULL AFTER neighborhood_name',
    'target_office_name' => 'VARCHAR(200) NULL DEFAULT NULL AFTER target_representative_id',
    'timeline_json' => 'JSON NULL DEFAULT NULL AFTER target_office_name',
    'official_response' => 'TEXT NULL DEFAULT NULL AFTER timeline_json',
    'official_response_at' => 'TIMESTAMP NULL DEFAULT NULL AFTER official_response',
    'official_responder_name' => 'VARCHAR(150) NULL DEFAULT NULL AFTER official_response_at',
    'clarification_requested' => 'TINYINT(1) NOT NULL DEFAULT 0 AFTER official_responder_name',
    'clarification_question' => 'TEXT NULL DEFAULT NULL AFTER clarification_requested',
    'clarification_answer' => 'TEXT NULL DEFAULT NULL AFTER clarification_question',
    'clarification_attachment_url' => 'VARCHAR(500) NULL DEFAULT NULL AFTER clarification_answer',
    'clarification_attachment_name' => 'VARCHAR(255) NULL DEFAULT NULL AFTER clarification_attachment_url',
    'clarification_answered_at' => 'TIMESTAMP NULL DEFAULT NULL AFTER clarification_attachment_name',
];

$existingColumns = [];
$stmt = $db->query('DESCRIBE suggestions');
foreach ($stmt->fetchAll(PDO::FETCH_ASSOC) as $row) {
    $existingColumns[strtolower($row['Field'])] = true;
}

foreach ($columnsToAdd as $col => $definition) {
    if (isset($existingColumns[strtolower($col)])) {
        echo "Column {$col} already exists on suggestions.\n";
        continue;
    }
    $sql = "ALTER TABLE suggestions ADD COLUMN {$col} {$definition}";
    $db->exec($sql);
    echo "Added column {$col} to suggestions.\n";
}

echo "Migration finished successfully.\n";
