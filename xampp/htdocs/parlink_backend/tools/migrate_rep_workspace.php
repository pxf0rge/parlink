<?php

declare(strict_types=1);

/**
 * مهاجرت + داده نمایشی «فضای کار نمایندگان»:
 *  ۱) ساخت جدول‌ها از database/rep_workspace_schema.sql
 *  ۲) درج حوزه‌های تخصصی، منابع حمایتی (اسکان/وام)، برنامه‌های وام،
 *     گزارش‌های مرکز پژوهش‌ها، اخبار حوزه، آموزش‌های مسئول دفتر،
 *     کاربر نماینده/رسانه دمو و نمونه پست‌ها و موضوعات پرتکرار.
 *
 * ایدم‌پوتنت است: اجرای مجدد داده تکراری اضافه نمی‌کند.
 * اجرا:  php tools/migrate_rep_workspace.php   (از پوشه parlink_backend)
 */

$app = require dirname(__DIR__) . '/bootstrap.php';
/** @var PDO $db */
$db = \Parlink\Core\Database::connection($app['config']);

// ---------------------------------------------------------------------------
// ۱) اسکیمای جدول‌ها
// ---------------------------------------------------------------------------
$sqlFile = dirname(__DIR__) . '/database/rep_workspace_schema.sql';
$sql = (string) file_get_contents($sqlFile);
$sql = preg_replace('/^USE\s+\w+\s*;/mi', '', $sql) ?? $sql;
// حذف خطوط توضیح — وگرنه به ابتدای CREATE TABLE می‌چسبند و اجرا نادیده گرفته می‌شود
$sql = preg_replace('/^\s*--.*$/m', '', $sql) ?? $sql;

$statements = array_filter(array_map('trim', explode(';', $sql)));
foreach ($statements as $statement) {
    if ($statement === '' || str_starts_with($statement, '--')) {
        continue;
    }
    try {
        $db->exec($statement);
        echo 'OK: ' . substr(preg_replace('/\s+/', ' ', $statement) ?? $statement, 0, 80) . "…\n";
    } catch (Throwable $e) {
        $msg = $e->getMessage();
        if (str_contains($msg, 'already exists') || str_contains($msg, 'Duplicate')) {
            echo "SKIP: {$msg}\n";
            continue;
        }
        fwrite(STDERR, "FAIL: {$msg}\nStatement: {$statement}\n");
        exit(1);
    }
}

// ---------------------------------------------------------------------------
// ۲) داده‌های پایه
// ---------------------------------------------------------------------------

// --- حوزه‌های تخصصی ---------------------------------------------------------
$domains = [
    ['economy', 'اقتصادی', 'بازار، ارز، بانک، مالیات و تعهدات ارزی', 1],
    ['social', 'اجتماعی', 'معیشت، اشتغال، آسیب‌های اجتماعی و خانواده', 2],
    ['energy', 'انرژی', 'برق، گاز، نفت و بالانس انرژی کشور', 3],
    ['construction', 'عمران و شهرسازی', 'مسکن، راه، آب و پروژه‌های عمرانی', 4],
    ['education', 'آموزش و پژوهش', 'مدارس، دانشگاه‌ها و پژوهش‌های کاربردی', 5],
    ['health', 'سلامت و درمان', 'بیمه درمان، بیمارستان‌ها و دارو', 6],
    ['environment', 'محیط‌زیست', 'آلودگی هوا، منابع طبیعی و پسماند', 7],
    ['legal', 'حقوقی و قضایی', 'قوانین عادی، لوایح و روند اصلاحیه‌ها', 8],
];

$domainStmt = $db->prepare(
    'INSERT IGNORE INTO rep_domains (domain_key, label, description, sort_order)
     VALUES (:domain_key, :label, :description, :sort_order)'
);
foreach ($domains as $domain) {
    $domainStmt->execute([
        'domain_key' => $domain[0],
        'label' => $domain[1],
        'description' => $domain[2],
        'sort_order' => $domain[3],
    ]);
}
echo 'حوزه‌های تخصصی: ' . count($domains) . " ردیف (INSERT IGNORE)\n";

$domainIdByKey = [];
foreach ($db->query('SELECT id, domain_key FROM rep_domains') as $row) {
    $domainIdByKey[$row['domain_key']] = (int) $row['id'];
}

