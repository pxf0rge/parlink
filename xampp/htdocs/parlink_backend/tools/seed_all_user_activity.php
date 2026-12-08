<?php

declare(strict_types=1);

/**
 * Seed فعالیت نمایشی برای «همه» کاربران موجود:
 *  - شهروندان: پیشنهاد، حمایت، درخواست حمایتی، پیام شبکه، دنبال‌کردن نماینده، پروفایل اعتباری
 *  - نمایندگان: فضای کار، پست، تجربه، تایید موضوعات، بازخورد پژوهش، مصاحبه رسانه، آموزش دفتر، پیام دستگاه‌ها
 *
 * همچنین از کاتالوگ مجلس، حساب ورود نماینده می‌سازد (اگر هنوز نباشد).
 *
 * ایدم‌پوتنت: ردیف‌های با پیشوند SEED- / [SEED] دوباره ساخته نمی‌شوند.
 * اجرا: php tools/seed_all_user_activity.php
 */

$app = require dirname(__DIR__) . '/bootstrap.php';
/** @var PDO $db */
$db = \Parlink\Core\Database::connection($app['config']);
$db->exec('SET NAMES utf8mb4');

const SEED_PREFIX = '[SEED]';
const SEED_CODE = 'SEED';
const DEFAULT_REP_PASSWORD = 'Rep@12345';

function tableExists(PDO $db, string $table): bool
{
    $stmt = $db->prepare(
        'SELECT COUNT(*) FROM information_schema.TABLES
         WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = :t'
    );
    $stmt->execute(['t' => $table]);
    return (int) $stmt->fetchColumn() > 0;
}

function columnExists(PDO $db, string $table, string $column): bool
{
    $stmt = $db->prepare(
        'SELECT COUNT(*) FROM information_schema.COLUMNS
         WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = :t AND COLUMN_NAME = :c'
    );
    $stmt->execute(['t' => $table, 'c' => $column]);
    return (int) $stmt->fetchColumn() > 0;
}

function out(string $msg): void
{
    echo $msg . PHP_EOL;
}

$required = [
    'users', 'suggestions', 'suggestion_supports', 'support_requests', 'support_resources',
    'representative_workspace', 'rep_posts', 'rep_domains',
];
foreach ($required as $t) {
    if (!tableExists($db, $t)) {
        fwrite(STDERR, "MISSING TABLE: {$t} — ابتدا migrate_rep_workspace / network را اجرا کنید.\n");
        exit(1);
    }
}

$hasNetwork = tableExists($db, 'network_rooms') && tableExists($db, 'network_messages');
$hasMediaInterview = tableExists($db, 'media_interview_requests') && tableExists($db, 'media_organizations');
$hasResearch = tableExists($db, 'research_center_feedback');
$hasTrainings = tableExists($db, 'office_trainings') && tableExists($db, 'office_training_progress');
$hasAgencies = tableExists($db, 'executive_agencies') && tableExists($db, 'executive_agency_messages');
$hasFollowers = tableExists($db, 'rep_page_followers');
$hasHotTopics = tableExists($db, 'rep_hot_topics') && tableExists($db, 'rep_hot_topic_confirmations');
$hasCredit = tableExists($db, 'credit_profiles');
$hasRepsCatalog = tableExists($db, 'representatives');
$hasUsername = columnExists($db, 'users', 'username') && columnExists($db, 'users', 'password_hash');

// ---------------------------------------------------------------------------
// ۱) ساخت حساب ورود برای نمایندگان کاتالوگ (اگر نداریم)
// ---------------------------------------------------------------------------
$domainIds = $db->query('SELECT id FROM rep_domains ORDER BY sort_order, id')->fetchAll(PDO::FETCH_COLUMN);
if ($domainIds === []) {
    $db->exec(
        "INSERT IGNORE INTO rep_domains (domain_key, label, description, sort_order) VALUES
         ('social','اجتماعی','',1),('economy','اقتصادی','',2),('energy','انرژی','',3)"
    );
    $domainIds = $db->query('SELECT id FROM rep_domains ORDER BY id')->fetchAll(PDO::FETCH_COLUMN);
}
$domainIds = array_map('intval', $domainIds);

