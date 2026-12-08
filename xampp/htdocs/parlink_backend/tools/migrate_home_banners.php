<?php

declare(strict_types=1);

require dirname(__DIR__) . '/bootstrap.php';

echo "Checking home_banners schema...\n";

$hasImg = false;
$stmt = $db->query("DESCRIBE home_banners");
foreach ($stmt->fetchAll(PDO::FETCH_ASSOC) as $col) {
    if ($col['Field'] === 'image_url') {
        $hasImg = true;
        break;
    }
}

if (!$hasImg) {
    $db->exec("ALTER TABLE home_banners ADD COLUMN image_url VARCHAR(500) NULL DEFAULT NULL AFTER icon");
    echo "Added column image_url to home_banners.\n";
} else {
    echo "Column image_url already exists.\n";
}

// Check count
$count = (int) $db->query("SELECT COUNT(*) FROM home_banners")->fetchColumn();
echo "Current home_banners count: {$count}\n";

if ($count === 0) {
    echo "Seeding default banners...\n";
    $db->exec("
        INSERT INTO home_banners (title, description, cta_text, icon, link_route, sort_order, is_active) VALUES
        ('بازی کن، مجلس را بشناس', 'دانش حقوقی با تجربه جذاب بازی و کسب امتیاز', 'شروع بازی', 'book', 'law_game', 1, 1),
        ('قوانین مصوب', 'بانک قوانین کشور، جست‌وجوی هوشمند و تحلیل مواد قانونی', 'مشاهده قوانین', 'lamp', 'laws', 2, 1),
        ('نماینده من', 'ارتباط با نمایندگان حاضر در پارلینک و پیگیری مطالبات', 'ورود', 'people', 'my_representative', 3, 1)
    ");
    echo "Seeded 3 default banners.\n";
}

echo "Done.\n";