/** کاربر دمو با نقش دلخواه — ایدم‌پوتنت */
function demoRoleUser(PDO $db, string $phone, string $first, string $last, string $role): int
{
    $stmt = $db->prepare('SELECT id FROM users WHERE phone_number = :phone LIMIT 1');
    $stmt->execute(['phone' => $phone]);
    $id = $stmt->fetchColumn();
    if ($id !== false) {
        return (int) $id;
    }
    $db->prepare(
        'INSERT INTO users (first_name, last_name, phone_number, role, profile_completed, is_active)
         VALUES (:f, :l, :p, :r, 1, 1)'
    )->execute(['f' => $first, 'l' => $last, 'p' => $phone, 'r' => $role]);
    return (int) $db->lastInsertId();
}

// --- نماینده دمو + فضای کار -------------------------------------------------
$repId = demoRoleUser($db, '09120000001', 'محمدرضا', 'شریفی', 'representative');
$db->prepare('INSERT IGNORE INTO representative_workspace (user_id, domain_id, public_intro) VALUES (:u, :d, :i)')
    ->execute([
        'u' => $repId,
        'd' => $domainIdByKey['energy'],
        'i' => 'عضو کمیسیون انرژی — گزارش‌ها و فعالیت‌های خود را در حوزه انرژی و معیشت مردم منتشر می‌کنم.',
    ]);

$repPostStmt = $db->prepare(
    'INSERT INTO rep_posts (rep_user_id, scope, kind, topic, title, body, media_label, live_duration_min, like_count, view_count)
     VALUES (:rep, :scope, :kind, :topic, :title, :body, :media, :live, :likes, :views)'
);

$repPosts = [
    ['public', 'text', null, 'گزارش عملکرد تابستان', 'پیگیری نوبت‌دهی پست برق روستایی با مدیریت توزیع استان به نتیجه رسید؛ ۴۲۰ مشترک جدید متصل شدند.', null, null, 84, 1520],
    ['public', 'live', null, 'لایو پرسش‌وپاسخ مردمی', 'لایو هفتگی: پاسخ به سؤالات مردم درباره تعرفه‌ها و پیگیری پرونده‌های ارجاعی دفتر.', 'لایو-۸-مرداد.mp4', 65, 132, 2100],
    ['public', 'live', null, 'لایو کمیسیون انرژی', 'خلاصه لایو توضیح برنامه بالانس برق کشور و سهم منابع تجدیدپذیر.', 'لایو-کمیسیون-انرژی.mp4', 48, 97, 1780],
    ['colleagues', 'text', 'انرژی', 'تجربه پیگیری پست برق روستایی', 'در حوزه ما اکثر درخواست‌ها درباره برق روستایی است. پیگیری سه‌جانبه (فرمانداری + توزیع + بودجه استانی) در عرض ۴۵ روز جواب داد. جزئیات مراحل را در جلسه مشترک ارائه می‌کنم.', null, null, 31, 0],
    ['colleagues', 'text', 'تعهدات ارزی', 'راهکار جلسات مشترک درباره تعهدات ارزی', 'پیشنهاد می‌کنم برای موضوع تعهدات ارزی جلسه مشترک با بانک مرکزی بگذاریم؛ پرونده‌های مشابه زیاد است و پاسخ‌دهی پراکنده بوده.', null, null, 26, 0],
];
$postCountStmt = $db->prepare('SELECT COUNT(*) FROM rep_posts WHERE rep_user_id = :r');
$postCountStmt->execute(['r' => $repId]);
$existingPosts = (int) $postCountStmt->fetchColumn();
if ($existingPosts === 0) {
    foreach ($repPosts as $post) {
        $repPostStmt->execute([
            'rep' => $repId,
            'scope' => $post[0],
            'kind' => $post[1],
            'topic' => $post[2],
            'title' => $post[3],
            'body' => $post[4],
            'media' => $post[5],
            'live' => $post[6],
            'likes' => $post[7],
            'views' => $post[8],
        ]);
    }
    echo 'پست‌های نماینده: ' . count($repPosts) . " ردیف\n";
} else {
    echo "پست‌های نماینده: از قبل موجود ({$existingPosts})\n";
}

