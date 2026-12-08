<?php

declare(strict_types=1);

/**
 * مایگریشن و سید جامع شورای شهر (City Council) برای تمامی ۳۱ مرکز استان کشور
 * همراه با اعضای شورا، حساب‌های کاربری متناظر، کمیسیون‌ها، مصوبات نمونه و اتاق‌های گفتگو
 * 
 * اجرا: php tools/seed_comprehensive_city_councils.php
 */

$app = require dirname(__DIR__) . '/bootstrap.php';
/** @var PDO $db */
$db = \Parlink\Core\Database::connection($app['config']);

echo "=== شروع سید جامع شورای شهر و شبکه استانی برای ۳۱ استان کشور ===\n";

// ۱. نگاشت ۳۱ استان و شناسه‌های مرکز استان
$capMap = [
    100 => ['name' => 'اراک', 'city_id' => 1000001001101, 'pname' => 'مرکزی'],
    101 => ['name' => 'رشت', 'city_id' => 1010005001129, 'pname' => 'گیلان'],
    102 => ['name' => 'ساری', 'city_id' => 1020007001169, 'pname' => 'مازندران'],
    103 => ['name' => 'تبریز', 'city_id' => 1030003001214, 'pname' => 'آذربایجان شرقی'],
    104 => ['name' => 'ارومیه', 'city_id' => 1040001001235, 'pname' => 'آذربایجان غربی'],
    105 => ['name' => 'کرمانشاه', 'city_id' => 1050002001258, 'pname' => 'کرمانشاه'],
    106 => ['name' => 'اهواز', 'city_id' => 1060003001272, 'pname' => 'خوزستان'],
    107 => ['name' => 'شیراز', 'city_id' => 1070007001309, 'pname' => 'فارس'],
    108 => ['name' => 'کرمان', 'city_id' => 1080008001346, 'pname' => 'کرمان'],
    109 => ['name' => 'مشهد', 'city_id' => 10900016001392, 'pname' => 'خراسان رضوی'],
    110 => ['name' => 'اصفهان', 'city_id' => 1100002001406, 'pname' => 'اصفهان'],
    111 => ['name' => 'زاهدان', 'city_id' => 1110005001451, 'pname' => 'سیستان و بلوچستان'],
    112 => ['name' => 'سنندج', 'city_id' => 1120004001458, 'pname' => 'کردستان'],
    113 => ['name' => 'همدان', 'city_id' => 1130004001475, 'pname' => 'همدان'],
    114 => ['name' => 'شهرکرد', 'city_id' => 1140002001482, 'pname' => 'چهارمحال و بختیاری'],
    115 => ['name' => 'خرم آباد', 'city_id' => 1150003001496, 'pname' => 'لرستان'],
    116 => ['name' => 'ایلام', 'city_id' => 1160001001500, 'pname' => 'ایلام'],
    117 => ['name' => 'یاسوج', 'city_id' => 1170001001512, 'pname' => 'کهگیلویه و بویراحمد'],
    118 => ['name' => 'بوشهر', 'city_id' => 1180001001517, 'pname' => 'بوشهر'],
    119 => ['name' => 'زنجان', 'city_id' => 1190004001534, 'pname' => 'زنجان'],
    120 => ['name' => 'سمنان', 'city_id' => 1200002001542, 'pname' => 'سمنان'],
    121 => ['name' => 'یزد', 'city_id' => 1210005001562, 'pname' => 'یزد'],
    122 => ['name' => 'بندر عباس', 'city_id' => 1220002001567, 'pname' => 'هرمزگان'],
    123 => ['name' => 'تهران', 'city_id' => 1230001001576, 'pname' => 'تهران'],
    124 => ['name' => 'اردبیل', 'city_id' => 1240001001195, 'pname' => 'اردبیل'],
    125 => ['name' => 'قم', 'city_id' => 1250001001114, 'pname' => 'قم'],
    126 => ['name' => 'قزوین', 'city_id' => 1260003001595, 'pname' => 'قزوین'],
    127 => ['name' => 'گرگان', 'city_id' => 1270005001181, 'pname' => 'گلستان'],
    128 => ['name' => 'بجنورد', 'city_id' => 1280002001353, 'pname' => 'خراسان شمالی'],
    129 => ['name' => 'بیرجند', 'city_id' => 1290001001355, 'pname' => 'خراسان جنوبی'],
    130 => ['name' => 'کرج', 'city_id' => 1300001001590, 'pname' => 'البرز'],
];

