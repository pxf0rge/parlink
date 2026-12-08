<?php

declare(strict_types=1);

/**
 * Seed داده نمایشی برای «پیشنهادهای مردمی» (حمایت شهروندان) و «رسانه».
 *
 * ایدم‌پوتنت است: اگر داده‌ها از قبل موجود باشند، دوباره اضافه نمی‌کند.
 * اجرا:  php tools/seed_community_media.php   (از پوشه parlink_backend)
 */

$config = require __DIR__ . '/../config/config.php';
$localConfigPath = __DIR__ . '/../config/config.local.php';
if (is_file($localConfigPath)) {
    $config = array_replace_recursive($config, require $localConfigPath);
}
require_once __DIR__ . '/../core/Database.php';

use Parlink\Core\Database;

$db = Database::connection($config);
$db->exec('SET NAMES utf8mb4');

/** نگاشت نام شهر در اپ به نام واقعی در جدول cities */
$cityNameMap = [
    'بیرجند' => 'بیرجند',
    'قائن' => 'قاین',
    'قاین' => 'قاین',
    'سربیشه' => 'سربیشه',
    'خوسف' => 'خوسف',
    'درمیان' => 'درمیان',
    'نهبندان' => 'نهبندان',
    'فردوس' => 'فردوس',
    'بشرویه' => 'بشرویه',
    'طبس' => 'طبس',
];

$cityCache = [];

function cityId(string $label, array &$cache): ?int
{
    global $cityNameMap;
    $name = $cityNameMap[$label] ?? $label;
    if (array_key_exists($name, $cache)) {
        return $cache[$name];
    }
    $stmt = $GLOBALS['db']->prepare('SELECT id FROM cities WHERE name = :name ORDER BY is_active DESC, id ASC LIMIT 1');
    $stmt->execute(['name' => $name]);
    $id = $stmt->fetchColumn();
    $cache[$name] = $id === false ? null : (int) $id;
    return $cache[$name];
}

/** کاربر شهروند دمو — بر اساس سکانس تلفن یکتا */
$userBySeq = [];

