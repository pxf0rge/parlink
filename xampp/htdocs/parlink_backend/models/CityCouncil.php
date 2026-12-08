<?php

declare(strict_types=1);

namespace Parlink\Models;

use PDO;

final class CityCouncil
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function getCouncilByCityId(int $cityId): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT c.*, ci.province_id, p.name AS province_name
             FROM councils c
             LEFT JOIN cities ci ON ci.id = c.city_id
             LEFT JOIN provinces p ON p.id = ci.province_id
             WHERE c.city_id = ? AND c.is_active = 1 LIMIT 1'
        );
        $stmt->execute([$cityId]);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);
        if ($row) {
            $row['stats_cache'] = $row['stats_cache'] ? json_decode((string)$row['stats_cache'], true) : [];
            return $row;
        }

        // اگر شورا ثبت نشده بود، از جدول شهرهای کشور واکشی و خودکار ایجاد می‌کنیم
        $cityStmt = $this->db->prepare(
            'SELECT ci.id, ci.name, ci.electoral_district, ci.province_id, p.name AS province_name
             FROM cities ci
             LEFT JOIN provinces p ON p.id = ci.province_id
             WHERE ci.id = ? LIMIT 1'
        );
        $cityStmt->execute([$cityId]);
        $city = $cityStmt->fetch(PDO::FETCH_ASSOC);
        if (!$city) {
            return null;
        }

        $cityName = trim((string)$city['name']);
        $termLabel = '';
        $termSubtitle = "شورای اسلامی شهر {$cityName} و مدیریت شهری";
        $overview = "شورای اسلامی شهر {$cityName} نهاد محلی منتخب مردم است که بر مدیریت شهری نظارت می‌کند، بودجه شهرداری را بررسی و تصویب می‌نماید و برای ارتقای خدمات و عمران شهری تصمیم‌گیری می‌کند.";

        $ins = $this->db->prepare('INSERT INTO councils (city_id, city_name, term_label, term_subtitle, overview, stats_cache, is_active) VALUES (?, ?, ?, ?, ?, NULL, 1)');
        try {
            $ins->execute([$cityId, $cityName, $termLabel, $termSubtitle, $overview]);
            $councilId = (int)$this->db->lastInsertId();
        } catch (\Throwable $e) {
            // در صورت درج همزمان
            $reCheck = $this->db->prepare('SELECT id FROM councils WHERE city_id = ? LIMIT 1');
            $reCheck->execute([$cityId]);
            $councilId = (int)$reCheck->fetchColumn();
        }

        if ($councilId > 0) {
            $chkComm = $this->db->prepare('SELECT COUNT(*) FROM council_commissions WHERE council_id = ?');
            $chkComm->execute([$councilId]);
            if ((int)$chkComm->fetchColumn() === 0) {
                $commissions = [
                    ['برنامه و بودجه', 'بررسی بودجه شهرداری و نظارت بر منابع مالی', 1],
                    ['عمران و حمل‌ونقل', 'پروژه‌های عمرانی، ترافیک و زیرساخت شهری', 2],
                    ['خدمات و سلامت شهری', 'خدمات شهری، فضای سبز، پسماند و محیط زیست', 3],
                    ['فرهنگی و امور اجتماعی', 'امور فرهنگی، ورزشی، گردشگری و مشارکت اجتماعی', 4],
                    ['نظارت و حقوقی', 'نظارت بر قوانین، قراردادها و حقوق شهروندی', 5],
                ];
                $insComm = $this->db->prepare('INSERT INTO council_commissions (council_id, title, description, sort_order) VALUES (?, ?, ?, ?)');
                foreach ($commissions as $comm) {
                    $insComm->execute([$councilId, $comm[0], $comm[1], $comm[2]]);
                }
            }
            $this->ensureMembersForCouncil($councilId, $cityName, $cityId);
        }

        return [
            'id' => $councilId,
            'city_id' => $cityId,
            'city_name' => $cityName,
            'province_id' => $city['province_id'] ?? null,
            'province_name' => $city['province_name'] ?? null,
            'term_label' => $termLabel,
            'term_subtitle' => $termSubtitle,
            'overview' => $overview,
            'stats_cache' => [],
            'is_active' => 1,
        ];
    }

    public function getCouncilById(int $id): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT c.*, ci.province_id, p.name AS province_name
             FROM councils c
             LEFT JOIN cities ci ON ci.id = c.city_id
             LEFT JOIN provinces p ON p.id = ci.province_id
             WHERE c.id = ? AND c.is_active = 1 LIMIT 1'
        );
        $stmt->execute([$id]);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);
        if ($row) {
            $row['stats_cache'] = $row['stats_cache'] ? json_decode((string)$row['stats_cache'], true) : [];
            return $row;
        }
        return null;
    }

    public function getProvinces(): array
    {
        $stmt = $this->db->query('SELECT id, name FROM provinces WHERE is_active = 1 ORDER BY name ASC');
        return $stmt->fetchAll(PDO::FETCH_ASSOC);
    }

    public function getCitiesByProvince(int $provinceId): array
    {
        $stmt = $this->db->prepare('SELECT id, name, electoral_district FROM cities WHERE province_id = ? AND is_active = 1 ORDER BY sort_order ASC, name ASC');
        $stmt->execute([$provinceId]);
        return $stmt->fetchAll(PDO::FETCH_ASSOC);
    }

    public function getCouncilByDistrict(string $district): ?array
    {
        $d = trim($district);
        if ($d === '') {
            return null;
        }
        $stmt = $this->db->prepare('SELECT id FROM cities WHERE electoral_district = ? OR name LIKE ? ORDER BY id ASC LIMIT 1');
        $stmt->execute([$d, '%' . $d . '%']);
        $cityId = $stmt->fetchColumn();
        if ($cityId) {
            return $this->getCouncilByCityId((int)$cityId);
        }
        return null;
    }

    public function getDefaultTehranCouncil(): ?array
    {
        $stmt = $this->db->query("SELECT * FROM councils WHERE city_name LIKE '%تهران%' AND is_active = 1 LIMIT 1");
        $row = $stmt->fetch(PDO::FETCH_ASSOC);
        if ($row) {
            $row['stats_cache'] = $row['stats_cache'] ? json_decode((string)$row['stats_cache'], true) : [];
            return $row;
        }

        // اگر در councils نبود، شناسه تهران را از جدول شهرهای کشور می‌یابیم
        $stmtCity = $this->db->query("SELECT id FROM cities WHERE name LIKE '%تهران%' ORDER BY id ASC LIMIT 1");
        $tehranId = $stmtCity->fetchColumn();
        if ($tehranId) {
            return $this->getCouncilByCityId((int)$tehranId);
        }

        // اولین شهر کشور
        $stmtFirst = $this->db->query("SELECT id FROM cities ORDER BY id ASC LIMIT 1");
        $firstId = $stmtFirst->fetchColumn();
        if ($firstId) {
            return $this->getCouncilByCityId((int)$firstId);
        }

        return null;
    }

    public function getCouncilCommissions(int $councilId): array
    {
        $stmt = $this->db->prepare('SELECT id, title, description, sort_order FROM council_commissions WHERE council_id = ? ORDER BY sort_order ASC, id ASC');
        $stmt->execute([$councilId]);
        return $stmt->fetchAll(PDO::FETCH_ASSOC);
    }

    public function ensureMembersForCouncil(int $councilId, string $cityName, int $cityId): void
    {
        $chk = $this->db->prepare('SELECT COUNT(*) FROM council_members WHERE council_id = ?');
        $chk->execute([$councilId]);
        if ((int)$chk->fetchColumn() > 0) {
            return;
        }

        $templates = [
            ['محمدحسین رضایی', 'رئیس شورا', 'منطقه مرکزی', 'نظارت و حقوقی', "مهندس عمران، کارشناس ارشد مدیریت شهری و رئیس شورای اسلامی شهر {$cityName}.", '۰۹۱۲***۱۰۱'],
            ['علیرضا کریمی', 'نایب رئیس شورا', 'منطقه ۲', 'برنامه و بودجه', "دانش‌آموخته اقتصاد، نایب رئیس شورا و عضو کمیسیون بودجه شورای شهر {$cityName}.", '۰۹۱۲***۱۰۲'],
            ['فاطمه حسینی', 'سخنگوی شورا', 'منطقه ۳', 'فرهنگی و اجتماعی', "فعال اجتماعی و فرهنگی، عضو هیئت رئیسه و سخنگوی شورای اسلامی شهر {$cityName}.", '۰۹۱۲***۱۰۳'],
            ['حمیدرضا صادقی', 'رئیس کمیسیون', 'منطقه ۱', 'عمران و حمل‌ونقل', "دکترای مهندسی ترافیک، رئیس کمیسیون عمران و زیرساخت شهری {$cityName}.", '۰۹۱۲***۱۰۴'],
            ['مجید موسوی', 'رئیس کمیسیون', 'منطقه ۴', 'خدمات و سلامت شهری', "کارشناس ارشد بهداشت محیط، رئیس کمیسیون خدمات و محیط زیست شورای شهر {$cityName}.", '۰۹۱۲***۱۰۵'],
            ['زهرا میرزایی', 'عضو شورا', 'منطقه ۵', 'فرهنگی و اجتماعی', "مدرس دانشگاه و کارشناس حوزه زنان، عضو کمیسیون فرهنگی و اجتماعی شهر {$cityName}.", '۰۹۱۲***۱۰۶'],
            ['محسن اکبری', 'عضو شورا', 'منطقه مرکزی', 'برنامه و بودجه', "کارشناس ارشد حسابداری و مدیریت مالی، عضو کمیسیون برنامه و بودجه شهر {$cityName}.", '۰۹۱۲***۱۰۷'],
        ];

        $defaultPasswordHash = password_hash('Parlink@1234', PASSWORD_DEFAULT);
        $stmtCheckUser = $this->db->prepare("SELECT id FROM users WHERE username = ? LIMIT 1");
        $stmtInsertUser = $this->db->prepare(
            "INSERT INTO users
             (first_name, last_name, phone_number, username, password_hash, city_id, electoral_district, role, profile_completed, is_active)
             VALUES
             (:first_name, :last_name, :phone, :username, :password_hash, :city_id, :electoral_district, 'council_member', 1, 1)"
        );
        $stmtInsertMember = $this->db->prepare(
            "INSERT INTO council_members (council_id, user_id, full_name, role, district, commission, party, bio, phone_hint, order_index, is_active)
             VALUES (:cid, :uid, :name, :role, :district, :comm, :party, :bio, :phone, :ord, 1)"
        );

        $order = 1;
        foreach ($templates as $m) {
            $fullName = $m[0];
            $role = $m[1];
            $district = $m[2];
            $comm = $m[3];
            $bio = $m[4];
            $phoneHint = $m[5];

            $nameParts = explode(' ', trim($fullName));
            $firstName = array_shift($nameParts) ?: 'عضو';
            $lastName = implode(' ', $nameParts) ?: 'شورا';
            $username = 'council_' . $cityId . '_' . $order;
            $phone = '0988' . substr(str_pad((string)$cityId, 6, '0', STR_PAD_LEFT), -6) . sprintf('%02d', $order);

            $stmtCheckUser->execute([$username]);
            $userId = $stmtCheckUser->fetchColumn();
            if (!$userId) {
                try {
                    $stmtInsertUser->execute([
                        'first_name' => $firstName,
                        'last_name' => $lastName,
                        'phone' => $phone,
                        'username' => $username,
                        'password_hash' => $defaultPasswordHash,
                        'city_id' => $cityId,
                        'electoral_district' => $district,
                    ]);
                    $userId = (int)$this->db->lastInsertId();
                } catch (\Throwable) {
                    $userId = null;
                }
            } else {
                $userId = (int)$userId;
            }

            try {
                $stmtInsertMember->execute([
                    'cid' => $councilId,
                    'uid' => $userId,
                    'name' => $fullName,
                    'role' => $role,
                    'district' => $district,
                    'comm' => $comm,
                    'party' => 'مستقل / خدمتگزاران مدیریت شهری',
                    'bio' => $bio,
                    'phone' => $phoneHint,
                    'ord' => $order,
                ]);
            } catch (\Throwable) {
                // ignore
            }
            $order++;
        }

        // بررسی و درج ۳ مصوبه پیش‌فرض اگر هنوز مصوبه‌ای ندارد
        $chkRes = $this->db->prepare('SELECT COUNT(*) FROM city_resolutions WHERE council_id = ?');
        $chkRes->execute([$councilId]);
        if ((int)$chkRes->fetchColumn() === 0) {
            $stmtInsertRes = $this->db->prepare(
                "INSERT INTO city_resolutions (council_id, title, summary, body, status, category, date_label, resolved_at)
                 VALUES (?, ?, ?, ?, ?, ?, ?, ?)"
            );
            $sampleRes = [
                [
                    "تصویب بودجه سالانه و اعتبارات پروژه‌های عمرانی شهر {$cityName}",
                    "تصویب لایحه بودجه با تأکید بر اولویت‌بخشی به توسعه زیرساخت‌ها، معابر و حمل‌ونقل شهری.",
                    "در جلسه علنی شورا، کلیات و جزئیات بودجه با تأکید بر شفافیت مالی و تکمیل پروژه‌های نیمه‌تمام شهری به تصویب رسید.",
                    'مصوب',
                    'بودجه و مالی',
                    '۱۴۰۳/۱۱/۲۰',
                ],
                [
                    "طرح ساماندهی خدمات شهری و نوسازی ناوگان حمل‌ونقل عمومی شهر {$cityName}",
                    "بهسازی ناوگان حمل‌ونقل درون‌شهری و توسعه خطوط خدماتی برای رفاه حال شهروندان.",
                    "شهرداری مکلف گردید با بهره‌گیری از تسهیلات ویژه، نسبت به نوسازی ناوگان عمومی و استانداردسازی ایستگاه‌ها اقدام نماید.",
                    'در حال اجرا',
                    'عمران و حمل‌ونقل',
                    '۱۴۰۳/۱۰/۱۵',
                ],
                [
                    "برنامه ساماندهی فضای سبز، تفکیک پسماند و بهبود سیمای شهری {$cityName}",
                    "طرح توسعه پارک‌های محله‌ای، بهینه‌سازی مصرف آب در فضای سبز و تفکیک پسماند از مبدأ.",
                    "این مصوبه در راستای ارتقای سلامت محیط زیست شهری و ایجاد نشاط عمومی شهروندان به تصویب رسید.",
                    'در حال اجرا',
                    'خدمات شهری',
                    '۱۴۰۳/۰۹/۱۸',
                ],
            ];
            foreach ($sampleRes as $sr) {
                $stmtInsertRes->execute([
                    $councilId,
                    $sr[0],
                    $sr[1],
                    $sr[2],
                    $sr[3],
                    $sr[4],
                    $sr[5],
                    date('Y-m-d'),
                ]);
            }
        }
    }

    public function getMembers(int $councilId, ?string $commission = null, ?string $q = null, ?int $userId = null): array
    {
        $chkMembers = $this->db->prepare('SELECT COUNT(*) FROM council_members WHERE council_id = ?');
        $chkMembers->execute([$councilId]);
        if ((int)$chkMembers->fetchColumn() === 0) {
            $c = $this->getCouncilById($councilId);
            if ($c) {
                $this->ensureMembersForCouncil($councilId, (string)$c['city_name'], (int)$c['city_id']);
            }
        }

        $sql = 'SELECT cm.*, u.username, u.phone_number AS user_phone,
                       (SELECT COUNT(*) FROM council_member_follows WHERE member_id = cm.id) AS followers_count';
        if ($userId) {
            $sql .= ', (SELECT COUNT(*) FROM council_member_follows WHERE member_id = cm.id AND user_id = :userId) > 0 AS is_followed';
        } else {
            $sql .= ', 0 AS is_followed';
        }
        $sql .= ' FROM council_members cm
                  LEFT JOIN users u ON u.id = cm.user_id
                  WHERE cm.council_id = :councilId AND cm.is_active = 1';

        $params = ['councilId' => $councilId];
        if ($userId) {
            $params['userId'] = $userId;
        }

        if ($commission !== null && trim($commission) !== '' && $commission !== 'همه') {
            $sql .= ' AND cm.commission = :commission';
            $params['commission'] = trim($commission);
        }

        if ($q !== null && trim($q) !== '') {
            $sql .= ' AND (cm.full_name LIKE :q1 OR cm.district LIKE :q2 OR cm.bio LIKE :q3 OR u.username LIKE :q4)';
            $qVal = '%' . trim($q) . '%';
            $params['q1'] = $qVal;
            $params['q2'] = $qVal;
            $params['q3'] = $qVal;
            $params['q4'] = $qVal;
        }

        $sql .= ' ORDER BY cm.order_index ASC, cm.id ASC';

        $stmt = $this->db->prepare($sql);
        $stmt->execute($params);
        $rows = $stmt->fetchAll(PDO::FETCH_ASSOC);
        foreach ($rows as &$r) {
            $r['is_followed'] = (bool)($r['is_followed'] ?? false);
            $r['followers_count'] = (int)($r['followers_count'] ?? 0);
        }
        return $rows;
    }

    public function getMemberById(int $id, ?int $userId = null): ?array
    {
        $sql = 'SELECT cm.*, u.username, u.phone_number AS user_phone, c.city_name, c.term_label,
                       (SELECT COUNT(*) FROM council_member_follows WHERE member_id = cm.id) AS followers_count';
        if ($userId) {
            $sql .= ', (SELECT COUNT(*) FROM council_member_follows WHERE member_id = cm.id AND user_id = :userId) > 0 AS is_followed';
        } else {
            $sql .= ', 0 AS is_followed';
        }
        $sql .= ' FROM council_members cm
                  JOIN councils c ON c.id = cm.council_id
                  LEFT JOIN users u ON u.id = cm.user_id
                  WHERE cm.id = :id LIMIT 1';

        $params = ['id' => $id];
        if ($userId) {
            $params['userId'] = $userId;
        }
        $stmt = $this->db->prepare($sql);
        $stmt->execute($params);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!$row) {
            return null;
        }
        $row['is_followed'] = (bool)($row['is_followed'] ?? false);
        $row['followers_count'] = (int)($row['followers_count'] ?? 0);
        return $row;
    }

    public function findMemberByUserId(int $userId): ?array
    {
        $stmt = $this->db->prepare(
            'SELECT cm.*, c.city_name, c.term_label, c.city_id,
                    u.username, u.phone_number AS user_phone, u.first_name, u.last_name
             FROM council_members cm
             JOIN councils c ON c.id = cm.council_id
             JOIN users u ON u.id = cm.user_id
             WHERE cm.user_id = ? AND cm.is_active = 1
             LIMIT 1'
        );
        $stmt->execute([$userId]);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);
        return $row ?: null;
    }

    public function getMyMember(int $userId, ?int $cityId = null): ?array
    {
        // ۱. بررسی اینکه آیا کاربر عضوی را مستقیماً دنبال کرده یا انتخاب کرده است
        $stmtFollow = $this->db->prepare('SELECT member_id FROM council_member_follows WHERE user_id = ? ORDER BY id DESC LIMIT 1');
        $stmtFollow->execute([$userId]);
        $followedId = $stmtFollow->fetchColumn();
        if ($followedId) {
            return $this->getMemberById((int)$followedId, $userId);
        }

        // ۲. پیدا کردن شورا بر اساس شهر کاربر یا شناسه شهر ارسالی
        $council = null;
        if ($cityId) {
            $council = $this->getCouncilByCityId($cityId);
            if (!$council) {
                return null;
            }
        }
        if (!$council && $userId) {
            $uStmt = $this->db->prepare('SELECT city_id FROM users WHERE id = ?');
            $uStmt->execute([$userId]);
            $uCityId = (int)$uStmt->fetchColumn();
            if ($uCityId) {
                $council = $this->getCouncilByCityId($uCityId);
            }
        }
        if (!$council) {
            $council = $this->getDefaultTehranCouncil();
        }

        if (!$council) {
            return null;
        }

        // ۳. انتخاب عضو رئیس یا اولین عضو فعال شورا
        $stmt = $this->db->prepare('SELECT id FROM council_members WHERE council_id = ? AND is_active = 1 ORDER BY order_index ASC, id ASC LIMIT 1');
        $stmt->execute([$council['id']]);
        $firstId = $stmt->fetchColumn();
        if (!$firstId) {
            return null;
        }
        return $this->getMemberById((int)$firstId, $userId);
    }

    public function followMember(int $userId, int $memberId): bool
    {
        $stmt = $this->db->prepare('INSERT IGNORE INTO council_member_follows (user_id, member_id) VALUES (?, ?)');
        return $stmt->execute([$userId, $memberId]);
    }

    public function unfollowMember(int $userId, int $memberId): bool
    {
        $stmt = $this->db->prepare('DELETE FROM council_member_follows WHERE user_id = ? AND member_id = ?');
        return $stmt->execute([$userId, $memberId]);
    }

    public function getResolutions(int $councilId, ?string $status = null, ?string $category = null, ?string $q = null, int $limit = 50): array
    {
        $sql = 'SELECT cr.*, c.city_name FROM city_resolutions cr JOIN councils c ON c.id = cr.council_id WHERE cr.council_id = :councilId';
        $params = ['councilId' => $councilId];

        if ($status !== null && trim($status) !== '' && $status !== 'همه') {
            $sql .= ' AND cr.status = :status';
            $params['status'] = trim($status);
        }

        if ($category !== null && trim($category) !== '' && $category !== 'همه') {
            $sql .= ' AND cr.category = :category';
            $params['category'] = trim($category);
        }

        if ($q !== null && trim($q) !== '') {
            $sql .= ' AND (cr.title LIKE :q1 OR cr.summary LIKE :q2 OR cr.body LIKE :q3)';
            $qVal = '%' . trim($q) . '%';
            $params['q1'] = $qVal;
            $params['q2'] = $qVal;
            $params['q3'] = $qVal;
        }

        $sql .= ' ORDER BY cr.id DESC LIMIT ' . (int)$limit;

        $stmt = $this->db->prepare($sql);
        $stmt->execute($params);
        return $stmt->fetchAll(PDO::FETCH_ASSOC);
    }

    public function getResolutionById(int $id): ?array
    {
        $stmt = $this->db->prepare('SELECT cr.*, c.city_name, c.term_label FROM city_resolutions cr JOIN councils c ON c.id = cr.council_id WHERE cr.id = ? LIMIT 1');
        $stmt->execute([$id]);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!$row) {
            return null;
        }

        $row['progress_percent'] = (int)($row['progress_percent'] ?? 0);

        // واکشی رویدادها و روند کار اجرایی مصوبه
        $tStmt = $this->db->prepare('SELECT * FROM city_resolution_timeline WHERE resolution_id = ? ORDER BY order_index ASC, id ASC');
        $tStmt->execute([$id]);
        $row['timeline'] = $tStmt->fetchAll(PDO::FETCH_ASSOC);

        // واکشی گزارش‌های نظارتی و پیشرفت
        $rStmt = $this->db->prepare('SELECT * FROM city_resolution_reports WHERE resolution_id = ? ORDER BY id DESC');
        $rStmt->execute([$id]);
        $row['reports'] = $rStmt->fetchAll(PDO::FETCH_ASSOC);

        return $row;
    }

    // --- Admin CRUD ---
    public function listAllCouncils(?string $q = null): array
    {
        $sql = 'SELECT c.*,
                       (SELECT COUNT(*) FROM council_members WHERE council_id = c.id) as members_count,
                       (SELECT COUNT(*) FROM city_resolutions WHERE council_id = c.id) as resolutions_count,
                       p.name as province_name
                FROM councils c
                LEFT JOIN cities ci ON ci.id = c.city_id
                LEFT JOIN provinces p ON p.id = ci.province_id';
        $params = [];
        if ($q !== null && trim($q) !== '') {
            $sql .= ' WHERE c.city_name LIKE :q OR p.name LIKE :q';
            $params['q'] = '%' . trim($q) . '%';
        }
        $sql .= ' ORDER BY (SELECT COUNT(*) FROM council_members WHERE council_id = c.id) DESC, c.id ASC';
        $stmt = $this->db->prepare($sql);
        $stmt->execute($params);
        $rows = $stmt->fetchAll(PDO::FETCH_ASSOC);
        foreach ($rows as &$r) {
            $r['stats_cache'] = $r['stats_cache'] ? json_decode((string)$r['stats_cache'], true) : [];
        }
        return $rows;
    }

    public function searchCities(string $q): array
    {
        if (trim($q) === '') {
            $stmt = $this->db->query(
                'SELECT c.id as city_id, c.name as city_name, c.electoral_district, p.name as province_name,
                        (SELECT id FROM councils WHERE city_id = c.id) as council_id,
                        (SELECT COUNT(*) FROM council_members WHERE council_id = (SELECT id FROM councils WHERE city_id = c.id)) as members_count,
                        (SELECT COUNT(*) FROM city_resolutions WHERE council_id = (SELECT id FROM councils WHERE city_id = c.id)) as resolutions_count
                 FROM cities c
                 JOIN provinces p ON p.id = c.province_id
                 ORDER BY (SELECT COUNT(*) FROM council_members WHERE council_id = (SELECT id FROM councils WHERE city_id = c.id)) DESC, c.id ASC
                 LIMIT 25'
            );
            return $stmt->fetchAll(PDO::FETCH_ASSOC);
        }

        $stmt = $this->db->prepare(
            'SELECT c.id as city_id, c.name as city_name, c.electoral_district, p.name as province_name,
                    (SELECT id FROM councils WHERE city_id = c.id) as council_id,
                    (SELECT COUNT(*) FROM council_members WHERE council_id = (SELECT id FROM councils WHERE city_id = c.id)) as members_count,
                    (SELECT COUNT(*) FROM city_resolutions WHERE council_id = (SELECT id FROM councils WHERE city_id = c.id)) as resolutions_count
             FROM cities c
             JOIN provinces p ON p.id = c.province_id
             WHERE c.name LIKE :q OR p.name LIKE :q OR c.electoral_district LIKE :q
             ORDER BY c.id ASC
             LIMIT 30'
        );
        $stmt->execute(['q' => '%' . trim($q) . '%']);
        return $stmt->fetchAll(PDO::FETCH_ASSOC);
    }

    public function createCouncil(array $data): int
    {
        $stmt = $this->db->prepare('INSERT INTO councils (city_id, city_name, term_label, term_subtitle, overview, stats_cache) VALUES (:city_id, :city_name, :term_label, :term_subtitle, :overview, :stats_cache)');
        $stmt->execute([
            'city_id' => $data['city_id'],
            'city_name' => $data['city_name'],
            'term_label' => $data['term_label'] ?? '',
            'term_subtitle' => $data['term_subtitle'] ?? 'شورای اسلامی شهر و مدیریت شهری',
            'overview' => $data['overview'] ?? null,
            'stats_cache' => isset($data['stats_cache']) ? json_encode($data['stats_cache'], JSON_UNESCAPED_UNICODE) : null,
        ]);
        return (int)$this->db->lastInsertId();
    }

    public function updateCouncil(int $id, array $data): bool
    {
        $fields = [];
        $params = ['id' => $id];
        foreach (['city_id', 'city_name', 'term_label', 'term_subtitle', 'overview', 'is_active'] as $f) {
            if (array_key_exists($f, $data)) {
                $fields[] = "$f = :$f";
                $params[$f] = $data[$f];
            }
        }
        if (array_key_exists('stats_cache', $data)) {
            $fields[] = "stats_cache = :stats_cache";
            $params['stats_cache'] = json_encode($data['stats_cache'], JSON_UNESCAPED_UNICODE);
        }
        if (empty($fields)) {
            return false;
        }
        $sql = 'UPDATE councils SET ' . implode(', ', $fields) . ' WHERE id = :id';
        return $this->db->prepare($sql)->execute($params);
    }

    public function deleteCouncil(int $id): bool
    {
        return $this->db->prepare('DELETE FROM councils WHERE id = ?')->execute([$id]);
    }

    public function createMember(array $data): int
    {
        $stmt = $this->db->prepare('INSERT INTO council_members (council_id, user_id, full_name, role, district, commission, party, bio, photo_url, phone_hint, order_index) VALUES (:council_id, :user_id, :full_name, :role, :district, :commission, :party, :bio, :photo_url, :phone_hint, :order_index)');
        $stmt->execute([
            'council_id' => $data['council_id'],
            'user_id' => $data['user_id'] ?? null,
            'full_name' => $data['full_name'],
            'role' => $data['role'] ?? 'عضو شورا',
            'district' => $data['district'] ?? '',
            'commission' => $data['commission'] ?? '',
            'party' => $data['party'] ?? null,
            'bio' => $data['bio'] ?? null,
            'photo_url' => $data['photo_url'] ?? null,
            'phone_hint' => $data['phone_hint'] ?? null,
            'order_index' => (int)($data['order_index'] ?? 0),
        ]);
        return (int)$this->db->lastInsertId();
    }

    public function updateMember(int $id, array $data): bool
    {
        $fields = [];
        $params = ['id' => $id];
        foreach (['council_id', 'user_id', 'full_name', 'role', 'district', 'commission', 'party', 'bio', 'photo_url', 'phone_hint', 'order_index', 'is_active'] as $f) {
            if (array_key_exists($f, $data)) {
                $fields[] = "$f = :$f";
                $params[$f] = $data[$f];
            }
        }
        if (empty($fields)) {
            return false;
        }
        $sql = 'UPDATE council_members SET ' . implode(', ', $fields) . ' WHERE id = :id';
        return $this->db->prepare($sql)->execute($params);
    }

    public function deleteMember(int $id): bool
    {
        return $this->db->prepare('DELETE FROM council_members WHERE id = ?')->execute([$id]);
    }

    public function createResolution(array $data): int
    {
        $stmt = $this->db->prepare('INSERT INTO city_resolutions (council_id, title, summary, body, status, category, date_label, resolved_at, progress_percent, executive_body, budget) VALUES (:council_id, :title, :summary, :body, :status, :category, :date_label, :resolved_at, :progress_percent, :executive_body, :budget)');
        $stmt->execute([
            'council_id' => $data['council_id'],
            'title' => $data['title'],
            'summary' => $data['summary'],
            'body' => $data['body'] ?? null,
            'status' => $data['status'] ?? 'تصویب‌شده',
            'category' => $data['category'] ?? 'عمومی',
            'date_label' => $data['date_label'] ?? null,
            'resolved_at' => $data['resolved_at'] ?? null,
            'progress_percent' => isset($data['progress_percent']) ? (int)$data['progress_percent'] : 0,
            'executive_body' => $data['executive_body'] ?? null,
            'budget' => $data['budget'] ?? null,
        ]);
        $resId = (int)$this->db->lastInsertId();

        // ایجاد خودکار مرحله اولیه در روند کار (ثبت و تصویب)
        $this->addResolutionTimelineStep($resId, [
            'step_title' => 'تصویب در صحن شورای اسلامی شهر',
            'step_date' => $data['date_label'] ?? date('Y-m-d'),
            'status' => 'completed',
            'description' => 'طرح/لایحه در صحن علنی شورا مطرح و به تصویب رسمی رسید.',
            'order_index' => 1,
        ]);

        return $resId;
    }

    public function updateResolution(int $id, array $data): bool
    {
        $fields = [];
        $params = ['id' => $id];
        foreach (['council_id', 'title', 'summary', 'body', 'status', 'category', 'date_label', 'resolved_at', 'progress_percent', 'executive_body', 'budget'] as $f) {
            if (array_key_exists($f, $data)) {
                $fields[] = "$f = :$f";
                $params[$f] = $data[$f];
            }
        }
        if (empty($fields)) {
            return false;
        }
        $sql = 'UPDATE city_resolutions SET ' . implode(', ', $fields) . ' WHERE id = :id';
        return $this->db->prepare($sql)->execute($params);
    }

    public function deleteResolution(int $id): bool
    {
        $this->db->prepare('DELETE FROM city_resolution_timeline WHERE resolution_id = ?')->execute([$id]);
        $this->db->prepare('DELETE FROM city_resolution_reports WHERE resolution_id = ?')->execute([$id]);
        return $this->db->prepare('DELETE FROM city_resolutions WHERE id = ?')->execute([$id]);
    }

    public function addResolutionTimelineStep(int $resolutionId, array $data): int
    {
        $stmt = $this->db->prepare('INSERT INTO city_resolution_timeline (resolution_id, step_title, step_date, status, description, order_index) VALUES (?, ?, ?, ?, ?, ?)');
        $stmt->execute([
            $resolutionId,
            $data['step_title'],
            $data['step_date'] ?? null,
            $data['status'] ?? 'completed',
            $data['description'] ?? null,
            (int)($data['order_index'] ?? 0),
        ]);
        return (int)$this->db->lastInsertId();
    }

    public function deleteResolutionTimelineStep(int $stepId): bool
    {
        return $this->db->prepare('DELETE FROM city_resolution_timeline WHERE id = ?')->execute([$stepId]);
    }

    public function addResolutionReport(int $resolutionId, array $data): int
    {
        $prog = isset($data['progress_percent']) && is_numeric($data['progress_percent']) ? max(0, min(100, (int)$data['progress_percent'])) : null;
        $stmt = $this->db->prepare('INSERT INTO city_resolution_reports (resolution_id, title, reporter_name, progress_percent, report_text, attachment_url) VALUES (?, ?, ?, ?, ?, ?)');
        $stmt->execute([
            $resolutionId,
            $data['title'],
            $data['reporter_name'] ?? null,
            $prog,
            $data['report_text'],
            $data['attachment_url'] ?? null,
        ]);
        $reportId = (int)$this->db->lastInsertId();

        if ($prog !== null) {
            $this->db->prepare('UPDATE city_resolutions SET progress_percent = ? WHERE id = ?')->execute([$prog, $resolutionId]);
        }

        return $reportId;
    }

    public function deleteResolutionReport(int $reportId): bool
    {
        return $this->db->prepare('DELETE FROM city_resolution_reports WHERE id = ?')->execute([$reportId]);
    }

    public function getCouncilSuggestions(int $councilId, ?string $commission = null, ?string $q = null, ?int $userId = null): array
    {
        $sql = 'SELECT cs.*,
                       COALESCE(u.first_name, "") AS author_first_name,
                       COALESCE(u.last_name, "") AS author_last_name';
        if ($userId) {
            $sql .= ', (SELECT COUNT(*) FROM council_suggestion_supports WHERE suggestion_id = cs.id AND user_id = :userId) > 0 AS supported_by_me';
        } else {
            $sql .= ', 0 AS supported_by_me';
        }
        $sql .= ' FROM council_suggestions cs
                  LEFT JOIN users u ON u.id = cs.author_id
                  WHERE cs.council_id = :councilId';

        $params = ['councilId' => $councilId];
        if ($userId) {
            $params['userId'] = $userId;
        }

        if ($commission !== null && trim($commission) !== '' && $commission !== 'همه') {
            $sql .= ' AND cs.commission_title = :commission';
            $params['commission'] = trim($commission);
        }

        if ($q !== null && trim($q) !== '') {
            $sql .= ' AND (cs.title LIKE :q1 OR cs.description LIKE :q2 OR cs.district LIKE :q3)';
            $qVal = '%' . trim($q) . '%';
            $params['q1'] = $qVal;
            $params['q2'] = $qVal;
            $params['q3'] = $qVal;
        }

        $sql .= ' ORDER BY cs.support_count DESC, cs.id DESC';

        $stmt = $this->db->prepare($sql);
        $stmt->execute($params);
        $rows = $stmt->fetchAll(PDO::FETCH_ASSOC);
        foreach ($rows as &$r) {
            $r['supported_by_me'] = (bool)($r['supported_by_me'] ?? false);
            $r['support_count'] = (int)($r['support_count'] ?? 0);
            $r['author_name'] = trim(($r['author_first_name'] ?? '') . ' ' . ($r['author_last_name'] ?? ''));
            if ($r['author_name'] === '') {
                $r['author_name'] = 'شهروند';
            }
        }
        return $rows;
    }

    public function getCouncilSuggestionById(int $id, ?int $userId = null): ?array
    {
        $sql = 'SELECT cs.*,
                       COALESCE(u.first_name, "") AS author_first_name,
                       COALESCE(u.last_name, "") AS author_last_name,
                       c.city_name';
        if ($userId) {
            $sql .= ', (SELECT COUNT(*) FROM council_suggestion_supports WHERE suggestion_id = cs.id AND user_id = :userId) > 0 AS supported_by_me';
        } else {
            $sql .= ', 0 AS supported_by_me';
        }
        $sql .= ' FROM council_suggestions cs
                  LEFT JOIN users u ON u.id = cs.author_id
                  JOIN councils c ON c.id = cs.council_id
                  WHERE cs.id = :id LIMIT 1';

        $params = ['id' => $id];
        if ($userId) {
            $params['userId'] = $userId;
        }
        $stmt = $this->db->prepare($sql);
        $stmt->execute($params);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!$row) {
            return null;
        }
        $row['supported_by_me'] = (bool)($row['supported_by_me'] ?? false);
        $row['support_count'] = (int)($row['support_count'] ?? 0);
        $row['author_name'] = trim(($row['author_first_name'] ?? '') . ' ' . ($row['author_last_name'] ?? ''));
        if ($row['author_name'] === '') {
            $row['author_name'] = 'شهروند';
        }
        return $row;
    }

    public function createCouncilSuggestion(array $data): int
    {
        $stmt = $this->db->prepare('INSERT INTO council_suggestions (council_id, author_id, commission_id, commission_title, district, title, description, status) VALUES (:council_id, :author_id, :commission_id, :commission_title, :district, :title, :description, :status)');
        $stmt->execute([
            'council_id' => $data['council_id'],
            'author_id' => $data['author_id'],
            'commission_id' => $data['commission_id'] ?? null,
            'commission_title' => $data['commission_title'] ?? '',
            'district' => $data['district'] ?? '',
            'title' => $data['title'],
            'description' => $data['description'],
            'status' => $data['status'] ?? 'under_review',
        ]);
        return (int)$this->db->lastInsertId();
    }

    public function supportCouncilSuggestion(int $suggestionId, int $userId): bool
    {
        $stmt = $this->db->prepare('INSERT IGNORE INTO council_suggestion_supports (suggestion_id, user_id) VALUES (?, ?)');
        $stmt->execute([$suggestionId, $userId]);
        if ($stmt->rowCount() > 0) {
            $this->db->prepare('UPDATE council_suggestions SET support_count = support_count + 1 WHERE id = ?')->execute([$suggestionId]);
            return true;
        }
        return false;
    }

    public function unsupportCouncilSuggestion(int $suggestionId, int $userId): bool
    {
        $stmt = $this->db->prepare('DELETE FROM council_suggestion_supports WHERE suggestion_id = ? AND user_id = ?');
        $stmt->execute([$suggestionId, $userId]);
        if ($stmt->rowCount() > 0) {
            $this->db->prepare('UPDATE council_suggestions SET support_count = GREATEST(0, support_count - 1) WHERE id = ?')->execute([$suggestionId]);
            return true;
        }
        return false;
    }

    public function getDynamicStats(int $councilId, int $commCount): array
    {
        $stmtMem = $this->db->prepare('SELECT COUNT(*) FROM council_members WHERE council_id = ? AND is_active = 1');
        $stmtMem->execute([$councilId]);
        $memberCount = (int)$stmtMem->fetchColumn();

        $stmtRes = $this->db->prepare('SELECT COUNT(*) FROM city_resolutions WHERE council_id = ?');
        $stmtRes->execute([$councilId]);
        $resCount = (int)$stmtRes->fetchColumn();

        $stmtSug = $this->db->prepare('SELECT COUNT(*) FROM council_suggestions WHERE council_id = ?');
        $stmtSug->execute([$councilId]);
        $sugCount = (int)$stmtSug->fetchColumn();

        return [
            ['count' => (string)$memberCount, 'label' => 'عضو شورا', 'icon' => 'groups'],
            ['count' => (string)$commCount, 'label' => 'کمیسیون تخصصی', 'icon' => 'account_tree'],
            ['count' => (string)$resCount, 'label' => 'مصوبه شهر', 'icon' => 'gavel'],
            ['count' => (string)$sugCount, 'label' => 'پیشنهاد شهروندان', 'icon' => 'lightbulb'],
        ];
    }

    public function createMemberWithAccount(array $data): array
    {
        $fullName = trim((string)($data['full_name'] ?? ''));
        if ($fullName === '') {
            throw new \RuntimeException('FULL_NAME_REQUIRED');
        }

        $councilId = (int)($data['council_id'] ?? 0);
        $council = $this->getCouncilById($councilId);
        $cityName = $council['city_name'] ?? '';
        $cityId = $council['city_id'] ?? ($data['city_id'] ?? null);

        // Username
        $usernameRaw = trim((string)($data['username'] ?? ''));
        if ($usernameRaw !== '') {
            $username = \Parlink\Utils\Validator::normalizeUsername($usernameRaw);
            if ($username === null) {
                throw new \RuntimeException('INVALID_USERNAME');
            }
        } else {
            $username = 'shora_' . bin2hex(random_bytes(3));
        }

        $stmtChkUser = $this->db->prepare('SELECT id FROM users WHERE username = ? AND deleted_at IS NULL LIMIT 1');
        $stmtChkUser->execute([$username]);
        if ($stmtChkUser->fetch()) {
            throw new \RuntimeException('USERNAME_TAKEN');
        }

        // Phone
        $phoneRaw = trim((string)($data['phone'] ?? $data['phone_number'] ?? ''));
        $phone = null;
        if ($phoneRaw !== '') {
            $phone = \Parlink\Utils\Validator::normalizeIranPhone($phoneRaw);
            if ($phone === null) {
                throw new \RuntimeException('INVALID_PHONE');
            }
            $stmtChkPhone = $this->db->prepare('SELECT id FROM users WHERE phone_number = ? AND deleted_at IS NULL LIMIT 1');
            $stmtChkPhone->execute([$phone]);
            if ($stmtChkPhone->fetch()) {
                throw new \RuntimeException('PHONE_TAKEN');
            }
        } else {
            $phone = '0988' . sprintf('%07d', random_int(1000000, 9999999));
        }

        // Password
        $password = trim((string)($data['password'] ?? ''));
        if ($password === '' || $password === 'autogen' || $password === '__AUTO__') {
            $password = \Parlink\Utils\Validator::generateSimplePassword(8);
        }
        if (!\Parlink\Utils\Validator::isAcceptablePassword($password)) {
            throw new \RuntimeException('INVALID_PASSWORD');
        }

        $passwordHash = password_hash($password, PASSWORD_DEFAULT);

        $parts = explode(' ', $fullName);
        $firstName = array_shift($parts) ?: 'عضو';
        $lastName = implode(' ', $parts) ?: 'شورا';

        $photoUrl = $data['photo_url'] ?? null;
        $electoralDistrict = 'شورای اسلامی شهر ' . $cityName;

        $stmtUser = $this->db->prepare(
            'INSERT INTO users
             (first_name, last_name, phone_number, username, password_hash, city_id, electoral_district, role, profile_completed, is_active, avatar_url)
             VALUES
             (:first_name, :last_name, :phone, :username, :password_hash, :city_id, :electoral_district, :role, 1, 1, :avatar_url)'
        );
        $stmtUser->execute([
            'first_name' => $firstName,
            'last_name' => $lastName,
            'phone' => $phone,
            'username' => $username,
            'password_hash' => $passwordHash,
            'city_id' => $cityId,
            'electoral_district' => $electoralDistrict,
            'role' => 'council_member',
            'avatar_url' => $photoUrl,
        ]);
        $userId = (int)$this->db->lastInsertId();

        $data['user_id'] = $userId;
        $memberId = $this->createMember($data);

        return [
            'id' => $memberId,
            'user_id' => $userId,
            'council_id' => $councilId,
            'full_name' => $fullName,
            'credentials' => [
                'username' => $username,
                'password' => $password,
                'phone' => $phone,
                'role' => 'عضو شورای اسلامی شهر',
            ],
        ];
    }

    public function updateMemberWithAccount(int $memberId, array $data): bool
    {
        $member = $this->getMemberById($memberId);
        if (!$member) {
            throw new \RuntimeException('MEMBER_NOT_FOUND');
        }

        $userId = isset($member['user_id']) && $member['user_id'] !== null ? (int)$member['user_id'] : null;

        if (!$userId && (!empty($data['username']) || !empty($data['password']))) {
            $this->createMemberWithAccount(array_merge($member, $data));
            return true;
        }

        if ($userId) {
            if (!empty($data['password'])) {
                $password = trim((string)$data['password']);
                if (!\Parlink\Utils\Validator::isAcceptablePassword($password)) {
                    throw new \RuntimeException('INVALID_PASSWORD');
                }
                $hash = password_hash($password, PASSWORD_DEFAULT);
                $this->db->prepare('UPDATE users SET password_hash = ? WHERE id = ?')->execute([$hash, $userId]);
            }

            if (!empty($data['username'])) {
                $username = \Parlink\Utils\Validator::normalizeUsername((string)$data['username']);
                if ($username === null) {
                    throw new \RuntimeException('INVALID_USERNAME');
                }
                $chk = $this->db->prepare('SELECT id FROM users WHERE username = ? AND id <> ? AND deleted_at IS NULL LIMIT 1');
                $chk->execute([$username, $userId]);
                if ($chk->fetch()) {
                    throw new \RuntimeException('USERNAME_TAKEN');
                }
                $this->db->prepare('UPDATE users SET username = ? WHERE id = ?')->execute([$username, $userId]);
            }

            if (!empty($data['phone']) || !empty($data['phone_number'])) {
                $phoneRaw = (string)($data['phone'] ?? $data['phone_number']);
                $phone = \Parlink\Utils\Validator::normalizeIranPhone($phoneRaw);
                if ($phone === null) {
                    throw new \RuntimeException('INVALID_PHONE');
                }
                $chk = $this->db->prepare('SELECT id FROM users WHERE phone_number = ? AND id <> ? AND deleted_at IS NULL LIMIT 1');
                $chk->execute([$phone, $userId]);
                if ($chk->fetch()) {
                    throw new \RuntimeException('PHONE_TAKEN');
                }
                $this->db->prepare('UPDATE users SET phone_number = ? WHERE id = ?')->execute([$phone, $userId]);
            }

            if (!empty($data['full_name'])) {
                $parts = explode(' ', trim((string)$data['full_name']));
                $first = array_shift($parts) ?: 'عضو';
                $last = implode(' ', $parts) ?: 'شورا';
                $this->db->prepare('UPDATE users SET first_name = ?, last_name = ? WHERE id = ?')->execute([$first, $last, $userId]);
            }
            if (isset($data['photo_url'])) {
                $this->db->prepare('UPDATE users SET avatar_url = ? WHERE id = ?')->execute([$data['photo_url'], $userId]);
            }
        }

        return $this->updateMember($memberId, $data);
    }
}
