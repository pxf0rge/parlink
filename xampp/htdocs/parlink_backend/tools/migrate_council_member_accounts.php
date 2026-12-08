<?php

declare(strict_types=1);

/**
 * مایگریشن ایجاد حساب کاربری برای اعضای شورای شهر و تفکیک کانال ارتباطی
 * اجرا: php tools/migrate_council_member_accounts.php
 */

$app = require dirname(__DIR__) . '/bootstrap.php';
/** @var PDO $db */
$db = \Parlink\Core\Database::connection($app['config']);

echo "Starting migration for council member accounts and contact channels...\n";

// 1. تغییر نوع ستون role در جدول users تا شامل council_member شود
try {
    $db->exec(
        "ALTER TABLE users MODIFY COLUMN role ENUM('citizen','office_chief','admin','representative','council_member') NOT NULL DEFAULT 'citizen'"
    );
    echo "users: Modified column role to include 'council_member'.\n";
} catch (PDOException $e) {
    echo "users role update note: " . $e->getMessage() . "\n";
}

// 2. افزودن ستون user_id به جدول council_members
$cols = $db->query("SHOW COLUMNS FROM council_members LIKE 'user_id'")->fetchAll();
if (empty($cols)) {
    $db->exec("ALTER TABLE council_members ADD COLUMN user_id BIGINT UNSIGNED NULL DEFAULT NULL AFTER council_id");
    $db->exec("ALTER TABLE council_members ADD INDEX idx_cm_user_id (user_id)");
    try {
        $db->exec("ALTER TABLE council_members ADD CONSTRAINT fk_cm_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL");
    } catch (PDOException $e) {
        // foreign key might fail if orphan data, keep index
    }
    echo "council_members: Added column user_id.\n";
} else {
    echo "council_members: Column user_id already exists.\n";
}

// 3. افزودن ستون scope و council_member_id به جدول contact_requests
$crCols = $db->query("SHOW COLUMNS FROM contact_requests LIKE 'scope'")->fetchAll();
if (empty($crCols)) {
    $db->exec("ALTER TABLE contact_requests ADD COLUMN scope ENUM('parliament','council') NOT NULL DEFAULT 'parliament' AFTER tracking_code");
    $db->exec("ALTER TABLE contact_requests ADD INDEX idx_cr_scope (scope)");
    echo "contact_requests: Added column scope.\n";
} else {
    echo "contact_requests: Column scope already exists.\n";
}

$crMemberCols = $db->query("SHOW COLUMNS FROM contact_requests LIKE 'council_member_id'")->fetchAll();
if (empty($crMemberCols)) {
    $db->exec("ALTER TABLE contact_requests ADD COLUMN council_member_id BIGINT UNSIGNED NULL DEFAULT NULL AFTER representative_id");
    $db->exec("ALTER TABLE contact_requests ADD INDEX idx_cr_council_member (council_member_id)");
    echo "contact_requests: Added column council_member_id.\n";
} else {
    echo "contact_requests: Column council_member_id already exists.\n";
}

// 4. ایجاد حساب کاربری برای اعضای موجود شورا که هنوز اکانت ندارند
$existing = $db->query(
    "SELECT cm.id, cm.full_name, cm.district, cm.commission, cm.photo_url, c.city_id, c.city_name
     FROM council_members cm
     LEFT JOIN councils c ON c.id = cm.council_id
     WHERE cm.user_id IS NULL"
)->fetchAll(PDO::FETCH_ASSOC);

echo "Found " . count($existing) . " council member(s) without user account.\n";
$defaultHash = password_hash('Parlink@1234', PASSWORD_DEFAULT);

$stmtInsertUser = $db->prepare(
    "INSERT INTO users
     (first_name, last_name, phone_number, username, password_hash, city_id, electoral_district, role, profile_completed, is_active, avatar_url)
     VALUES
     (:first_name, :last_name, :phone, :username, :password_hash, :city_id, :electoral_district, 'council_member', 1, 1, :avatar_url)"
);

$stmtUpdateMember = $db->prepare("UPDATE council_members SET user_id = :uid WHERE id = :id");

foreach ($existing as $m) {
    $parts = explode(' ', trim((string)$m['full_name']));
    $firstName = array_shift($parts) ?: 'عضو';
    $lastName = implode(' ', $parts) ?: 'شورا';
    $baseUsername = 'shora_' . $m['id'];
    $phone = '0988' . sprintf('%07d', (int)$m['id']); // unique placeholder phone if no real phone

    // check if username exists
    $chk = $db->prepare("SELECT id FROM users WHERE username = :u LIMIT 1");
    $chk->execute(['u' => $baseUsername]);
    $uRow = $chk->fetch();
    if ($uRow) {
        $baseUsername = 'shora_' . $m['id'] . '_' . bin2hex(random_bytes(2));
    }

    try {
        $stmtInsertUser->execute([
            'first_name' => $firstName,
            'last_name' => $lastName,
            'phone' => $phone,
            'username' => $baseUsername,
            'password_hash' => $defaultHash,
            'city_id' => $m['city_id'] ?? null,
            'electoral_district' => 'شورای اسلامی شهر ' . ($m['city_name'] ?? ''),
            'avatar_url' => $m['photo_url'] ?? null,
        ]);
        $uid = (int)$db->lastInsertId();
        $stmtUpdateMember->execute(['uid' => $uid, 'id' => $m['id']]);
        echo "Created account for member #{$m['id']} ({$m['full_name']}) -> username: {$baseUsername}, initial pass: Parlink@1234\n";
    } catch (PDOException $e) {
        echo "Could not create account for member #{$m['id']}: " . $e->getMessage() . "\n";
    }
}

echo "Migration finished successfully!\n";