function demoUser(int $seq, string $firstName, string $lastName, ?string $cityLabel): int
{
    if (isset($GLOBALS['userBySeq'][$seq])) {
        return (int) $GLOBALS['userBySeq'][$seq];
    }
    $phone = '0915' . sprintf('%07d', $seq);
    $stmt = $GLOBALS['db']->prepare('SELECT id FROM users WHERE phone_number = :phone LIMIT 1');
    $stmt->execute(['phone' => $phone]);
    $id = $stmt->fetchColumn();
    if ($id === false) {
        $cityId = $cityLabel !== null ? cityId($cityLabel, $GLOBALS['cityCache']) : null;
        $ins = $GLOBALS['db']->prepare(
            'INSERT INTO users (first_name, last_name, phone_number, city_id, role, profile_completed, is_active)
             VALUES (:f, :l, :p, :c, \'citizen\', 1, 1)'
        );
        $ins->execute(['f' => $firstName, 'l' => $lastName, 'p' => $phone, 'c' => $cityId]);
        $id = (int) $GLOBALS['db']->lastInsertId();
    } else {
        $id = (int) $id;
    }
    $GLOBALS['userBySeq'][$seq] = $id;
    return $id;
}

$db = $GLOBALS['db'];
$cityCache = &$GLOBALS['cityCache'];

// ---------- ۱) کاربران حمایت‌کننده (تا آستانه ۱۲۴ نفر در هر پیشنهاد) ----------
$firstNames = ['علی', 'مریم', 'حسین', 'زهرا', 'رضا', 'فاطمه', 'مهدی', 'سمیه', 'محمد', 'نرگس',
    'امیر', 'الهام', 'حسن', 'فرشته', 'مجید', 'آیدا', 'سعید', 'زینب', 'حمید', 'سارا'];
$lastNames = ['رضایی', 'کریمی', 'محمدی', 'احمدی', 'ناصری', 'موسوی', 'اکبری', 'شریفی', 'توکلی', 'قاسمی',
    'حسینی', 'جعفری', 'صادقی', 'عباسی', 'مرادی', 'کاظمی', 'رحیمی', 'عسگری', 'سلطانی', 'باقری'];
$supporterCities = ['بیرجند', 'قاین', 'سربیشه', 'خوسف', 'نهبندان', 'فردوس', 'بشرویه'];
$supporterIds = [];
for ($i = 0; $i < 300; $i++) {
    $city = $supporterCities[$i % count($supporterCities)];
    $supporterIds[] = demoUser(1 + $i, $firstNames[$i % 20], $lastNames[intdiv($i, 20)], $city);
}

// ---------- ۲) پیشنهادهای پرمخاطب (مطابق دموی هر دو اپ) ----------
$suggestions = [
    [
        'title' => 'توسعه حمل‌ونقل عمومی در شهر',
        'type' => 'حمل‌ونقل شهری',
        'author' => ['علی', 'رضایی'],
        'city' => 'بیرجند',
        'supportTarget' => 124,
        'daysAgo' => 8,
        'description' => 'با توجه به افزایش ترافیک شهری، پیشنهاد می‌شود ناوگان اتوبوس‌رانی توسعه یابد، خطوط بی‌آرتی در مسیرهای پرتردد ایجاد شود و ایستگاه‌های موجود برای دسترسی افراد دارای معلولیت مناسب‌سازی شوند. اجرای این طرح ضمن کاهش آلودگی هوا، هزینه جابه‌جایی شهروندان را نیز کم می‌کند.',
    ],
    [
        'title' => 'بهبود وضعیت پارک‌های شهری',
        'type' => 'فضای سبز و شهری',
        'author' => ['مریم', 'کریمی'],
        'city' => 'بیرجند',
        'supportTarget' => 68,
        'daysAgo' => 16,
        'description' => 'پیشنهاد بازسازی و نگهداری مستمر پارک‌های محله‌ای، افزایش فضای سبز، نصب وسایل ورزشی سالم و روشنایی مناسب معابر داخل پارک‌هاست تا خانواده‌ها بتوانند با اطمینان بیشتری از این فضاها استفاده کنند.',
    ],
    [
        'title' => 'توسعه کتابخانه‌های عمومی',
        'type' => 'فرهنگی و آموزشی',
        'author' => ['حسین', 'محمدی'],
        'city' => 'قاین',
        'supportTarget' => 23,
        'daysAgo' => 24,
        'description' => 'با توجه به جمعیت دانشجویی استان، پیشنهاد احداث کتابخانه مرکزی با سالن مطالعه شبانه‌روزی و افزایش منابع تخصصی در کتابخانه‌های موجود شهرستان‌ها ارائه می‌شود.',
    ],
    [
        'title' => 'افزایش بودجه مدارس مناطق کم‌برخوردار',
        'type' => 'آموزش',
        'author' => ['زهرا', 'احمدی'],
        'city' => 'سربیشه',
        'supportTarget' => 12,
        'daysAgo' => 31,
        'description' => 'پیشنهاد اختصاص اعتبار ویژه برای تجهیز مدارس مناطق کم‌برخوردار، تعمیر ساختمان‌های فرسوده و تأمین معلم برای کلاس‌های چندپایه روستایی است تا عدالت آموزشی در استان تقویت شود.',
    ],
    [
        'title' => 'ساماندهی پیاده‌روها برای تردد ایمن',
        'type' => 'شهرسازی',
        'author' => ['رضا', 'ناصری'],
        'city' => 'بیرجند',
        'supportTarget' => 8,
        'daysAgo' => 38,
        'description' => 'در بسیاری از خیابان‌های اصلی، پیاده‌روها ناهموار و بدون شیب ورود برای ویلچر هستند. پیشنهاد اصلاح تدریجی پیاده‌روها و نصب علائم مناسب ارائه می‌شود.',
    ],
];

$insertedSuggestions = 0;
foreach ($suggestions as $s) {
    $stmt = $db->prepare('SELECT id FROM suggestions WHERE title = :title LIMIT 1');
    $stmt->execute(['title' => $s['title']]);
    $existing = $stmt->fetchColumn();
    if ($existing !== false) {
        continue;
    }

    $authorSeq = 900 + $insertedSuggestions;
    $authorId = demoUser($authorSeq, $s['author'][0], $s['author'][1], $s['city']);
    $suggestionCityId = cityId($s['city'], $cityCache);

    $ins = $db->prepare(
        'INSERT INTO suggestions
            (author_id, suggestion_type, location_scope, title, description,
             publish_to_people_network, status, support_count, related_domains, city_id, created_at)
         VALUES
            (:author, :type, \'city\', :title, :description, 1, \'published\', 0, NULL, :city, DATE_SUB(NOW(), INTERVAL :days DAY))'
    );
    $ins->execute([
        'author' => $authorId,
        'type' => $s['type'],
        'title' => $s['title'],
        'description' => $s['description'],
        'city' => $suggestionCityId,
        'days' => $s['daysAgo'],
    ]);
    $suggestionId = (int) $db->lastInsertId();

    $target = min($s['supportTarget'], count($supporterIds));
    $support = $db->prepare(
        'INSERT IGNORE INTO suggestion_supports (suggestion_id, user_id) VALUES (:sid, :uid)'
    );
    for ($i = 0; $i < $target; $i++) {
        $support->execute(['sid' => $suggestionId, 'uid' => $supporterIds[$i]]);
    }
    $db->prepare('UPDATE suggestions SET support_count = :c WHERE id = :id')
        ->execute(['c' => $target, 'id' => $suggestionId]);

    $insertedSuggestions++;
    echo 'پیشنهاد افزوده شد: ' . $s['title'] . ' (' . $target . ' حمایت)' . PHP_EOL;
}

// ---------- ۳) رسانه‌های تأییدشده و محتوای آن‌ها ----------
$mediaOrgs = [
    [
        'name' => 'پایگاه خبری شهر فردا',
        'type' => 'web_news',
        'manager' => ['علی', 'توکلی'],
        'city' => 'بیرجند',
        'license' => '۸۴۵۱۲',
        'issuer' => 'هیئت نظارت بر مطبوعات',
        'expiry' => '۱۴۰۶/۰۹/۰۱',
        'description' => 'پایگاه خبری محلی فعال در حوزه شهری، عمرانی و اجتماعی استان خراسان جنوبی؛ پوشش مستمر طرح‌های توسعه شهری و پیگیری مطالبات مردمی.',
        'posts' => [
            ['daysAgo' => 9, 'likes' => 87, 'body' => 'گزارش میدانی از وضعیت پروژه راه‌سازی منطقه: پیشرفت فیزیکی به ۷۵٪ رسیده و طبق اعلام پیمانکار، بخش اصلی مسیر تا پایان پاییز آماده بهره‌برداری خواهد بود. ناظران محلی اما نسبت به کیفیت آسفالت در برخی مقاطع ابراز نگرانی کرده‌اند.'],
            ['daysAgo' => 14, 'likes' => 41, 'body' => 'پیگیری اعتبارات آبیاری نوین در باغات عناب: جلسه مشترک نماینده استان با سازمان جهاد کشاورزی برگزار شد و مقرر گردید سهم آورده کشاورزان کاهش یابد.'],
        ],
    ],
    [
        'name' => 'روزنامه امید خراسان جنوبی',
        'type' => 'newspaper',
        'manager' => ['سارا', 'محمدی'],
        'city' => 'بیرجند',
        'license' => '۱۹۴۵۶',
        'issuer' => 'وزارت فرهنگ و ارشاد اسلامی',
        'expiry' => '۱۴۰۷/۰۲/۱۵',
        'description' => 'روزنامه محلی با رویکرد اجتماعی-اقتصادی؛ گزارش‌های میدانی از وضعیت آموزش، بهداشت و معیشت مردم استان.',
        'posts' => [
            ['daysAgo' => 11, 'likes' => 64, 'body' => 'بازسازی ۱۲ مدرسه فرسوده در شهرستان‌های سربیشه و درمیان به پایان رسید؛ با این حساب ۳۸۰ دانش‌آموز از ابتدای سال تحصیلی در کلاس‌های استاندارد درس می‌خوانند.'],
            ['daysAgo' => 18, 'likes' => 28, 'body' => 'گزارش تصویری: استقبال شهروندان از نمایشگاه صنایع دستی و محصولات محلی در مرکز شهر؛ غرفه‌داران خواستار دائمی شدن بازارچه شدند.'],
        ],
    ],
];

foreach ($mediaOrgs as $org) {
    $stmt = $db->prepare('SELECT id FROM media_organizations WHERE name = :name LIMIT 1');
    $stmt->execute(['name' => $org['name']]);
    $existing = $stmt->fetchColumn();
    if ($existing !== false) {
        continue;
    }

    $managerSeq = 930 + array_search($org['name'], array_column($mediaOrgs, 'name'), true);
    $ownerId = demoUser($managerSeq, $org['manager'][0], $org['manager'][1], $org['city']);
    $ins = $db->prepare(
        'INSERT INTO media_organizations
            (user_id, name, media_type, responsible_name, province, city,
             license_number, license_issuer, license_expiry, description,
             verification_status, status_note)
         VALUES
            (:owner, :name, :type, :manager, \'خراسان جنوبی\', :city, :license, :issuer, :expiry, :description, \'approved\',
             \'حساب رسانه تأیید شد؛ محتوای این رسانه در شبکه افراد نمایش داده می‌شود.\')'
    );
    $ins->execute([
        'owner' => $ownerId,
        'name' => $org['name'],
        'type' => $org['type'],
        'manager' => $org['manager'][0] . ' ' . $org['manager'][1],
        'city' => $org['city'],
        'license' => $org['license'],
        'issuer' => $org['issuer'],
        'expiry' => $org['expiry'],
        'description' => $org['description'],
    ]);
    $mediaId = (int) $db->lastInsertId();

    foreach ($org['posts'] as $post) {
        $db->prepare(
            'INSERT INTO media_posts (media_id, body, like_count, created_at)
             VALUES (:media, :body, :likes, DATE_SUB(NOW(), INTERVAL :days DAY))'
        )->execute([
            'media' => $mediaId,
            'body' => $post['body'],
            'likes' => $post['likes'],
            'days' => $post['daysAgo'],
        ]);
    }
    echo 'رسانه افزوده شد: ' . $org['name'] . PHP_EOL;
}

echo PHP_EOL . 'seed_community_media: تمام شد. کاربران دمو: ' . count($supporterIds) . PHP_EOL;
