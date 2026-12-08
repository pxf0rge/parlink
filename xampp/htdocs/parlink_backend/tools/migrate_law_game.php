<?php

declare(strict_types=1);

$app = require dirname(__DIR__) . '/bootstrap.php';
/** @var PDO $db */
$db = \Parlink\Core\Database::connection($app['config']);

$sqlFile = dirname(__DIR__) . '/database/law_game_schema.sql';
$sql = (string) file_get_contents($sqlFile);
$sql = preg_replace('/^USE\s+\w+\s*;/mi', '', $sql) ?? $sql;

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

$count = (int) $db->query('SELECT COUNT(*) FROM law_game_categories')->fetchColumn();
if ($count > 0) {
    echo "Seed skipped — {$count} categories already exist.\n";
    exit(0);
}

$categories = [
    ['citizen_rights', 'حقوق شهروندی', 'آشنایی با حقوق و تکالیف شهروند', 'balance', '#00A898', 1],
    ['labor', 'کار و اشتغال', 'قوانین پایه کار، بیمه و حقوق شغلی', 'work', '#0080D8', 2],
    ['family', 'خانواده', 'ازدواج، طلاق، حضانت و نفقه', 'family_restroom', '#E8A317', 3],
];

$catStmt = $db->prepare(
    'INSERT INTO law_game_categories (slug, title, description, icon, color_hex, sort_order)
     VALUES (:slug, :title, :description, :icon, :color_hex, :sort_order)'
);

foreach ($categories as $cat) {
    $catStmt->execute([
        'slug' => $cat[0],
        'title' => $cat[1],
        'description' => $cat[2],
        'icon' => $cat[3],
        'color_hex' => $cat[4],
        'sort_order' => $cat[5],
    ]);
}

$levels = [
    [1, 1, 'حق رأی و مشارکت', 'هر شهروند ایرانی بالای ۱۸ سال حق دارد در انتخابات شرکت کند. مشارکت در انتخابات یکی از مهم‌ترین ابزارهای اثرگذاری بر تصمیم‌های عمومی است.', 40],
    [1, 2, 'آزادی بیان مسئولانه', 'شهروندان حق دارند نظر خود را در چارچوب قانون بیان کنند. توهین، تهدید و نشر اکاذیب مجاز نیست.', 40],
    [1, 3, 'دسترسی به اطلاعات', 'شهروندان می‌توانند درخواست اطلاعات عمومی از دستگاه‌های دولتی بدهند و پاسخ دریافت کنند.', 50],
    [2, 1, 'قرارداد کار', 'قرارداد کار باید نوع کار، حقوق و ساعات را مشخص کند. کارفرما موظف است حقوق را به‌موقع پرداخت کند.', 40],
    [2, 2, 'بیمه تأمین اجتماعی', 'کارفرما باید کارگر را بیمه کند. بیمه شامل درمان، بازنشستگی و حمایت‌های کوتاه‌مدت است.', 40],
    [2, 3, 'مرخصی و تعطیلات', 'کارگران حق مرخصی استحقاقی سالانه دارند. کار در تعطیل رسمی نیازمند رعایت مقررات است.', 50],
    [3, 1, 'ازدواج و ثبت رسمی', 'ازدواج باید در دفاتر رسمی ثبت شود تا آثار حقوقی آن برقرار گردد.', 40],
    [3, 2, 'حضانت فرزند', 'حضانت بر اساس مصلحت کودک تعیین می‌شود. نفقه فرزند بر عهده پدر است.', 50],
];

$levelStmt = $db->prepare(
    'INSERT INTO law_game_levels (category_id, sort_order, title, lesson_text, xp_reward)
     VALUES (:category_id, :sort_order, :title, :lesson_text, :xp_reward)'
);
$levelIds = [];
foreach ($levels as $level) {
    $levelStmt->execute([
        'category_id' => $level[0],
        'sort_order' => $level[1],
        'title' => $level[2],
        'lesson_text' => $level[3],
        'xp_reward' => $level[4],
    ]);
    $levelIds[] = (int) $db->lastInsertId();
}

