<?php

declare(strict_types=1);

/**
 * مهاجرت + دادهٔ اولیه دستگاه‌های اجرایی.
 * اجرا: php tools/migrate_executive_agencies.php
 */

$app = require dirname(__DIR__) . '/bootstrap.php';
/** @var PDO $db */
$db = \Parlink\Core\Database::connection($app['config']);

$sqlFile = dirname(__DIR__) . '/database/executive_agencies_schema.sql';
$sql = (string) file_get_contents($sqlFile);
$sql = preg_replace('/^USE\s+\w+\s*;/mi', '', $sql) ?? $sql;
$sql = preg_replace('/^\s*--.*$/m', '', $sql) ?? $sql;

foreach (array_filter(array_map('trim', explode(';', $sql))) as $statement) {
    if ($statement === '') {
        continue;
    }
    try {
        $db->exec($statement);
        echo 'OK: ' . substr(preg_replace('/\s+/', ' ', $statement) ?? $statement, 0, 70) . "…\n";
    } catch (Throwable $e) {
        $msg = $e->getMessage();
        if (str_contains($msg, 'already exists') || str_contains($msg, 'Duplicate')) {
            echo "SKIP: {$msg}\n";
            continue;
        }
        fwrite(STDERR, "FAIL: {$msg}\n");
        exit(1);
    }
}