// ۵ کمیسیون رسمی استاندارد
$standardCommissions = [
    ['برنامه و بودجه', 'بررسی بودجه شهرداری، نظارت بر منابع مالی و تعرفه عوارض شهری', 1],
    ['عمران و حمل‌ونقل', 'پروژه‌های عمرانی، زیرساخت شهری، توسعه مترو، اتوبوسرانی و ترافیک', 2],
    ['خدمات و سلامت شهری', 'خدمات شهری، فضای سبز، مدیریت پسماند، محیط زیست و بهداشت عمومی', 3],
    ['فرهنگی و اجتماعی', 'امور فرهنگی، اجتماعی، ورزشی، گردشگری، فرهنگسراها و مشارکت محله‌ای', 4],
    ['نظارت و حقوقی', 'نظارت بر حسن اجرای مصوبات، شکایات شهروندان، شفافیت قراردادها و شهرسازی', 5],
];

// اعضای رسمی دوره ششم شورای اسلامی شهر تهران (۲۱ عضو)
$tehranMembers = [
    ['مهدی چمران', 'رئیس شورا', 'شهر تهران', 'نظارت و حقوقی', 'مهندس معمار، مدرس دانشگاه و رئیس شورای اسلامی شهر تهران در دوره‌های دوم، سوم، چهارم و ششم.', '۰۹۱۲***۰۰۰۱'],
    ['پرویز سروری', 'نایب رئیس شورا', 'شهر تهران', 'نظارت و حقوقی', 'نایب رئیس شورا و نماینده ادوار مجلس شورای اسلامی.', '۰۹۱۲***۰۰۰۲'],
    ['علیرضا نادعلی', 'سخنگوی شورا', 'شهر تهران', 'فرهنگی و اجتماعی', 'عضو هیئت رئیسه و سخنگوی شورای اسلامی شهر تهران، فعال فرهنگی.', '۰۹۱۲***۰۰۰۳'],
    ['جعفر شربیانی', 'عضو هیئت رئیسه', 'شهر ری و جنوب تهران', 'عمران و حمل‌ونقل', 'عضو هیئت رئیسه شورای اسلامی شهر تهران و رئیس شورای شهرستان ری.', '۰۹۱۲***۰۰۰۴'],
    ['سوده نجفی', 'عضو هیئت رئیسه', 'شهر تهران', 'خدمات و سلامت شهری', 'عضو هیئت رئیسه و رئیس کمیته سلامت شورای اسلامی شهر تهران.', '۰۹۱۲***۰۰۰۵'],
    ['محمد آخوندی', 'رئیس کمیسیون', 'شهر تهران', 'برنامه و بودجه', 'رئیس کمیسیون برنامه و بودجه شورا، دکترای مدیریت رسانه.', '۰۹۱۲***۰۰۰۶'],
    ['سید جعفر تشکری هاشمی', 'رئیس کمیسیون', 'شهر تهران', 'عمران و حمل‌ونقل', 'رئیس کمیسیون عمران و حمل‌ونقل، کارشناس ارشد مهندسی ترافیک.', '۰۹۱۲***۰۰۰۷'],
    ['مهدی پیرهادی', 'رئیس کمیسیون', 'شهر تهران', 'خدمات و سلامت شهری', 'رئیس کمیسیون سلامت، محیط زیست و خدمات شهری شورا.', '۰۹۱۲***۰۰۰۸'],
    ['نرگس معدنی‌پور', 'رئیس کمیسیون', 'شهر تهران', 'فرهنگی و اجتماعی', 'رئیس کمیسیون فرهنگی و اجتماعی، کارشناس ارشد مدیریت شهری.', '۰۹۱۲***۰۰۰۹'],
    ['مهدی عباسی', 'رئیس کمیسیون', 'شهر تهران', 'نظارت و حقوقی', 'رئیس کمیسیون شهرسازی و معماری شورای اسلامی شهر تهران.', '۰۹۱۲***۰۰۱۰'],
    ['ناصر امانی', 'عضو شورا', 'شهر تهران', 'برنامه و بودجه', 'عضو کمیسیون برنامه و بودجه، سابقه معاونت برنامه‌ریزی شهرداری تهران.', '۰۹۱۲***۰۰۱۱'],
    ['حبیب کاشانی', 'خزانه‌دار شورا', 'شهر تهران', 'برنامه و بودجه', 'خزانه‌دار شورای شهر تهران و عضو کمیسیون برنامه و بودجه.', '۰۹۱۲***۰۰۱۲'],
    ['علی‌اصغر قائمی', 'عضو شورا', 'شهر تهران', 'عمران و حمل‌ونقل', 'عضو کمیسیون عمران و حمل‌ونقل، متخصص شهر هوشمند و فناوری اطلاعات.', '۰۹۱۲***۰۰۱۳'],
    ['سید احمد صادقی', 'عضو شورا', 'شهر تهران', 'نظارت و حقوقی', 'عضو کمیسیون نظارت و حقوقی و رئیس کمیته شفافیت و شهر هوشمند.', '۰۹۱۲***۰۰۱۴'],
    ['سید محمد آقامیری', 'عضو شورا', 'شهر تهران', 'عمران و حمل‌ونقل', 'رئیس کمیته عمران شورا و عضو کمیسیون عمران و حمل‌ونقل.', '۰۹۱۲***۰۰۱۵'],
    ['میثم مظفر', 'عضو شورا', 'شهر تهران', 'برنامه و بودجه', 'رئیس کمیته بودجه شورای اسلامی شهر تهران.', '۰۹۱۲***۰۰۱۶'],
    ['احمد علوی', 'عضو شورا', 'شهر تهران', 'فرهنگی و اجتماعی', 'رئیس کمیته گردشگری و میراث فرهنگی شورای شهر تهران.', '۰۹۱۲***۰۰۱۷'],
    ['مهدی بابایی', 'عضو شورا', 'شهر تهران', 'خدمات و سلامت شهری', 'رئیس کمیته ایمنی و مدیریت بحران شورای شهر تهران.', '۰۹۱۲***۰۰۱۸'],
    ['زهرا شمس‌احسان', 'عضو شورا', 'شهر تهران', 'فرهنگی و اجتماعی', 'رئیس کمیته اجتماعی و عضو کمیسیون فرهنگی و اجتماعی.', '۰۹۱۲***۰۰۱۹'],
    ['سید احمد علوی', 'عضو شورا', 'شهر تهران', 'فرهنگی و اجتماعی', 'عضو کمیسیون فرهنگی و اجتماعی شورای اسلامی شهر تهران.', '۰۹۱۲***۰۰۲۰'],
    ['جعفر بندی شربیانی', 'عضو شورا', 'جنوب تهران', 'عمران و حمل‌ونقل', 'رئیس کمیته شهرسازی و پیگیری مطالبات مناطق جنوب تهران.', '۰۹۱۲***۰۰۲۱'],
];