$questionSets = [
    [
        ['حداقل سن شرکت در انتخابات ریاست‌جمهوری چند سال است؟', 'طبق قانون اساسی، حداقل سن ۱۸ سال تمام است.', [
            ['۱۶ سال', false], ['۱۸ سال', true], ['۲۱ سال', false], ['۲۵ سال', false],
        ]],
        ['کدام مورد از مصادیق مشارکت مدنی است؟', 'رأی دادن در انتخابات یکی از مهم‌ترین اشکال مشارکت مدنی است.', [
            ['رأی دادن در انتخابات', true], ['فرار از مالیات', false], ['تخریب اموال عمومی', false], ['بی‌تفاوتی کامل', false],
        ]],
        ['آیا شهروند می‌تواند بدون ثبت‌نام در انتخابات رأی دهد؟', 'برای رأی دادن باید در لیست انتخاباتی ثبت‌نام شده باشید.', [
            ['بله، همیشه', false], ['خیر، باید ثبت‌نام کرده باشد', true], ['فقط با کد ملی', false], ['فقط در انتخابات محلی', false],
        ]],
    ],
    [
        ['آزادی بیان شامل کدام مورد می‌شود؟', 'نقد مسئولانه در چارچوب قانون مجاز است.', [
            ['نقد مسئولانه قانونی', true], ['توهین به افراد', false], ['تهدید دیگران', false], ['نشر شایعه', false],
        ]],
        ['کدام رفتار خارج از چارچوب آزادی بیان است؟', 'نشر اکاذیب و توهین آسیب‌زا مجاز نیست.', [
            ['پیشنهاد سازنده', false], ['گزارش تخلف', false], ['نشر اکاذیب', true], ['بحث علمی', false],
        ]],
        ['شهروند برای دسترسی به اطلاعات عمومی چه می‌کند؟', 'می‌تواند درخواست رسمی به دستگاه مربوط ارسال کند.', [
            ['درخواست رسمی می‌دهد', true], ['ورود غیرمجاز', false], ['افشای محرمانه', false], ['هیچ کاری لازم نیست', false],
        ]],
    ],
    [
        ['هدف اصلی قانون دسترسی آزاد به اطلاعات چیست؟', 'شفافیت و پاسخگویی دستگاه‌های عمومی است.', [
            ['شفافیت دولت', true], ['محرمانه‌سازی همه چیز', false], ['حذف رسانه', false], ['محدودیت بیان', false],
        ]],
        ['دستگاه دولتی در چه صورت می‌تواند اطلاعات را ندهد؟', 'فقط در موارد استثنایی قانونی.', [
            ['هر وقت بخواهد', false], ['در موارد استثنایی قانونی', true], ['هرگز', false], ['فقط برای نمایندگان', false],
        ]],
        ['شهروند پس از درخواست اطلاعات چه انتظاری دارد؟', 'پاسخ در مهلت قانونی یا دلیل رد درخواست.', [
            ['پاسخ در مهلت قانونی', true], ['بی‌پاسخ ماندن', false], ['جریمه شهروند', false], ['حذف درخواست', false],
        ]],
    ],
    [
        ['مهم‌ترین عنصر قرارداد کار چیست؟', 'تعیین نوع کار و حقوق پایه الزامی است.', [
            ['نوع کار و حقوق', true], ['رنگ لباس', false], ['علاقه شخصی', false], ['نام مستعار', false],
        ]],
        ['تأخیر در پرداخت حقوق چه پیامدی دارد؟', 'کارفرما متخلف محسوب می‌شود.', [
            ['بی‌اثر است', false], ['کارفرما متخلف است', true], ['حق کارگر ساقط می‌شود', false], ['مجاز است', false],
        ]],
        ['قرارداد شفاهی کار چه مشکلی دارد؟', 'در اختلاف، اثبات شرایط سخت‌تر است.', [
            ['هیچ مشکلی ندارد', false], ['اثبات شرایط سخت‌تر است', true], ['همیشه بهتر است', false], ['غیرقانونی است', false],
        ]],
    ],
    [
        ['بیمه تأمین اجتماعی توسط چه کسی پرداخت می‌شود؟', 'سهم کارگر و کارفرما طبق قانون.', [
            ['فقط کارگر', false], ['کارگر و کارفرما', true], ['فقط دولت', false], ['هیچ‌کس', false],
        ]],
        ['عدم بیمه کارگر چه عواقبی دارد؟', 'کارفرما جریمه و تعهدات قانونی دارد.', [
            ['بی‌اثر است', false], ['جریمه کارفرما', true], ['پاداش کارفرما', false], ['اختیاری است', false],
        ]],
        ['یکی از مزایای بیمه چیست؟', 'پوشش درمان و بازنشستگی.', [
            ['درمان و بازنشستگی', true], ['حذف حقوق', false], ['افزایش ساعت کار اجباری', false], ['ممنوعیت مرخصی', false],
        ]],
    ],
    [
        ['مرخصی استحقاقی سالانه برای کارگر چیست؟', 'حق قانونی استراحت با حفظ حقوق.', [
            ['حق قانونی با حفظ حقوق', true], ['اختیاری کارفرما', false], ['بدون حقوق', false], ['ممنوع', false],
        ]],
        ['کار در تعطیل رسمی چگونه جبران می‌شود؟', 'با اضافه‌کار یا جایگزین طبق قانون.', [
            ['بدون جبران', false], ['اضافه‌کار طبق قانون', true], ['کسر حقوق', false], ['اختیاری', false],
        ]],
        ['کارفرما می‌تواند مرخصی را حذف کند؟', 'خیر، حق قانونی کارگر است.', [
            ['بله', false], ['خیر', true], ['گاهی', false], ['برای کارگران جدید', false],
        ]],
    ],
    [
        ['ثبت رسمی ازدواج چه فایده‌ای دارد؟', 'آثار حقوقی مانند ارث و نفقه را تثبیت می‌کند.', [
            ['تثبیت آثار حقوقی', true], ['فقط تشریفات', false], ['اختیاری', false], ['بی‌فایده', false],
        ]],
        ['عقد بدون ثبت رسمی چه وضعیتی دارد؟', 'آثار مدنی کامل ندارد.', [
            ['کامل است', false], ['آثار مدنی کامل ندارد', true], ['بهتر است', false], ['برابر ثبت رسمی', false],
        ]],
        ['کدام نهاد ازدواج را ثبت می‌کند؟', 'دفاتر رسید ازدواج و طلاق.', [
            ['دفاتر رسمی', true], ['پلیس', false], ['شهرداری', false], ['بیمارستان', false],
        ]],
    ],
    [
        ['نفقه فرزند بر عهده کیست؟', 'عموماً پدر طبق قانون.', [
            ['پدر', true], ['مادر همیشه', false], ['دولت', false], ['کسی', false],
        ]],
        ['حضانت بر اساس چه معیاری تعیین می‌شود؟', 'مصلحت کودک در دادگاه.', [
            ['مصلحت کودک', true], ['فقط سن', false], ['قرعه', false], ['نظر همسایه', false],
        ]],
        ['آیا حضانت با نفقه یکی است؟', 'خیر، دو مقوله حقوقی جدا هستند.', [
            ['بله', false], ['خیر', true], ['گاهی', false], ['فقط برای دختر', false],
        ]],
    ],
];