// --- موضوعات پرتکرار بین نمایندگان -------------------------------------------
$topicStmt = $db->prepare(
    'INSERT INTO rep_hot_topics (raised_by_rep_id, title, description, domain, citizen_inquiries, confirm_count, status)
     VALUES (:rep, :title, :description, :domain, :inquiries, :confirms, :status)'
);
$hotTopics = [
    ['چالش تعهدات ارزی', 'مردم و واحدهای تولیدی زیادی درباره عدم اجرای تعهدات ارزی بانک‌ها به دفاتر مراجعه می‌کنند؛ نیاز به تصمیم و طرح مشترک داریم.', 'economy', 148, 3, 'in_review'],
    ['نوسان قیمت نهاده‌های دام', 'گزارش مراجعات مردم درباره دامداران خرد و گران‌شدن نهاده‌ها؛ پیگیری با وزارت جهاد کشاورزی.', 'economy', 96, 2, 'open'],
    ['بالانس برق تابستان', 'قطعی برق مناطق روستایی و صنایع کوچک؛ تجربه‌های پیگیری موفق بین همکاران جمع‌آوری شود.', 'energy', 210, 4, 'escalated'],
];
$topicExists = $db->prepare('SELECT COUNT(*) FROM rep_hot_topics WHERE title = :t');
foreach ($hotTopics as $topic) {
    $topicExists->execute(['t' => $topic[0]]);
    if ((int) $topicExists->fetchColumn() > 0) {
        continue;
    }
    $topicStmt->execute([
        'rep' => $repId,
        'title' => $topic[0],
        'description' => $topic[1],
        'domain' => $topic[2],
        'inquiries' => $topic[3],
        'confirms' => $topic[4],
        'status' => $topic[5],
    ]);
}

// --- گزارش‌های مرکز پژوهش‌ها + اخبار حوزه ------------------------------------
$reportStmt = $db->prepare(
    'INSERT INTO research_reports (domain_id, title, summary, document_label, published_at)
     VALUES (:d, :t, :s, :doc, DATE_SUB(CURDATE(), INTERVAL :days DAY))'
);
$reports = [
    ['energy', 'گزارش بالانس برق و سهم نیروگاه‌های تجدیدپذیر', 'تحلیل ظرفیت تولید، مصرف و سناریوهای مدیریت مصرف تابستان؛ پیشنهاد توسعه سولار روستایی.', 'گزارش-بالانس-برق.pdf', 12],
    ['energy', 'بررسی اصلاح تعرفه‌های گاز خانگی', 'اثر اصلاح تعرفه بر معیشت دهک‌ها و پیشنهاد یارانه هدفمند.', 'گزارش-تعرفه-گاز.pdf', 26],
    ['economy', 'مسیر اجرای تعهدات ارزی بانک‌ها', 'گزارش کارشناسی درباره اثر تکلیف ارزی بر تولید و راهکارهای اجرایی.', 'گزارش-تعهدات-ارزی.pdf', 8],
    ['social', 'وضعیت اشتغال نیروی کار متخصص', 'روند بیکاری گروه‌های تحصیل‌کرده و سیاست‌های اشتغال‌زایی استانی.', 'گزارش-اشتغال.pdf', 20],
    ['construction', 'پیشنهادهای تأمین مسکن روستایی', 'سهم خوداظهاری‌ها و تسهیلات مسکن روستایی در استان‌ها.', 'گزارش-مسکن-روستایی.pdf', 33],
    ['education', 'وضعیت فضای فیزیکی مدارس', 'آمار مدارس فرسوده و اولویت‌بندی اعتبارات نوسازی.', 'گزارش-مدارس.pdf', 41],
];
$reportExists = $db->prepare('SELECT COUNT(*) FROM research_reports WHERE title = :t');
foreach ($reports as $report) {
    $reportExists->execute(['t' => $report[1]]);
    if ((int) $reportExists->fetchColumn() > 0) {
        continue;
    }
    $reportStmt->execute([
        'd' => $domainIdByKey[$report[0]],
        't' => $report[1],
        's' => $report[2],
        'doc' => $report[3],
        'days' => $report[4],
    ]);
}