$createdReps = 0;
if ($hasRepsCatalog && $hasUsername) {
    $passwordHash = password_hash(DEFAULT_REP_PASSWORD, PASSWORD_DEFAULT);
    $catalog = $db->query(
        'SELECT id, full_name, first_name, last_name, province_name, province_id
         FROM representatives ORDER BY id'
    )->fetchAll(PDO::FETCH_ASSOC);

    $findByUsername = $db->prepare('SELECT id FROM users WHERE username = :u LIMIT 1');
    $findByPhone = $db->prepare('SELECT id FROM users WHERE phone_number = :p LIMIT 1');
    $insUser = $db->prepare(
        'INSERT INTO users (first_name, last_name, phone_number, username, password_hash, role, profile_completed, is_active)
         VALUES (:f, :l, :p, :u, :h, \'representative\', 1, 1)'
    );
    $insWs = $db->prepare(
        'INSERT IGNORE INTO representative_workspace (user_id, domain_id, public_intro)
         VALUES (:u, :d, :i)'
    );

    foreach ($catalog as $i => $row) {
        $catalogId = (int) $row['id'];
        $username = 'rep' . $catalogId;
        $findByUsername->execute(['u' => $username]);
        $uid = $findByUsername->fetchColumn();
        if ($uid !== false) {
            $uid = (int) $uid;
        } else {
            $phone = '0918' . sprintf('%07d', $catalogId % 10000000);
            $findByPhone->execute(['p' => $phone]);
            if ($findByPhone->fetchColumn() !== false) {
                // برخورد نادر تلفن — از شناسه یکتا استفاده کن
                $phone = '0919' . sprintf('%07d', $catalogId % 10000000);
            }
            $first = trim((string) ($row['first_name'] ?? ''));
            $last = trim((string) ($row['last_name'] ?? ''));
            if ($first === '' && $last === '') {
                $parts = preg_split('/\s+/u', trim((string) $row['full_name'])) ?: [];
                $first = $parts[0] ?? 'نماینده';
                $last = count($parts) > 1 ? implode(' ', array_slice($parts, 1)) : (string) $catalogId;
            }
            $insUser->execute([
                'f' => $first,
                'l' => $last,
                'p' => $phone,
                'u' => $username,
                'h' => $passwordHash,
            ]);
            $uid = (int) $db->lastInsertId();
            $createdReps++;
        }
        $domainId = $domainIds[$i % count($domainIds)];
        $insWs->execute([
            'u' => $uid,
            'd' => $domainId,
            'i' => 'نماینده ' . ($row['province_name'] ?: 'مجلس') . ' — گزارش فعالیت‌ها و پیگیری مسائل حوزه.',
        ]);
    }
}
out("حساب نمایندگان ساخته/به‌روز شد: +{$createdReps}");

// ---------------------------------------------------------------------------
// ۲) بارگذاری کاربران
// ---------------------------------------------------------------------------
$citizens = $db->query(
    "SELECT u.id, u.first_name, u.last_name, u.city_id, c.province_id
     FROM users u
     LEFT JOIN cities c ON c.id = u.city_id
     WHERE u.role = 'citizen' AND u.deleted_at IS NULL AND u.is_active = 1
     ORDER BY u.id"
)->fetchAll(PDO::FETCH_ASSOC);

$reps = $db->query(
    "SELECT id, first_name, last_name
     FROM users WHERE role IN ('representative','office_chief') AND deleted_at IS NULL AND is_active = 1
     ORDER BY id"
)->fetchAll(PDO::FETCH_ASSOC);

if ($citizens === []) {
    fwrite(STDERR, "هیچ شهروندی یافت نشد.\n");
    exit(1);
}
if ($reps === []) {
    fwrite(STDERR, "هیچ نماینده‌ای یافت نشد.\n");
    exit(1);
}

$citizenIds = array_map(static fn ($r) => (int) $r['id'], $citizens);
$repIds = array_map(static fn ($r) => (int) $r['id'], $reps);
out('شهروندان: ' . count($citizenIds) . ' | نمایندگان: ' . count($repIds));

// ---------------------------------------------------------------------------
// ۳) منابع حمایتی / آموزش / رسانه / دستگاه‌ها
// ---------------------------------------------------------------------------
$accResources = $db->query(
    "SELECT id FROM support_resources WHERE category = 'accommodation' AND is_active = 1 ORDER BY id"
)->fetchAll(PDO::FETCH_COLUMN);
$finResources = $db->query(
    "SELECT id FROM support_resources WHERE category = 'financial' AND is_active = 1 ORDER BY id"
)->fetchAll(PDO::FETCH_COLUMN);
$accResources = array_map('intval', $accResources);
$finResources = array_map('intval', $finResources);

if ($accResources === [] || $finResources === []) {
    $db->exec(
        "INSERT INTO support_resources
            (category, subcategory, title, description, province, city, capacity, capacity_label, is_active)
         SELECT 'accommodation','مهمانسرا', CONCAT('" . SEED_PREFIX . " مهمانسرا نمونه'), 'اسکان موقت نمایشی', 'تهران', 'تهران', 40, '۴۰ نفر', 1
         FROM DUAL WHERE NOT EXISTS (
            SELECT 1 FROM support_resources WHERE title LIKE '" . SEED_PREFIX . "%' AND category='accommodation' LIMIT 1
         )"
    );
    $db->exec(
        "INSERT INTO support_resources
            (category, subcategory, title, description, province, city, capacity_label, is_active)
         SELECT 'financial','وام', CONCAT('" . SEED_PREFIX . " وام معیشتی'), 'تسهیلات نمایشی', 'تهران', 'تهران', 'تا ۵۰ میلیون', 1
         FROM DUAL WHERE NOT EXISTS (
            SELECT 1 FROM support_resources WHERE title LIKE '" . SEED_PREFIX . "%' AND category='financial' LIMIT 1
         )"
    );
    $accResources = array_map('intval', $db->query(
        "SELECT id FROM support_resources WHERE category='accommodation' AND is_active=1 ORDER BY id"
    )->fetchAll(PDO::FETCH_COLUMN));
    $finResources = array_map('intval', $db->query(
        "SELECT id FROM support_resources WHERE category='financial' AND is_active=1 ORDER BY id"
    )->fetchAll(PDO::FETCH_COLUMN));
}

$trainingIds = [];
if ($hasTrainings) {
    $trainingIds = array_map('intval', $db->query('SELECT id FROM office_trainings ORDER BY id')->fetchAll(PDO::FETCH_COLUMN));
    if ($trainingIds === []) {
        $db->exec(
            "INSERT INTO office_trainings (title, category, summary, content, duration_min)
             VALUES
             ('" . SEED_PREFIX . " پذیرش مراجعه‌کننده','عمومی','آداب پذیرش','محتوای نمایشی آموزش پذیرش',20),
             ('" . SEED_PREFIX . " ثبت درخواست حمایتی','حمایتی','فرم‌ها','محتوای نمایشی ثبت درخواست',25)"
        );
        $trainingIds = array_map('intval', $db->query('SELECT id FROM office_trainings ORDER BY id')->fetchAll(PDO::FETCH_COLUMN));
    }
}

$mediaOrgIds = [];
if ($hasMediaInterview) {
    $mediaOrgIds = array_map('intval', $db->query(
        "SELECT id FROM media_organizations WHERE verification_status IN ('approved','verified') OR verification_status='pending' ORDER BY id"
    )->fetchAll(PDO::FETCH_COLUMN));
    if ($mediaOrgIds === []) {
        // یک رسانه دمو به اولین شهروند وصل کن
        $owner = $citizenIds[0];
        $db->prepare(
            "INSERT INTO media_organizations
                (user_id, name, media_type, responsible_name, province, city, verification_status)
             VALUES (:u, :n, 'news', 'مسئول دمو', 'تهران', 'تهران', 'approved')"
        )->execute(['u' => $owner, 'n' => SEED_PREFIX . ' رسانه نمونه']);
        $mediaOrgIds = [(int) $db->lastInsertId()];
    }
}

$agencyIds = [];
if ($hasAgencies) {
    $agencyIds = array_map('intval', $db->query(
        'SELECT id FROM executive_agencies WHERE is_active = 1 ORDER BY sort_order, id'
    )->fetchAll(PDO::FETCH_COLUMN));
}

// شبکه استانی
$roomByProvince = [];
if ($hasNetwork) {
    $provinces = $db->query('SELECT id, name FROM provinces ORDER BY id')->fetchAll(PDO::FETCH_ASSOC);
    $insRoom = $db->prepare(
        'INSERT IGNORE INTO network_rooms (province_id, title) VALUES (:p, :t)'
    );
    foreach ($provinces as $p) {
        $insRoom->execute([
            'p' => (int) $p['id'],
            't' => 'شبکه مردم ' . $p['name'],
        ]);
    }
    foreach ($db->query('SELECT id, province_id FROM network_rooms') as $row) {
        $roomByProvince[(int) $row['province_id']] = (int) $row['id'];
    }
    // fallback room
    if ($roomByProvince === []) {
        $fallbackProv = (int) $db->query('SELECT id FROM provinces ORDER BY id LIMIT 1')->fetchColumn();
        $db->prepare('INSERT IGNORE INTO network_rooms (province_id, title) VALUES (:p, :t)')
            ->execute(['p' => $fallbackProv, 't' => 'شبکه مردم']);
        $roomByProvince[$fallbackProv] = (int) $db->query('SELECT id FROM network_rooms ORDER BY id LIMIT 1')->fetchColumn();
    }
}

$statuses = ['submitted', 'under_review', 'approved', 'rejected', 'completed'];
$suggestionTypes = ['عمران و شهرسازی', 'آموزش', 'سلامت', 'حمل‌ونقل شهری', 'اشتغال', 'محیط‌زیست'];
$networkBodies = [
    'سلام؛ موضوع اسکان موقت برای خانواده‌های نیازمند را پیگیری کنیم.',
    'پیشنهاد من نوسازی مدارس فرسوده در محله‌های حاشیه است.',
    'آیا کسی از وضعیت وام روستایی خبر دارد؟',
    'جلسه آنلاین حوزه‌مان چهارشنبه برگزار می‌شود؛ بیایید.',
    'گزارش قطعی برق روستاها را به دفتر نماینده بفرستید.',
];

$insSuggestion = $db->prepare(
    'INSERT INTO suggestions
        (author_id, suggestion_type, location_scope, title, description, publish_to_people_network, status, support_count, city_id)
     VALUES (:a, :type, \'city\', :title, :desc, 1, :status, 0, :city)'
);
$hasSuggestionSeed = $db->prepare(
    'SELECT id FROM suggestions WHERE author_id = :a AND title LIKE :t LIMIT 1'
);
$insSupport = $db->prepare(
    'INSERT IGNORE INTO suggestion_supports (suggestion_id, user_id) VALUES (:s, :u)'
);
$bumpSupport = $db->prepare(
    'UPDATE suggestions SET support_count = (
        SELECT COUNT(*) FROM suggestion_supports WHERE suggestion_id = :s
     ) WHERE id = :s2'
);
$insSupportReq = $db->prepare(
    'INSERT INTO support_requests
        (user_id, resource_id, category, representative_id, people_count, form_data, tracking_code, status)
     VALUES (:u, :r, :c, :rep, :people, :form, :code, :status)'
);
$hasSupportReq = $db->prepare(
    'SELECT COUNT(*) FROM support_requests WHERE user_id = :u AND tracking_code LIKE :code'
);
$insCredit = null;
if ($hasCredit) {
    $insCredit = $db->prepare(
        'INSERT IGNORE INTO credit_profiles
            (user_id, credit_score, active_loans, income_monthly_label, is_rural_resident, assessed_at)
         VALUES (:u, :score, :loans, :income, :rural, NOW())'
    );
}
$insFollow = null;
if ($hasFollowers) {
    $insFollow = $db->prepare(
        'INSERT IGNORE INTO rep_page_followers (rep_user_id, user_id) VALUES (:rep, :u)'
    );
}
$insNetMsg = null;
if ($hasNetwork) {
    $insNetMsg = $db->prepare(
        'INSERT INTO network_messages (room_id, author_id, type, body)
         VALUES (:room, :a, \'text\', :body)'
    );
    $hasNetMsg = $db->prepare(
        'SELECT COUNT(*) FROM network_messages WHERE author_id = :a AND body LIKE :b'
    );
}

$citizenSuggestionIds = [];
$citizenDone = 0;
$supportReqDone = 0;
$msgDone = 0;

$db->beginTransaction();
try {
    foreach ($citizens as $idx => $citizen) {
        $uid = (int) $citizen['id'];
        $repId = $repIds[$idx % count($repIds)];

        // پیشنهاد شخصی
        $title = SEED_PREFIX . ' پیشنهاد شهروند #' . $uid;
        $hasSuggestionSeed->execute(['a' => $uid, 't' => $title]);
        $sid = $hasSuggestionSeed->fetchColumn();
        if ($sid === false) {
            $insSuggestion->execute([
                'a' => $uid,
                'type' => $suggestionTypes[$idx % count($suggestionTypes)],
                'title' => $title,
                'desc' => 'این یک پیشنهاد نمایشی برای پر کردن داده دموی کاربر است. موضوع: بهبود خدمات حوزه و پیگیری مسائل محلی.',
                'status' => ($idx % 3 === 0) ? 'approved' : 'pending',
                'city' => $citizen['city_id'] !== null ? (int) $citizen['city_id'] : null,
            ]);
            $sid = (int) $db->lastInsertId();
        } else {
            $sid = (int) $sid;
        }
        $citizenSuggestionIds[] = $sid;

        // درخواست حمایتی (۲ عدد)
        $hasSupportReq->execute(['u' => $uid, 'code' => SEED_CODE . '-%']);
        if ((int) $hasSupportReq->fetchColumn() === 0) {
            foreach ([0, 1] as $n) {
                $isAcc = ($n === 0 && $accResources !== []) || $finResources === [];
                $category = $isAcc ? 'accommodation' : 'financial';
                $resources = $isAcc ? $accResources : $finResources;
                $resourceId = $resources[$idx % count($resources)] ?? null;
                $code = sprintf('%s-U%d-%d', SEED_CODE, $uid, $n + 1);
                $insSupportReq->execute([
                    'u' => $uid,
                    'r' => $resourceId,
                    'c' => $category,
                    'rep' => $repId,
                    'people' => $isAcc ? (1 + ($idx % 4)) : 1,
                    'form' => json_encode([
                        'note' => 'درخواست نمایشی seed',
                        'seed' => true,
                    ], JSON_UNESCAPED_UNICODE),
                    'code' => $code,
                    'status' => $statuses[($idx + $n) % count($statuses)],
                ]);
                $supportReqDone++;
            }
        }

        if ($insCredit !== null) {
            $insCredit->execute([
                'u' => $uid,
                'score' => 520 + ($idx % 280),
                'loans' => $idx % 3,
                'income' => (8 + ($idx % 20)) . ' میلیون تومان',
                'rural' => ($idx % 5 === 0) ? 1 : 0,
            ]);
        }

        if ($insFollow !== null) {
            $insFollow->execute(['rep' => $repId, 'u' => $uid]);
            // یک نماینده دوم هم دنبال شود
            $insFollow->execute(['rep' => $repIds[($idx + 3) % count($repIds)], 'u' => $uid]);
        }

        if ($insNetMsg !== null) {
            $prov = $citizen['province_id'] !== null
                ? (int) $citizen['province_id']
                : (int) array_key_first($roomByProvince);
            if (!isset($roomByProvince[$prov])) {
                $prov = (int) array_key_first($roomByProvince);
            }
            $roomId = $roomByProvince[$prov];
            $body = SEED_PREFIX . ' ' . $networkBodies[$idx % count($networkBodies)];
            $hasNetMsg->execute(['a' => $uid, 'b' => SEED_PREFIX . '%']);
            if ((int) $hasNetMsg->fetchColumn() === 0) {
                $insNetMsg->execute(['room' => $roomId, 'a' => $uid, 'body' => $body]);
                $msgDone++;
            }
        }

        $citizenDone++;
        if ($citizenDone % 100 === 0) {
            out("  … شهروندان: {$citizenDone}");
        }
    }

    // حمایت متقابل از پیشنهادهای seed (و پیشنهادهای موجود)
    $allSuggestionIds = array_map('intval', $db->query(
        'SELECT id FROM suggestions ORDER BY id DESC LIMIT 500'
    )->fetchAll(PDO::FETCH_COLUMN));
    if ($allSuggestionIds === []) {
        $allSuggestionIds = $citizenSuggestionIds;
    }
    $supportLinks = 0;
    foreach ($citizenIds as $i => $uid) {
        for ($k = 0; $k < 5; $k++) {
            $sid = $allSuggestionIds[($i + $k * 7) % count($allSuggestionIds)];
            $insSupport->execute(['s' => $sid, 'u' => $uid]);
            if ($insSupport->rowCount() > 0) {
                $supportLinks++;
            }
        }
    }
    foreach (array_unique($allSuggestionIds) as $sid) {
        $bumpSupport->execute(['s' => $sid, 's2' => $sid]);
    }

    $db->commit();
    out("شهروندان پردازش‌شده: {$citizenDone}");
    out("درخواست حمایتی جدید: {$supportReqDone} | پیام شبکه: {$msgDone} | حمایت‌های جدید: {$supportLinks}");
} catch (Throwable $e) {
    $db->rollBack();
    fwrite(STDERR, 'FAIL citizens: ' . $e->getMessage() . PHP_EOL);
    exit(1);
}

// ---------------------------------------------------------------------------
// ۴) داده برای هر نماینده
// ---------------------------------------------------------------------------
$insPost = $db->prepare(
    'INSERT INTO rep_posts (rep_user_id, scope, kind, topic, title, body, like_count, view_count)
     VALUES (:rep, :scope, :kind, :topic, :title, :body, :likes, :views)'
);
$hasPost = $db->prepare(
    'SELECT COUNT(*) FROM rep_posts WHERE rep_user_id = :r AND title LIKE :t'
);
$insWs = $db->prepare(
    'INSERT IGNORE INTO representative_workspace (user_id, domain_id, public_intro)
     VALUES (:u, :d, :i)'
);
$insInterview = null;
if ($hasMediaInterview && $mediaOrgIds !== []) {
    $insInterview = $db->prepare(
        'INSERT INTO media_interview_requests
            (media_id, rep_user_id, interview_type, subject, questions, preferred_label, status)
         VALUES (:m, :r, :type, :subject, :q, :pref, :status)'
    );
    $hasInterview = $db->prepare(
        'SELECT COUNT(*) FROM media_interview_requests WHERE rep_user_id = :r AND subject LIKE :s'
    );
}
$insFeedback = null;
if ($hasResearch) {
    $insFeedback = $db->prepare(
        'INSERT INTO research_center_feedback (user_id, domain_key, kind, subject, body, status)
         VALUES (:u, :d, :k, :s, :b, :st)'
    );
    $hasFeedback = $db->prepare(
        'SELECT COUNT(*) FROM research_center_feedback WHERE user_id = :u AND subject LIKE :s'
    );
}
$insProgress = null;
if ($hasTrainings && $trainingIds !== []) {
    $insProgress = $db->prepare(
        'INSERT IGNORE INTO office_training_progress (training_id, user_id) VALUES (:t, :u)'
    );
}
$insAgencyMsg = null;
if ($hasAgencies && $agencyIds !== []) {
    $insAgencyMsg = $db->prepare(
        'INSERT INTO executive_agency_messages (agency_id, sender_user_id, body)
         VALUES (:a, :u, :b)'
    );
    $hasAgencyMsg = $db->prepare(
        'SELECT COUNT(*) FROM executive_agency_messages WHERE sender_user_id = :u AND body LIKE :b'
    );
}
$insHotConfirm = null;
$hotTopicIds = [];
if ($hasHotTopics) {
    $hotTopicIds = array_map('intval', $db->query('SELECT id FROM rep_hot_topics ORDER BY id')->fetchAll(PDO::FETCH_COLUMN));
    if ($hotTopicIds === []) {
        $db->prepare(
            'INSERT INTO rep_hot_topics (raised_by_rep_id, title, description, domain, citizen_inquiries, confirm_count, status)
             VALUES (:r, :t, :d, \'social\', 40, 0, \'open\')'
        )->execute([
            'r' => $repIds[0],
            't' => SEED_PREFIX . ' موضوع پرتکرار نمونه',
            'd' => 'موضوع نمایشی برای تایید نمایندگان',
        ]);
        $hotTopicIds = [(int) $db->lastInsertId()];
    }
    $insHotConfirm = $db->prepare(
        'INSERT IGNORE INTO rep_hot_topic_confirmations (topic_id, rep_user_id) VALUES (:t, :r)'
    );
}

$repDone = 0;
$postDone = 0;
$interviewDone = 0;

$db->beginTransaction();
try {
    foreach ($reps as $idx => $rep) {
        $rid = (int) $rep['id'];
        $domainId = $domainIds[$idx % count($domainIds)];
        $insWs->execute([
            'u' => $rid,
            'd' => $domainId,
            'i' => 'گزارش فعالیت‌ها، گفتگو با مردم و پیگیری مسائل حوزه.',
        ]);

        $hasPost->execute(['r' => $rid, 't' => SEED_PREFIX . '%']);
        if ((int) $hasPost->fetchColumn() === 0) {
            $insPost->execute([
                'rep' => $rid,
                'scope' => 'public',
                'kind' => 'text',
                'topic' => null,
                'title' => SEED_PREFIX . ' گزارش هفتگی حوزه',
                'body' => 'این مطلب نمایشی برای صفحه عمومی نماینده است؛ پیگیری مسائل مردم و گزارش جلسات.',
                'likes' => 5 + ($idx % 40),
                'views' => 50 + ($idx % 400),
            ]);
            $insPost->execute([
                'rep' => $rid,
                'scope' => 'colleagues',
                'kind' => 'text',
                'topic' => 'تجربه',
                'title' => SEED_PREFIX . ' انتقال تجربه پیگیری',
                'body' => 'تجربه نمایشی: پیگیری سه‌جانبه با دستگاه‌های اجرایی پاسخ بهتری گرفت.',
                'likes' => 2 + ($idx % 20),
                'views' => 0,
            ]);
            $postDone += 2;
        }

        if ($insInterview !== null) {
            $hasInterview->execute(['r' => $rid, 's' => SEED_PREFIX . '%']);
            if ((int) $hasInterview->fetchColumn() === 0) {
                $types = ['in_person', 'phone', 'online', 'written'];
                $istatus = ['pending', 'approved', 'scheduled', 'rejected'];
                $insInterview->execute([
                    'm' => $mediaOrgIds[$idx % count($mediaOrgIds)],
                    'r' => $rid,
                    'type' => $types[$idx % count($types)],
                    'subject' => SEED_PREFIX . ' درخواست مصاحبه درباره حوزه',
                    'q' => "۱) اولویت‌های حوزه چیست؟\n۲) آخرین پیگیری‌ها چه بود؟",
                    'pref' => 'هفته آینده',
                    'status' => $istatus[$idx % count($istatus)],
                ]);
                $interviewDone++;
            }
        }

        if ($insFeedback !== null) {
            $hasFeedback->execute(['u' => $rid, 's' => SEED_PREFIX . '%']);
            if ((int) $hasFeedback->fetchColumn() === 0) {
                $insFeedback->execute([
                    'u' => $rid,
                    'd' => 'general',
                    'k' => ($idx % 2 === 0) ? 'suggestion' : 'criticism',
                    's' => SEED_PREFIX . ' بازخورد حوزه تخصصی',
                    'b' => 'متن نمایشی بازخورد نماینده برای مرکز پژوهش‌ها.',
                    'st' => ($idx % 3 === 0) ? 'seen' : 'new',
                ]);
            }
        }

        if ($insProgress !== null) {
            $insProgress->execute(['t' => $trainingIds[$idx % count($trainingIds)], 'u' => $rid]);
            if (count($trainingIds) > 1) {
                $insProgress->execute(['t' => $trainingIds[($idx + 1) % count($trainingIds)], 'u' => $rid]);
            }
        }

        if ($insAgencyMsg !== null) {
            $hasAgencyMsg->execute(['u' => $rid, 'b' => SEED_PREFIX . '%']);
            if ((int) $hasAgencyMsg->fetchColumn() === 0) {
                $insAgencyMsg->execute([
                    'a' => $agencyIds[$idx % count($agencyIds)],
                    'u' => $rid,
                    'b' => SEED_PREFIX . ' درخواست پیگیری مکاتبه رسمی با دستگاه اجرایی.',
                ]);
            }
        }

        if ($insHotConfirm !== null && $hotTopicIds !== []) {
            $insHotConfirm->execute([
                't' => $hotTopicIds[$idx % count($hotTopicIds)],
                'r' => $rid,
            ]);
        }

        $repDone++;
        if ($repDone % 50 === 0) {
            out("  … نمایندگان: {$repDone}");
        }
    }

    // به‌روز کردن شمارنده تایید موضوعات
    if ($hasHotTopics) {
        $db->exec(
            'UPDATE rep_hot_topics t
             SET confirm_count = (
                SELECT COUNT(*) FROM rep_hot_topic_confirmations c WHERE c.topic_id = t.id
             )'
        );
    }

    $db->commit();
} catch (Throwable $e) {
    $db->rollBack();
    fwrite(STDERR, 'FAIL reps: ' . $e->getMessage() . PHP_EOL);
    exit(1);
}

out("نمایندگان پردازش‌شده: {$repDone} | پست جدید: {$postDone} | مصاحبه جدید: {$interviewDone}");

// ---------------------------------------------------------------------------
// ۵) خلاصه
// ---------------------------------------------------------------------------
$summary = [
    'citizens' => (int) $db->query("SELECT COUNT(*) FROM users WHERE role='citizen' AND deleted_at IS NULL")->fetchColumn(),
    'representatives' => (int) $db->query("SELECT COUNT(*) FROM users WHERE role IN ('representative','office_chief') AND deleted_at IS NULL")->fetchColumn(),
    'suggestions' => (int) $db->query('SELECT COUNT(*) FROM suggestions')->fetchColumn(),
    'suggestion_supports' => (int) $db->query('SELECT COUNT(*) FROM suggestion_supports')->fetchColumn(),
    'support_requests' => (int) $db->query('SELECT COUNT(*) FROM support_requests')->fetchColumn(),
    'rep_posts' => (int) $db->query('SELECT COUNT(*) FROM rep_posts')->fetchColumn(),
    'seed_support_requests' => (int) $db->query("SELECT COUNT(*) FROM support_requests WHERE tracking_code LIKE 'SEED-%'")->fetchColumn(),
];
if ($hasNetwork) {
    $summary['network_messages'] = (int) $db->query('SELECT COUNT(*) FROM network_messages')->fetchColumn();
}
if ($hasMediaInterview) {
    $summary['media_interviews'] = (int) $db->query('SELECT COUNT(*) FROM media_interview_requests')->fetchColumn();
}
if ($hasResearch) {
    $summary['research_feedback'] = (int) $db->query('SELECT COUNT(*) FROM research_center_feedback')->fetchColumn();
}
if ($hasFollowers) {
    $summary['followers'] = (int) $db->query('SELECT COUNT(*) FROM rep_page_followers')->fetchColumn();
}

out('--- SUMMARY ---');
foreach ($summary as $k => $v) {
    out("{$k}={$v}");
}
out('رمز پیش‌فرض نمایندگان seed: ' . DEFAULT_REP_PASSWORD . ' (username: rep{ID})');
out('seed_all_user_activity: تمام شد.');