$qStmt = $db->prepare(
    'INSERT INTO law_game_questions (level_id, sort_order, question_text, explanation)
     VALUES (:level_id, :sort_order, :question_text, :explanation)'
);
$oStmt = $db->prepare(
    'INSERT INTO law_game_question_options (question_id, label, is_correct, sort_order)
     VALUES (:question_id, :label, :is_correct, :sort_order)'
);

foreach ($questionSets as $index => $questions) {
    $levelId = $levelIds[$index];
    foreach ($questions as $qIndex => [$text, $explanation, $options]) {
        $qStmt->execute([
            'level_id' => $levelId,
            'sort_order' => $qIndex + 1,
            'question_text' => $text,
            'explanation' => $explanation,
        ]);
        $questionId = (int) $db->lastInsertId();
        foreach ($options as $oIndex => [$label, $correct]) {
            $oStmt->execute([
                'question_id' => $questionId,
                'label' => $label,
                'is_correct' => $correct ? 1 : 0,
                'sort_order' => $oIndex + 1,
            ]);
        }
    }
}

$today = date('Y-m-d');
$dailyStmt = $db->prepare(
    'INSERT INTO law_game_daily_laws (calendar_date, title, summary, link_route)
     VALUES (:calendar_date, :title, :summary, :link_route)
     ON DUPLICATE KEY UPDATE title = VALUES(title), summary = VALUES(summary)'
);
$dailyStmt->execute([
    'calendar_date' => $today,
    'title' => 'حق رأی شهروندان',
    'summary' => 'هر ایرانی بالای ۱۸ سال می‌تواند در انتخابات شرکت کند. مشارکت در انتخابات یکی از راه‌های اثرگذاری بر تصمیم‌های عمومی است.',
    'link_route' => 'law_game',
]);

echo "Law game migration + seed complete.\n";
