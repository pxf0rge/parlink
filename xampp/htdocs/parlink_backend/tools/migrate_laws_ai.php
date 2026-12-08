<?php

declare(strict_types=1);

$app = require dirname(__DIR__) . '/bootstrap.php';
/** @var PDO $db */
$db = \Parlink\Core\Database::connection($app['config']);

$columns = [
    'body_text_raw' => ['def' => 'LONGTEXT NULL', 'after' => 'body_text'],
    'text_rewritten_at' => ['def' => 'DATETIME NULL DEFAULT NULL', 'after' => 'body_text_raw'],
    'title_raw' => ['def' => 'VARCHAR(500) NULL DEFAULT NULL', 'after' => 'title'],
];

foreach ($columns as $column => $meta) {
    $stmt = $db->prepare(
        'SELECT COUNT(*) FROM information_schema.COLUMNS
         WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = \'laws\' AND COLUMN_NAME = :column'
    );
    $stmt->execute(['column' => $column]);
    if ((int) $stmt->fetchColumn() > 0) {
        echo "Column {$column} already exists.\n";
        continue;
    }

    $db->exec("ALTER TABLE laws ADD COLUMN {$column} {$meta['def']} AFTER {$meta['after']}");
    echo "Added column {$column}.\n";
}

// Backfill official titles for rows that only have the display title.
$updated = $db->exec(
    'UPDATE laws
     SET title_raw = title
     WHERE title_raw IS NULL OR TRIM(title_raw) = \'\''
);
echo "Backfilled title_raw for {$updated} row(s).\n";
echo "Migration complete.\n";