// الگوی اعضای سایر ۳۰ مرکز استان (نام‌های معتبر، سوابق و نقش‌های تفکیک شده)
$provincialMemberTemplates = [
    ['محمدحسین رضایی', 'رئیس شورا', 'مرکزی', 'نظارت و حقوقی', 'مهندس عمران و کارشناس ارشد مدیریت شهری، رئیس شورای اسلامی شهر.', '۰۹۱۲***۱۰۱'],
    ['علیرضا کریمی', 'نایب رئیس شورا', 'منطقه ۲', 'برنامه و بودجه', 'دانش‌آموخته اقتصاد، نایب رئیس و عضو کمیسیون بودجه.', '۰۹۱۲***۱۰۲'],
    ['فاطمه حسینی', 'سخنگوی شورا', 'منطقه ۳', 'فرهنگی و اجتماعی', 'فعال اجتماعی و فرهنگی، عضو هیئت رئیسه و سخنگوی شورا.', '۰۹۱۲***۱۰۳'],
    ['حمیدرضا صادقی', 'عضو شورا', 'منطقه ۱', 'عمران و حمل‌ونقل', 'دکترای برنامه‌ریزی شهری، رئیس کمیسیون عمران و ترافیک.', '۰۹۱۲***۱۰۴'],
    ['مجید موسوی', 'عضو شورا', 'منطقه ۴', 'خدمات و سلامت شهری', 'کارشناس بهداشت محیط، رئیس کمیسیون خدمات و محیط زیست شهری.', '۰۹۱۲***۱۰۵'],
    ['زهرا میرزایی', 'عضو شورا', 'منطقه ۵', 'فرهنگی و اجتماعی', 'مدرس دانشگاه، عضو کمیسیون فرهنگی، اجتماعی و بانوان.', '۰۹۱۲***۱۰۶'],
    ['محسن اکبری', 'عضو شورا', 'مرکزی', 'برنامه و بودجه', 'کارشناس ارشد حسابداری و مدیریت مالی، عضو کمیسیون بودجه.', '۰۹۱۲***۱۰۷'],
];