$newsStmt = $db->prepare(
    'INSERT INTO field_news (domain_id, title, summary, source_name, published_at)
     VALUES (:d, :t, :s, :src, DATE_SUB(NOW(), INTERVAL :hours HOUR))'
);
$news = [
    ['energy', 'افتتاح ۱۲۰ مگاوات نیروگاه خورشیدی در استان‌های جنوبی', 'فاز نخست نیروگاه خورشیدی با مشارکت بخش خصوصی متصل به شبکه شد.', 'خبرگزاری official انرژی', 6],
    ['energy', 'اعتبار جدید برای تجهیز شبکه برق روستایی', 'دولت اعتبار تکمیلی تجهیز شبکه توزیع برق روستایی را ابلاغ کرد.', 'پایگاه خبری وزارت نیرو', 20],
    ['economy', 'تکلیف جدید بانک‌ها درباره تعهدات ارزی واحدهای تولیدی', 'آیین‌نامه اجرایی بخشی از تعهدات ارزی بانک‌ها بازنگری شد.', 'خبرگزاری اقتصادی', 9],
    ['social', 'رشد ثبت‌نام بیمه روستایی', 'پوشش بیمه‌ای خانوارهای روستایی نسبت به سال گذشته رشد کرد.', 'خبرگزاری اجتماعی', 14],
    ['construction', 'آغاز فاز دوم طرح مسکن ملی در شهرهای کوچک', 'فاز دوم طرح با تمرکز بر شهرهای زیر ۱۰۰ هزار نفر آغاز شد.', 'خبرگزاری عمران', 30],
    ['education', 'تخصیص اعتبار نوسازی مدارس فرسوده', 'سهمیه نوسازی مدارس فرسوده استان‌ها اعلام شد.', 'پایگاه خبری آموزش‌وپرورش', 40],
];
$newsExists = $db->prepare('SELECT COUNT(*) FROM field_news WHERE title = :t');
foreach ($news as $item) {
    $newsExists->execute(['t' => $item[1]]);
    if ((int) $newsExists->fetchColumn() > 0) {
        continue;
    }
    $newsStmt->execute([
        'd' => $domainIdByKey[$item[0]],
        't' => $item[1],
        's' => $item[2],
        'src' => $item[3],
        'hours' => $item[4],
    ]);
}