$seed = [
    [
        'name' => 'وزارت کشور',
        'short_name' => 'کشور',
        'category' => 'ministry',
        'description' => 'امور داخلی، استانداری‌ها، شوراها و امنیت داخلی.',
        'phone' => '۰۲۱-۶۶۴۰۹۰۱۰',
        'email' => 'info@moi.ir',
        'website' => 'https://www.moi.ir',
        'address' => 'تهران، خیابان فاطمی',
        'contact_person' => 'دفتر روابط عمومی',
        'sort_order' => 10,
    ],
    [
        'name' => 'وزارت راه و شهرسازی',
        'short_name' => 'راه',
        'category' => 'ministry',
        'description' => 'حمل‌ونقل، راه‌ها، مسکن و شهرسازی.',
        'phone' => '۰۲۱-۶۶۱۵۸۰۰۰',
        'email' => 'info@mrud.ir',
        'website' => 'https://www.mrud.ir',
        'address' => 'تهران، میدان آرژانتین',
        'contact_person' => 'دفتر ارتباطات مردمی',
        'sort_order' => 20,
    ],
    [
        'name' => 'وزارت نیرو',
        'short_name' => 'نیرو',
        'category' => 'ministry',
        'description' => 'برق، آب و انرژی‌های تجدیدپذیر.',
        'phone' => '۰۲۱-۸۱۶۰۶۰۰۰',
        'email' => 'info@moe.gov.ir',
        'website' => 'https://www.moe.gov.ir',
        'address' => 'تهران، خیابان فلسطین',
        'contact_person' => 'مرکز ارتباطات',
        'sort_order' => 30,
    ],
    [
        'name' => 'وزارت بهداشت، درمان و آموزش پزشکی',
        'short_name' => 'بهداشت',
        'category' => 'ministry',
        'description' => 'سلامت عمومی، درمان و آموزش پزشکی.',
        'phone' => '۰۲۱-۸۱۴۵۰۰۰۰',
        'email' => 'info@behdasht.gov.ir',
        'website' => 'https://behdasht.gov.ir',
        'address' => 'تهران، خیابان حافظ',
        'contact_person' => 'سامانه ۱۹۰ / روابط عمومی',
        'sort_order' => 40,
    ],
    [
        'name' => 'وزارت آموزش و پرورش',
        'short_name' => 'آموزش',
        'category' => 'ministry',
        'description' => 'مدارس، معلمان و برنامه‌های آموزشی.',
        'phone' => '۰۲۱-۸۲۲۸۰۰۰۰',
        'email' => 'info@medu.ir',
        'website' => 'https://www.medu.ir',
        'address' => 'تهران، خیابان ایرانشهر',
        'contact_person' => 'دفتر پاسخگویی',
        'sort_order' => 50,
    ],
    [
        'name' => 'وزارت تعاون، کار و رفاه اجتماعی',
        'short_name' => 'کار',
        'category' => 'ministry',
        'description' => 'اشتغال، بیمه و رفاه اجتماعی.',
        'phone' => '۰۲۱-۸۱۲۳۰۰۰۰',
        'email' => 'info@mcls.gov.ir',
        'website' => 'https://www.mcls.gov.ir',
        'address' => 'تهران، خیابان آزادی',
        'contact_person' => 'مرکز ارتباطات مردمی',
        'sort_order' => 60,
    ],
    [
        'name' => 'سازمان برنامه و بودجه کشور',
        'short_name' => 'برنامه',
        'category' => 'organization',
        'description' => 'بودجه‌ریزی، برنامه‌ریزی ملی و نظارت بر طرح‌ها.',
        'phone' => '۰۲۱-۳۳۳۵۵۰۰۰',
        'email' => 'info@mporg.ir',
        'website' => 'https://www.mporg.ir',
        'address' => 'تهران، خیابان بهشتی',
        'contact_person' => 'دفتر ریاست',
        'sort_order' => 70,
    ],
    [
        'name' => 'سازمان حفاظت محیط زیست',
        'short_name' => 'محیط زیست',
        'category' => 'organization',
        'description' => 'حفاظت از محیط زیست و نظارت بر آلاینده‌ها.',
        'phone' => '۰۲۱-۸۸۲۳۳۰۰۱',
        'email' => 'info@doe.ir',
        'website' => 'https://www.doe.ir',
        'address' => 'تهران، پارک پردیسان',
        'contact_person' => 'روابط عمومی',
        'sort_order' => 80,
    ],
    [
        'name' => 'شهرداری تهران',
        'short_name' => 'شهرداری',
        'category' => 'municipal',
        'description' => 'خدمات شهری، حمل‌ونقل و پروژه‌های عمرانی شهر تهران.',
        'phone' => '۱۳۷',
        'email' => 'info@tehran.ir',
        'website' => 'https://www.tehran.ir',
        'address' => 'تهران، بهشت',
        'province' => 'تهران',
        'contact_person' => 'سامانه ۱۳۷',
        'sort_order' => 90,
    ],
    [
        'name' => 'استانداری تهران',
        'short_name' => 'استانداری',
        'category' => 'provincial',
        'description' => 'هماهنگی دستگاه‌های اجرایی استان تهران.',
        'phone' => '۰۲۱-۸۸۹۰۱۰۰۰',
        'email' => 'info@ostan-th.ir',
        'website' => 'https://www.ostan-th.ir',
        'address' => 'تهران، خیابان فلسطین',
        'province' => 'تهران',
        'contact_person' => 'دفتر استاندار',
        'sort_order' => 100,
    ],
];

$insert = $db->prepare(
    'INSERT INTO executive_agencies
    (name, short_name, category, description, phone, email, website, address, province, contact_person, sort_order, is_active)
    SELECT :name, :short_name, :category, :description, :phone, :email, :website, :address, :province, :contact_person, :sort_order, 1
    FROM DUAL
    WHERE NOT EXISTS (SELECT 1 FROM executive_agencies WHERE name = :name2)'
);

$added = 0;
foreach ($seed as $row) {
    $insert->execute([
        'name' => $row['name'],
        'name2' => $row['name'],
        'short_name' => $row['short_name'],
        'category' => $row['category'],
        'description' => $row['description'],
        'phone' => $row['phone'],
        'email' => $row['email'],
        'website' => $row['website'],
        'address' => $row['address'],
        'province' => $row['province'] ?? null,
        'contact_person' => $row['contact_person'],
        'sort_order' => $row['sort_order'],
    ]);
    if ($insert->rowCount() > 0) {
        $added++;
    }
}

$count = (int) $db->query('SELECT COUNT(*) FROM executive_agencies')->fetchColumn();
echo "DONE seed_added={$added} agencies_total={$count}\n";