// مصوبات کلان شهری نمونه
$sampleResolutions = [
    [
        'title' => 'تصویب بودجه سالانه و اعتبارات پروژه‌های عمرانی و حمل‌ونقل عمومی',
        'summary' => 'تصویب لایحه بودجه با اولویت‌بخشی به توسعه ناوگان حمل‌ونقل پاک، مترو و تکمیل تقاطع‌های غیرهمسطح شهری.',
        'body' => 'در جلسه علنی شورای اسلامی شهر، کلیات و جزئیات بودجه سالانه با تأکید بر شفافیت مالی، کاهش هزینه‌های جاری و اختصاص بیش از ۴۵ درصد منابع به تملک دارایی‌های سرمایه‌ای و زیرساخت‌های حمل‌ونقل عمومی به تصویب رسید.',
        'status' => 'مصوب',
        'category' => 'بودجه و مالی',
        'date_label' => '۱۴۰۳/۱۱/۱۵',
    ],
    [
        'title' => 'طرح نوسازی ناوگان اتوبوسرانی و جایگزینی تاکسی‌های فرسوده با خودروهای برقی',
        'summary' => 'اعطای تسهیلات کم‌بهره و ورود اتوبوس‌های جدید جهت کاهش آلودگی هوا و ارتقای سرفاصله خطوط.',
        'body' => 'این مصوبه شهرداری را مکلف می‌کند تا با همکاری صندوق توسعه ملی و بانک‌های عامل، نسبت به ورود ناوگان اتوبوسرانی برقی و نوسازی تاکسی‌های فرسوده با اولویت خطوط پرتردد شهری اقدام نماید.',
        'status' => 'در حال اجرا',
        'category' => 'عمران و حمل‌ونقل',
        'date_label' => '۱۴۰۳/۱۰/۲۰',
    ],
    [
        'title' => 'مصوبه ساماندهی پسماند و توسعه کمربند سبز پیرامون شهر',
        'summary' => 'اجرای طرح تفکیک از مبدأ پسماند و کاشت گونه‌های گیاهی بومی و مقاوم به کم‌آبی.',
        'body' => 'بر اساس این مصوبه، هوشمندسازی ایستگاه‌های جمع‌آوری پسماند خشک و احداث تصفیه‌خانه‌های محلی پساب جهت آبیاری فضای سبز در دستور کار سازمان مدیریت پسماند و فضای سبز شهرداری قرار گرفت.',
        'status' => 'در حال اجرا',
        'category' => 'خدمات شهری',
        'date_label' => '۱۴۰۳/۰۹/۰۸',
    ],
    [
        'title' => 'برنامه راهبردی ارتقای ایمنی معابر، ایمن‌سازی گودهای پرخطر و مدیریت بحران',
        'summary' => 'الزام مالکان به رفع خطر گودهای ساختمانی رهاشده و تجهیز پایگاه‌های پشتیبانی مدیریت بحران مناطق.',
        'body' => 'شورا شهرداری را موظف ساخت ظرف سه ماه تمامی گودهای رهاشده پرخطر را پایش و در صورت عدم اقدام مالک، راساً نسبت به ایمن‌سازی و اخذ هزینه‌ها اقدام کند.',
        'status' => 'مصوب',
        'category' => 'شهرسازی و ایمنی',
        'date_label' => '۱۴۰۳/۰۸/۲۲',
    ],
    [
        'title' => 'توسعه خدمات الکترونیک شهرداری و شفافیت انتشار قراردادهای بالای حد نصاب',
        'summary' => 'انتشار عمومی اطلاعات قراردادها، آراء کمیسیون ماده ۱۰۰ و پرداخت عوارض در سامانه شفافیت.',
        'body' => 'کلیه اطلاعات مالی و تصمیم‌گیری‌های مدیریت شهری در جهت دسترسی آزاد شهروندان بر بستر درگاه الکترونیک منتشر می‌گردد تا مشارکت و نظارت مردمی حداکثری محقق شود.',
        'status' => 'در حال پیگیری',
        'category' => 'حقوقی و نظارت',
        'date_label' => '۱۴۰۳/۰۷/۱۴',
    ],
];

