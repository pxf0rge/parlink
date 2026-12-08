import sys
import os
import json

sys.path.insert(0, r"c:\Parlink")
import tools.deploy_backend as d

sys.stdout.reconfigure(encoding="utf-8")

c = d.connect()

php_script = """<?php
$config = require '/var/www/parlinkapp/parlink_backend/config/config.php';
$localConfigPath = '/var/www/parlinkapp/parlink_backend/config/config.local.php';
if (is_file($localConfigPath)) {
    $config = array_replace_recursive($config, require $localConfigPath);
}
$dbConfig = $config['database'] ?? $config['db'] ?? [];
$host = $dbConfig['host'] ?? '127.0.0.1';
$port = (int)($dbConfig['port'] ?? 3306);
$dbname = $dbConfig['name'] ?? 'parlink';
$user = $dbConfig['username'] ?? $dbConfig['user'] ?? 'root';
$pass = $dbConfig['password'] ?? $dbConfig['pass'] ?? '';
$charset = $dbConfig['charset'] ?? 'utf8mb4';

$backupDir = '/var/backups/parlink';
if (!is_dir($backupDir)) {
    mkdir($backupDir, 0750, true);
}

$now = date('Ymd_His');
$backupFile = "{$backupDir}/zero-state-{$now}.sql.gz";

// 1. Take mysqldump with --no-tablespaces
$pwdArg = $pass !== '' ? "-p" . escapeshellarg($pass) : "";
$cmd = "mysqldump -h " . escapeshellarg($host) . " -P " . escapeshellarg($port) . " -u " . escapeshellarg($user) . " {$pwdArg} --single-transaction --no-tablespaces --routines " . escapeshellarg($dbname) . " | gzip > " . escapeshellarg($backupFile);
exec($cmd, $out, $ret);

if ($ret !== 0 || !file_exists($backupFile) || filesize($backupFile) < 1000) {
    echo json_encode([
        'status' => 'error',
        'message' => "mysqldump failed with exit code {$ret}",
        'backupFile' => $backupFile,
        'size' => file_exists($backupFile) ? filesize($backupFile) : 0
    ], JSON_UNESCAPED_UNICODE);
    exit(1);
}

$backupSize = filesize($backupFile);

// Verify restorable by listing tables from dump
$verifyCmd = "zcat " . escapeshellarg($backupFile) . " | grep -E '^-- Table structure for table' | wc -l";
$tableCountInDump = (int)trim(shell_exec($verifyCmd));

// Connect PDO to inspect tables and admin
$dsn = "mysql:host={$host};port={$port};dbname={$dbname};charset={$charset}";
$pdo = new PDO($dsn, $user, $pass, [
    PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
    PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
]);

// Get all tables in database
$tablesStmt = $pdo->query("SHOW TABLES");
$allTables = $tablesStmt->fetchAll(PDO::FETCH_COLUMN);

$counts = [];
foreach ($allTables as $t) {
    try {
        $c = $pdo->query("SELECT COUNT(*) FROM `{$t}`")->fetchColumn();
        $counts[$t] = (int)$c;
    } catch (Exception $e) {
        $counts[$t] = 'ERROR';
    }
}

// Get admin accounts (select all columns without assuming column names)
$adminStmt = $pdo->query("SELECT * FROM users WHERE role = 'admin'");
$admins = $adminStmt->fetchAll();
// Sanitize sensitive fields from admin output if password_hash exists
foreach ($admins as &$admin) {
    if (isset($admin['password_hash'])) $admin['password_hash'] = '***';
    if (isset($admin['password'])) $admin['password'] = '***';
}

// Get uploads directory info
$uploadsDir = '/var/www/parlinkapp/parlink_backend/uploads';
$uploadsSizeCmd = "du -sh " . escapeshellarg($uploadsDir) . " 2>/dev/null";
$uploadsSize = trim(shell_exec($uploadsSizeCmd));
$uploadsFilesCmd = "find " . escapeshellarg($uploadsDir) . " -type f | wc -l";
$uploadsCount = (int)trim(shell_exec($uploadsFilesCmd));

// List subdirectories in uploads
$uploadsSubdirsCmd = "du -sh " . escapeshellarg($uploadsDir) . "/* 2>/dev/null";
$uploadsSubdirs = trim(shell_exec($uploadsSubdirsCmd));

echo json_encode([
    'status' => 'success',
    'backupFile' => $backupFile,
    'backupSize' => $backupSize,
    'backupSizeHuman' => round($backupSize / (1024 * 1024), 2) . ' MB',
    'tableCountInDump' => $tableCountInDump,
    'totalTables' => count($allTables),
    'counts' => $counts,
    'admins' => $admins,
    'uploads' => [
        'dir' => $uploadsDir,
        'size' => $uploadsSize,
        'fileCount' => $uploadsCount,
        'subdirs' => $uploadsSubdirs,
    ]
], JSON_UNESCAPED_UNICODE | JSON_PRETTY_PRINT);
"""

sftp = c.open_sftp()
with sftp.file('/tmp/zero_state_step1.php', 'w') as f:
    f.write(php_script)
sftp.close()

res = d.run(c, "php /tmp/zero_state_step1.php")
d.run(c, "rm -f /tmp/zero_state_step1.php")
print(res)
c.close()