// --- منابع حمایتی: اسکان (تهران) --------------------------------------------
$resourceStmt = $db->prepare(
    'INSERT INTO support_resources
        (category, subcategory, title, description, province, city, address, phone,
         cost_label, capacity_label, eligibility, source_url)
     VALUES
        (:category, :subcategory, :title, :description, :province, :city, :address, :phone,
         :cost_label, :capacity_label, :eligibility, :source_url)'
);
$resources = [
    ['accommodation', 'اسکان مسافران', 'اسکان‌گاه‌های شهرداری تهران (خانه مسافر مناطق ۲۲گانه)', 'اقامت کوتاه‌مدت نیم‌بها برای مسافران و راهماندگان با معرفی دفتر تسهیلات شهرداری.', 'تهران', 'تهران', 'مناطق ۲۲گانه شهرداری — معرفی از طریق دفتر نماینده/شهرداری منطقه', '۱۳۷', 'نیم‌بها', 'ظرفیت محدود هر منطقه', 'راهماندگان، مسافران کم‌درآمد، بیماران بستری خارج از شهر'],
    ['accommodation', 'اسکان اضطراری', 'هتل‌های ارزان‌قیمت اطراف ترمینال جنوب', 'اقامت شبانه اقتصادی برای راهماندگان با هماهنگی کانون هتل‌داران.', 'تهران', 'تهران', 'خیابان شهید بهشتی و اطراف ترمینال‌ها', '۱۴۱', 'اقتصادی', 'ظرفیت روزانه', 'مسافران بین‌راهی'],
    ['accommodation', 'خیریه', 'مراکز اسکان بهزیستی برای مددجویان', 'اسکان موقت خانواده‌های تحت پوشش کمیته امداد و بهزیستی با معرفی مددکاری.', 'تهران', 'تهران', 'مراکز مددکاری مناطق — معرفی از دفتر نماینده', '۱۴۸۰', 'رایگان', 'ظرفیت مددجویی', 'خانوارهای تحت پوشش نهادهای حمایتی'],
    ['accommodation', 'خوابگاه کارگری', 'مهمان‌سراهای کارگری مرکز کار', 'اقامت ماهانه بسیار ارزان برای کارگران فصلی با معرفی اداره کار.', 'تهران', 'تهران', 'مهمان‌سرای کارگری — محله‌های حاشیه شهر', '۱۴۲', 'نیم‌بها', 'ظرفیت ۳۰۰ نفر', 'کارگران فصلی و جویای کار'],
    ['financial', 'وام اضطراری', 'صندوق قرض‌الحسنه عاملیت دفاتر', 'وام قرض‌الحسنه اضطراری تا سقف ۵۰ میلیون تومان با معرفی دفتر نماینده.', 'تهران', 'تهران', 'شعب صندوق‌های قرض‌الحسنه', '—', 'کارمزد صفر', 'سقف ۵۰ میلیون تومان', 'رتبه اعتباری بالای ۵۰۰ و بدون وام فعال معوق'],
    ['financial', 'کمک معیشتی', 'کمیته امداد امام خمینی — کمک هزینه معیشت', 'حمایت ماهانه خانوارهای کم‌درآمد با پرونده مددکاری.', 'تهران', 'تهران', 'شعب کمیته امداد مناطق', '۱۵۵۵', 'رایگان', '—', 'خانوارهای زیر خط فقر'],
    ['financial', 'وام اشتغال', 'طرح خوداشتغالی بهزیستی و کمیته امداد', 'تسهیلات اشتغال‌زایی خرد با دوره آموزشی و حمایت بازاریابی.', 'تهران', 'تهران', 'مراکز کار و اشتغال مناطق', '۱۴۸۰', 'کارمزد ۴٪', 'سقف ۲۰۰ میلیون تومان', 'متقاضیان خوداشتغالی با طرح کسب‌وکار'],
];
$resourceExists = $db->prepare('SELECT COUNT(*) FROM support_resources WHERE title = :t AND category = :c');
foreach ($resources as $resource) {
    $resourceExists->execute(['t' => $resource[2], 'c' => $resource[0]]);
    if ((int) $resourceExists->fetchColumn() > 0) {
        continue;
    }
    $resourceStmt->execute([
        'category' => $resource[0],
        'subcategory' => $resource[1],
        'title' => $resource[2],
        'description' => $resource[3],
        'province' => $resource[4],
        'city' => $resource[5],
        'address' => $resource[6],
        'phone' => $resource[7],
        'cost_label' => $resource[8],
        'capacity_label' => $resource[9],
        'eligibility' => $resource[10],
        'source_url' => null,
    ]);
}

// --- برنامه‌های وام ----------------------------------------------------------
$loanStmt = $db->prepare(
    'INSERT INTO loan_programs
        (title, description, org_name, min_credit_score, max_active_loans, for_rural, min_age, max_age, amount_label, eligibility_notes)
     VALUES (:title, :description, :org, :min_score, :max_loans, :for_rural, :min_age, :max_age, :amount, :notes)'
);
$loans = [
    ['وام مسکن روستایی', 'تسهیلات ساخت/تعمیر مسکن روستایی با کارمزد پایین', 'بنیاد مسکن انقلاب اسلامی', 560, 1, 1, 20, 60, 'تا ۵۰۰ میلیون تومان', 'ساکن روستا یا شهر زیر ۲۵ هزار نفر؛ فاقد مسکن؛ ضامن یا سند'],
    ['وام قرض‌الحسنه اضطراری', 'پرداخت سریع نیاز ضروری خانوار', 'کمیته امداد', 480, 2, 0, 18, 70, 'تا ۵۰ میلیون تومان', 'بدون وام معوق؛ معرفی مددکاری'],
    ['وام اشتغال‌زایی', 'تسهیلات ایجاد کسب‌وکار خرد', 'صندوق کارآفرینی امید', 600, 1, 0, 20, 55, 'تا ۳۰۰ میلیون تومان', 'طرح کسب‌وکار مصوب؛ سابقه بیمه امتیاز مثبت'],
    ['وام ازدواج', 'تسهیلات زوج‌های جوان', 'بانک عامل دولتی', 620, 2, 0, 18, 45, 'تا ۳۰۰ میلیون تومان', 'ثبت ازدواج در سال جاری'],
];
$loanExists = $db->prepare('SELECT COUNT(*) FROM loan_programs WHERE title = :t');
foreach ($loans as $loan) {
    $loanExists->execute(['t' => $loan[0]]);
    if ((int) $loanExists->fetchColumn() > 0) {
        continue;
    }
    $loanStmt->execute([
        'title' => $loan[0],
        'description' => $loan[1],
        'org' => $loan[2],
        'min_score' => $loan[3],
        'max_loans' => $loan[4],
        'for_rural' => $loan[5],
        'min_age' => $loan[6],
        'max_age' => $loan[7],
        'amount' => $loan[8],
        'notes' => $loan[9],
    ]);
}