$defaultPasswordHash = password_hash('Parlink@1234', PASSWORD_DEFAULT);

$stmtCheckUser = $db->prepare("SELECT id FROM users WHERE username = ? LIMIT 1");
$stmtInsertUser = $db->prepare(
    "INSERT INTO users
     (first_name, last_name, phone_number, username, password_hash, city_id, electoral_district, role, profile_completed, is_active)
     VALUES
     (:first_name, :last_name, :phone, :username, :password_hash, :city_id, :electoral_district, 'council_member', 1, 1)"
);

$stmtCheckCouncil = $db->prepare("SELECT id FROM councils WHERE city_id = ? LIMIT 1");
$stmtInsertCouncil = $db->prepare(
    "INSERT INTO councils (city_id, city_name, term_label, term_subtitle, overview, stats_cache, is_active)
     VALUES (?, ?, ?, ?, ?, NULL, 1)"
);
$stmtUpdateCouncil = $db->prepare(
    "UPDATE councils SET city_name = ?, term_label = ?, term_subtitle = ?, overview = ?, is_active = 1 WHERE id = ?"
);

$stmtCheckComm = $db->prepare("SELECT COUNT(*) FROM council_commissions WHERE council_id = ?");
$stmtInsertComm = $db->prepare(
    "INSERT INTO council_commissions (council_id, title, description, sort_order) VALUES (?, ?, ?, ?)"
);

$stmtCheckMember = $db->prepare("SELECT id FROM council_members WHERE council_id = ? AND full_name = ? LIMIT 1");
$stmtInsertMember = $db->prepare(
    "INSERT INTO council_members (council_id, user_id, full_name, role, district, commission, party, bio, phone_hint, order_index, is_active)
     VALUES (:cid, :uid, :name, :role, :district, :comm, :party, :bio, :phone, :ord, 1)"
);
$stmtUpdateMemberUser = $db->prepare("UPDATE council_members SET user_id = :uid WHERE id = :id");

$stmtCheckRes = $db->prepare("SELECT COUNT(*) FROM city_resolutions WHERE council_id = ? AND title = ?");
$stmtInsertRes = $db->prepare(
    "INSERT INTO city_resolutions (council_id, title, summary, body, status, category, date_label, resolved_at)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?)"
);

// استیتمنت‌های اتاق‌های شبکه استانی
$stmtCheckRoom = $db->prepare("SELECT id FROM network_rooms WHERE province_id = ? AND audience = ? LIMIT 1");
$stmtInsertRoom = $db->prepare("INSERT INTO network_rooms (province_id, title, audience) VALUES (?, ?, ?)");

$totalCouncils = 0;
$totalMembers = 0;
$totalRooms = 0;

