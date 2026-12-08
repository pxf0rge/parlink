<?php

declare(strict_types=1);

/**
 * مهاجرت «مسکن‌ها» — ظرفیت عددی اسکان + تعداد نفرات درخواست:
 *  ۱) افزودن ستون capacity و created_by_user_id به support_resources
 *  ۲) افزودن ستون people_count به support_requests
 *  ۳) پر کردن ظرفیت برای اسکان‌گاه‌های موجود + درج مسکن‌های نمایشی در چند استان
 *     (برای تست فیلتر استان/شهر در اپ شهروندان)
 *
 * ایدم‌پوتنت است: اجرای مجدد داده تکراری اضافه نمی‌کند.
 * اجرا:  php tools/migrate_housing_capacity.php   (از پوشه parlink_backend)
 */

$app = require dirname(__DIR__) . '/bootstrap.php';
/** @var PDO $db */
$db = \Parlink\Core\Database::connection($app['config']);

$addColumn = static function (string $table, string $definition, string $column) use ($db): void {
    $stmt = $db->prepare("SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = :t AND COLUMN_NAME = :c");
    $stmt->execute(['t' => $table, 'c' => $column]);
    if ((int) $stmt->fetchColumn() > 0) {
        echo "SKIP: {$table}.{$column} وجود دارد\n";
        return;
    }
    $db->exec("ALTER TABLE `{$table}` ADD COLUMN {$definition}");
    echo "OK: {$table}.{$column} اضافه شد\n";
};

$addColumn('support_resources', 'capacity INT UNSIGNED NULL DEFAULT NULL AFTER cost_label', 'capacity');
$addColumn(
    'support_resources',
    'created_by_user_id BIGINT UNSIGNED NULL DEFAULT NULL AFTER source_url',
    'created_by_user_id'
);
$addColumn('support_requests', 'people_count INT UNSIGNED NOT NULL DEFAULT 1 AFTER category', 'people_count');

// ظرفیت پیش‌فرض برای اسکان‌گاه‌های موجودی که هنوز ظرفیت ندارند
$db->exec(
    "UPDATE support_resources
        SET capacity = CASE
            WHEN title LIKE '%مهمان‌سرا%' THEN 300
            WHEN title LIKE '%هتل%' THEN 40
            WHEN title LIKE '%بهزیستی%' THEN 60
            ELSE 120
        END
      WHERE category = 'accommodation' AND capacity IS NULL"
);
echo "ظرفیت اسکان‌گاه‌های موجود پر شد\n";

// --- مسکن‌های نمایشی اضافه (چند استان برای تست فیلتر) --------------------------
$stmt = $db->prepare(
    'SELECT COUNT(*) FROM support_resources WHERE title = :title AND category = :cat'
);
$insert = $db->prepare(
    'INSERT INTO support_resources
        (category, subcategory, title, description, province, city, address, phone,
         cost_label, capacity, capacity_label, eligibility, is_active)
     VALUES
        (:category, :subcategory, :title, :description, :province, :city, :address, :phone,
         :cost_label, :capacity, :capacity_label, :eligibility, 1)'
);
$housings = [
    ['مسکن معرفی‌شده دفتر نماینده — مشهد', 'مسکن حمایتی', 'مسکن حمایتی دفتر نماینده (مشهد)', 'واحدهای اسکان رایگان موقت برای خانواده‌های در راه‌مانده و بیماران با معرفی دفتر نماینده.', 'خراسان رضوی', 'مشهد', 'بلوار وکیل‌آباد، مجتمع فرهنگی — معرفی از دفتر نماینده', '۰۵۱-۳۲۲۰۰۰۰۰', 'رایگان', 25, 'ظرفیت ۲۵ نفر', 'خانواده‌های معرفی‌شده دفتر؛ اولویت بیماران'],
    ['مسکن معرفی‌شده دفتر نماینده — اصفهان', 'مسکن حمایتی', 'مسکن حمایتی دفتر نماینده (اصفهان)', 'اسکان نیم‌بها در مهمان‌سرای هماهنگ‌شده برای مسافران و راهماندگان.', 'اصفهان', 'اصفهان', 'خیابان چهارباغ بالا — هماهنگی با دفتر نماینده', '۰۳۱-۳۲۲۵۵۵۰۰', 'نیم‌بها', 18, 'ظرفیت ۱۸ نفر', 'مسافران و راهماندگان معرفی‌شده'],
    ['مسکن معرفی‌شده دفتر نماینده — تبریز', 'مسکن حمایتی', 'مسکن حمایتی دفتر نماینده (تبریز)', 'اقامت موقت رایگان برای خانواده‌های کم‌برخوردار با معرفی مددکاری.', 'آذربایجان شرقی', 'تبریز', 'منطقه ائل‌گلی — ساختمان فرهنگی دفتر', '۰۴۱-۳۳۳۰۰۰۰۰', 'رایگان', 12, 'ظرفیت ۱۲ نفر', 'خانواده‌های معرفی‌شده مددکاری'],
    ['مسکن معرفی‌شده دفتر نماینده — شیراز', 'مسکن حمایتی', 'مسکن حمایتی دفتر نماینده (شیراز)', 'واحدهای اسکان موقت بیماران و همراهان آنان در نزدیکی بیمارستان‌ها.', 'فارس', 'شیراز', 'بلوار چمران — جنب بیمارستان اصلی شهر', '۰۷۱-۳۶۲۲۴۰۰۰', 'رایگان', 30, 'ظرفیت ۳۰ نفر', 'بیماران و همراهان معرفی‌شده'],
];
foreach ($housings as $housing) {
    $stmt->execute(['title' => $housing[2], 'cat' => 'accommodation']);
    if ((int) $stmt->fetchColumn() > 0) {
        echo "SKIP: {$housing[2]}\n";
        continue;
    }
    $insert->execute([
        'category' => 'accommodation',
        'subcategory' => $housing[0],
        'title' => $housing[2],
        'description' => $housing[3],
        'province' => $housing[4],
        'city' => $housing[5],
        'address' => $housing[6],
        'phone' => $housing[7],
        'cost_label' => $housing[8],
        'capacity' => $housing[9],
        'capacity_label' => $housing[10],
        'eligibility' => $housing[11],
    ]);
    echo "OK: {$housing[2]}\n";
}

echo "migrate_housing_capacity: تمام شد.\n";