// --- آموزش مسئولان دفتر -------------------------------------------------------
$trainingStmt = $db->prepare(
    'INSERT INTO office_trainings (title, category, summary, content, duration_min)
     VALUES (:title, :category, :summary, :content, :duration)'
);
$trainings = [
    ['نوبت‌دهی و مدیریت مراجعات مردمی', 'خدمات دفتر', 'ساماندهی درخواست‌های حضوری، تلفنی و برخط مردم و اولویت‌بندی فوری‌ها.', "۱) همه درخواست‌ها را در اپ پارلینک ثبت کنید تا کد رهگیری صادر شود.\n۲) فوری‌ها (سلامت، سرپناه، معیشت اضطراری) را همان روز به نماینده اطلاع دهید.\n۳) هفته‌ای یک‌بار گزارش مراجعات را برای جلسه هفتگی آماده کنید.", 20],
    ['ثبت و پیگیری درخواست حمایتی در اپ', 'اپ پارلینک', 'ثبت درخواست اسکان و وام برای شهروندان و پیگیری وضعیت با کد رهگیری.', "۱) از بخش «درخواست‌های حمایتی» منبع مناسب (اسکان/وام) را انتخاب کنید.\n۲) فرم خوداظهاری را با شهروند کامل کنید؛ بررسی اعتباری خودکار انجام می‌شود.\n۳) پس از ارسال، وضعیت را از تب «پیگیری‌ها» دنبال کنید و پاسخ نماینده را ثبت کنید.", 15],
    ['ارتباط با رسانه‌ها و مصاحبه', 'رسانه', 'رزرو مصاحبه برای رسانه‌های تأییدشده و هماهنگی دیدار حضوری/تلفنی/برخط/مکتوب.', "۱) رسانه ابتدا در اپ ثبت‌نام و تأیید می‌شود.\n۲) درخواست مصاحبه به صندوق رسانه‌ها می‌آید؛ نوع مصاحبه و موضوع مشخص است.\n۳) پس از تأیید نماینده، زمان را ثبت کنید؛ انتشار مصاحبه پس از تأیید انجام می‌شود.", 25],
    ['گزارش‌گیری از مرکز پژوهش‌ها', 'پژوهش', 'دریافت گزارش‌های حوزه تخصصی نماینده و آماده‌سازی خلاصه برای جلسات.', "۱) حوزه تخصصی نماینده در اپ ثبت شده باشد.\n۲) گزارش‌های جدید مرکز پژوهش‌ها در بخش «حوزه من» نمایش داده می‌شود.\n۳) خلاصه هر گزارش را برای نطق میان‌دره یا جلسات کمیسیون آماده کنید.", 15],
    ['نگهداری سوابق و محرمانگی', 'امور اداری', 'اصول نگهداری پرونده شهروندان و حفظ حریم خصوصی داده‌ها.', "۱) اطلاعات هویتی و مالی شهروندان فقط در سامانه ثبت شود.\n۲) خروجی کاغذی پرونده‌ها ممنوع است.\n۳) دسترسی‌ها فقط برای افراد مجاز دفتر تعریف شود.", 10],
];
$trainingExists = $db->prepare('SELECT COUNT(*) FROM office_trainings WHERE title = :t');
foreach ($trainings as $training) {
    $trainingExists->execute(['t' => $training[0]]);
    if ((int) $trainingExists->fetchColumn() > 0) {
        continue;
    }
    $trainingStmt->execute([
        'title' => $training[0],
        'category' => $training[1],
        'summary' => $training[2],
        'content' => $training[3],
        'duration' => $training[4],
    ]);
}