foreach ($capMap as $provinceId => $capInfo) {
    $cityName = $capInfo['name'];
    $cityId = $capInfo['city_id'];
    $provinceName = $capInfo['pname'];

    // ۱. بررسی یا ایجاد شورا
    $stmtCheckCouncil->execute([$cityId]);
    $councilId = $stmtCheckCouncil->fetchColumn();

    $termLabel = 'دوره ششم';
    $termSubtitle = "شورای اسلامی شهر {$cityName} و مدیریت شهری";
    $overview = "شورای اسلامی شهر {$cityName} نهاد محلی منتخب مردم است که بر مدیریت شهری نظارت می‌کند، بودجه شهرداری را بررسی و تصویب می‌نماید و برای ارتقای خدمات و عمران شهری تصمیم‌گیری می‌کند.";

    if (!$councilId) {
        $stmtInsertCouncil->execute([$cityId, $cityName, $termLabel, $termSubtitle, $overview]);
        $councilId = (int)$db->lastInsertId();
        echo "Created Council for {$cityName} (ID: {$councilId})\n";
    } else {
        $councilId = (int)$councilId;
        $stmtUpdateCouncil->execute([$cityName, $termLabel, $termSubtitle, $overview, $councilId]);
    }
    $totalCouncils++;

    // ۲. بررسی و ثبت ۵ کمیسیون
    $stmtCheckComm->execute([$councilId]);
    if ((int)$stmtCheckComm->fetchColumn() === 0) {
        foreach ($standardCommissions as $comm) {
            $stmtInsertComm->execute([$councilId, $comm[0], $comm[1], $comm[2]]);
        }
    }

    // ۳. درج اعضا و ایجاد حساب کاربری متناظر
    $membersList = ($cityId === 1230001001576) ? $tehranMembers : $provincialMemberTemplates;

    $orderIndex = 1;
    foreach ($membersList as $m) {
        $fullName = $m[0];
        $role = $m[1];
        $district = $m[2];
        $commission = $m[3];
        $bio = $m[4];
        $phoneHint = $m[5] ?? '۰۹۱۲***۰۰۰';

        // ایجاد حساب کاربری در users برای عضو شورا
        $nameParts = explode(' ', trim($fullName));
        $firstName = array_shift($nameParts) ?: 'عضو';
        $lastName = implode(' ', $nameParts) ?: 'شورا';
        $username = 'council_' . $provinceId . '_' . $orderIndex;
        $phone = '0988' . sprintf('%03d%04d', $provinceId, $orderIndex);

        $stmtCheckUser->execute([$username]);
        $userId = $stmtCheckUser->fetchColumn();
        if (!$userId) {
            $stmtInsertUser->execute([
                'first_name' => $firstName,
                'last_name' => $lastName,
                'phone' => $phone,
                'username' => $username,
                'password_hash' => $defaultPasswordHash,
                'city_id' => $cityId,
                'electoral_district' => $district,
            ]);
            $userId = (int)$db->lastInsertId();
        } else {
            $userId = (int)$userId;
        }

        // بررسی وجود عضو
        $stmtCheckMember->execute([$councilId, $fullName]);
        $memberId = $stmtCheckMember->fetchColumn();

        if (!$memberId) {
            $stmtInsertMember->execute([
                'cid' => $councilId,
                'uid' => $userId,
                'name' => $fullName,
                'role' => $role,
                'district' => $district,
                'comm' => $commission,
                'party' => 'مستقل / خدمتگزاران شهری',
                'bio' => $bio,
                'phone' => $phoneHint,
                'ord' => $orderIndex,
            ]);
            $totalMembers++;
        } else {
            $stmtUpdateMemberUser->execute(['uid' => $userId, 'id' => $memberId]);
        }
        $orderIndex++;
    }

    // ۴. درج مصوبات نمونه
    foreach ($sampleResolutions as $res) {
        $stmtCheckRes->execute([$councilId, $res['title']]);
        if ((int)$stmtCheckRes->fetchColumn() === 0) {
            $stmtInsertRes->execute([
                $councilId,
                $res['title'],
                $res['summary'],
                $res['body'],
                $res['status'],
                $res['category'],
                $res['date_label'],
                date('Y-m-d'),
            ]);
        }
    }

    // ۵. اطمینان از وجود اتاق شبکه استانی (شهروندان و نمایندگان)
    // اتاق شهروندان
    $stmtCheckRoom->execute([$provinceId, 'citizen']);
    if (!$stmtCheckRoom->fetchColumn()) {
        $stmtInsertRoom->execute([$provinceId, "شبکه افراد · {$provinceName}", 'citizen']);
        $totalRooms++;
    }
    // اتاق نمایندگان
    $stmtCheckRoom->execute([$provinceId, 'representative']);
    if (!$stmtCheckRoom->fetchColumn()) {
        $stmtInsertRoom->execute([$provinceId, "گفتگو با نمایندگان · {$provinceName}", 'representative']);
        $totalRooms++;
    }
}

echo "=== پایان سید جامع ===\n";
echo "تعداد شوراها: {$totalCouncils}\n";
echo "تعداد اعضای جدید ایجادشده: {$totalMembers}\n";
echo "تعداد اتاق‌های جدید شبکه استانی: {$totalRooms}\n";