// --- رسانه دمو + درخواست مصاحبه ----------------------------------------------
$mediaOwnerId = demoRoleUser($db, '09120000011', 'سارا', 'محمدی', 'citizen');
$stmt = $db->prepare('SELECT id FROM media_organizations WHERE name = :name LIMIT 1');
$stmt->execute(['name' => 'خبرگزاری پارلینک نیوز']);
$mediaRow = $stmt->fetchColumn();
if ($mediaRow === false) {
    $db->prepare(
        "INSERT INTO media_organizations
            (user_id, name, media_type, responsible_name, province, city, license_number, license_issuer,
             license_expiry, description, verification_status, status_note)
         VALUES
            (:owner, :name, 'news_agency', :responsible, :province, :city, :license, :issuer,
             :expiry, :description, 'approved', :note)"
    )->execute([
        'owner' => $mediaOwnerId,
        'name' => 'خبرگزاری پارلینک نیوز',
        'responsible' => 'سارا محمدی',
        'province' => 'تهران',
        'city' => 'تهران',
        'license' => '۸۹۳۲۲',
        'issuer' => 'هیئت نظارت بر مطبوعات',
        'expiry' => '۱۴۰۷/۰۳/۰۱',
        'description' => 'پوشش فعالیت نمایندگان مجلس و گزارش‌های میدانی.',
        'note' => 'حساب رسانه تأیید شد؛ می‌تواند برای مصاحبه درخواست ثبت کند.',
    ]);
    $mediaId = (int) $db->lastInsertId();
} else {
    $mediaId = (int) $mediaRow;
}

$stmt = $db->prepare('SELECT id FROM media_interview_requests WHERE media_id = :media LIMIT 1');
$stmt->execute(['media' => $mediaId]);
if ($stmt->fetchColumn() === false) {
    $db->prepare(
        'INSERT INTO media_interview_requests
            (media_id, rep_user_id, interview_type, subject, questions, preferred_label, status)
         VALUES (:media, :rep, :type, :subject, :questions, :preferred, :status)'
    )->execute([
        'media' => $mediaId,
        'rep' => $repId,
        'type' => 'in_person',
        'subject' => 'مصاحبه درباره بالانس برق و برنامه‌های کمیسیون انرژی',
        'questions' => '۱) وضعیت نوبت‌دهی پست برق روستایی چطور پیش می‌رود؟ ۲) برنامه کمیسیون برای منابع تجدیدپذیر چیست؟',
        'preferred' => 'هفته آینده، بعدازظهر',
        'status' => 'pending',
    ]);
}

// --- درخواست حمایتی دمو (اسکان) به صف نماینده ---------------------------------
$stmt = $db->prepare('SELECT id FROM support_requests WHERE tracking_code = :code LIMIT 1');
$stmt->execute(['code' => 'SKN-DEMO-101']);
if ($stmt->fetchColumn() === false) {
    $citizenId = demoRoleUser($db, '09120000012', 'حسین', 'کریمی', 'citizen');
    $resourceStmt = $db->prepare('SELECT id FROM support_resources WHERE category = :cat LIMIT 1');
    $resourceStmt->execute(['cat' => 'accommodation']);
    $resourceId = (int) $resourceStmt->fetchColumn();
    $db->prepare(
        'INSERT INTO support_requests (user_id, resource_id, category, representative_id, form_data, tracking_code, status)
         VALUES (:user, :resource, :cat, :rep, :form, :code, :status)'
    )->execute([
        'user' => $citizenId,
        'resource' => $resourceId,
        'cat' => 'accommodation',
        'rep' => $repId,
        'form' => json_encode(['نفرات' => 3, 'مدت' => '۱۰ شب', 'توضیح' => 'همراه بیمار بستری در تهران'], JSON_UNESCAPED_UNICODE),
        'code' => 'SKN-DEMO-101',
        'status' => 'submitted',
    ]);
}

echo "migrate_rep_workspace: تمام شد. نماینده دمو: {$repId}\n";
