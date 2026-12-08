<?php

declare(strict_types=1);

namespace Parlink\Services;

use PDO;
use RuntimeException;
use InvalidArgumentException;
use Parlink\Models\SharafRecord;
use Parlink\Models\SharafIssue;
use Parlink\Models\SharafUser;

final class SharafCivicMediaService
{
    private readonly SharafRecord $recordModel;
    private readonly SharafIssue $issueModel;
    private readonly SharafUser $userModel;

    private bool $presskitSchemaEnsured = false;

    public function __construct(private readonly PDO $db)
    {
        $this->recordModel = new SharafRecord($this->db);
        $this->issueModel = new SharafIssue($this->db);
        $this->userModel = new SharafUser($this->db);
    }

    public function ensurePresskitSchema(): void
    {
        if ($this->presskitSchemaEnsured) {
            return;
        }
        $this->db->exec(
            'CREATE TABLE IF NOT EXISTS `sharaf_presskit_briefs` (
                `issue_id` VARCHAR(64) NOT NULL PRIMARY KEY,
                `background_summary` TEXT NULL,
                `verified_statistics_json` JSON NULL,
                `parliament_hearing_json` JSON NULL,
                `controversy_points_json` JSON NULL,
                `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;'
        );

        $seeds = [
            'water' => [
                'summary' => 'بسته سیاستی رسانه‌ای تهیه شده توسط دبیرخانه شبکه راهبردی فرهیختگان مجلس شورای اسلامی پیرامون چالش‌های کلان حکمرانی آب و مهار فرونشست.',
                'stats' => [
                    ['label' => 'نرخ فرونشست سالانه دشت اصفهان-برخوار', 'value' => '۱۸ سانتی‌متر'],
                    ['label' => 'کسری مخزن تجمعی آبخوان‌های کشور', 'value' => '۱۴۳ میلیارد مترمکعب'],
                    ['label' => 'سهم مصرف کشاورزی سنتی از آب تجدیدپذیر', 'value' => '۸۶ درصد'],
                    ['label' => 'میزان بازچرخانی پساب صنعتی', 'value' => 'کمتر از ۱۲ درصد'],
                ],
                'hearing' => [
                    'session_date' => '۱۴۰۳/۰۹/۱۰',
                    'topic' => 'استماع گزارش کارشناسی وضعیت فرونشست و ابنیه تاریخی اصفهان',
                    'invited' => 'وزیر نیرو، رئیس سازمان زمین‌شناسی، اساتید دانشگاه تهران',
                ],
                'controversies' => [
                    'اختلاف نظر وزارت نیرو و کشاورزی پیرامون نحوه و سرعت کاهش سطح زیرکشت سنتی',
                    'تأمین مالی طرح‌های انتقال آب و بازچرخانی پساب توسط صنایع فولادی',
                    'حقابه زیست‌محیطی گاوخونی و زاینده‌رود در برابر نیاز شرب یزد و کاشان',
                ],
            ],
            'energy' => [
                'summary' => 'بسته سیاستی و رسانه‌ای کمیسیون انرژی درباره رفع ناترازی برق و گاز، اصلاح تعرفه‌های پلکانی و توسعه نیروگاه‌های تجدیدپذیر.',
                'stats' => [
                    ['label' => 'ناترازی اوج مصرف گاز در زمستان', 'value' => '۲۵۰ میلیون مترمکعب در روز'],
                    ['label' => 'کسری برق در ساعات اوج تابستان', 'value' => '۱۴ هزار مگاوات'],
                    ['label' => 'تلفات انتقال و توزیع شبکه برق', 'value' => '۱۲.۵ درصد'],
                    ['label' => 'سهم نیروگاه‌های تجدیدپذیر از کل ظرفیت', 'value' => 'کمتر از ۲ درصد'],
                ],
                'hearing' => [
                    'session_date' => '۱۴۰۳/۰۹/۱۵',
                    'topic' => 'بررسی راهکارهای تعرفه‌گذاری پلکانی و مشوق‌های صرفه‌جویی صنایع',
                    'invited' => 'وزیر نفت، وزیر نیرو، اتاق بازرگانی، سندیکای صنعت برق',
                ],
                'controversies' => [
                    'تعیین نرخ خوراک پتروشیمی‌ها و تعرفه برق صنایع فلزی',
                    'تخصیص سهمیه بنزین به کدملی اشخاص به جای پلاک خودرو',
                    'تضمین بازگشت سرمایه بخش خصوصی در احداث مزارع خورشیدی',
                ],
            ],
            'access' => [
                'summary' => 'بسته تحلیلی رسانه‌ای پیرامون دسترسی عادلانه به فضاهای عمومی، مناسب‌سازی معابر شهری و ارتقای حمل‌ونقل فراگیر.',
                'stats' => [
                    ['label' => 'نقاط نیازمند اصلاح در معابر شریانی نمونه', 'value' => '۶۴ درصد'],
                    ['label' => 'پوشش ناوگان دسترس‌پذیر حمل‌ونقل شهری', 'value' => '۲۸ درصد'],
                    ['label' => 'الزام قانونی سهم بودجه مناسب‌سازی شهری', 'value' => 'ماده ۲ قانون حمایت'],
                    ['label' => 'استانداردسازی ورودی ساختمان‌های عمومی', 'value' => 'در دست پیگیری کمیسیون'],
                ],
                'hearing' => [
                    'session_date' => '۱۴۰۳/۰۹/۲۲',
                    'topic' => 'ارزیابی اجرای استانداردهای مناسب‌سازی معابر در کلان‌شهرها و شهرهای کوچک',
                    'invited' => 'وزارت کشور، سازمان بهزیستی، نمایندگان تشکل‌های توان‌یابان',
                ],
                'controversies' => [
                    'تضمین اختصاص ردیف بودجه مستقل مناسب‌سازی در بودجه سنواتی شهرداری‌ها',
                    'ضمانت اجرای صدور گواهی عدم خلاف ساختمانی منوط به تاییدیه دسترس‌پذیری',
                    'تفکیک مسئولیت نظارتی میان وزارت راه، کشور و شوراهای اسلامی شهر',
                ],
            ],
            'innovation' => [
                'summary' => 'بسته سیاستی رسانه‌ای برای تسهیل تجاری‌سازی و اجرای آزمایشی راهکارهای فناورانه و دانش‌بنیان در دستگاه‌های اجرایی.',
                'stats' => [
                    ['label' => 'میانگین زمان اخذ مجوز اجرای آزمایشی', 'value' => '۶ تا ۹ ماه'],
                    ['label' => 'سهم خرید تضمینی محصول دانش‌بنیان', 'value' => 'کمتر از ۱۵ درصد'],
                    ['label' => 'ظرفیت ماده ۱۱ قانون جهش تولید دانش‌بنیان', 'value' => 'اعتبار مالیاتی ۱۰۰٪'],
                    ['label' => 'پرونده‌های فعال در سندباکس دستگاه‌ها', 'value' => 'نیازمند یکپارچه‌سازی'],
                ],
                'hearing' => [
                    'session_date' => '۱۴۰۳/۰۹/۲۸',
                    'topic' => 'بررسی موانع صدور مجوز و قراردادهای خرید نخستین محصول شرکت‌های دانش‌بنیان',
                    'invited' => 'معاونت علمی ریاست‌جمهوری، وزارت صمت، نمایندگان شتاب‌دهنده‌ها',
                ],
                'controversies' => [
                    'نحوه پذیرش ریسک شکست آزمایشی فناوری‌های نوین توسط مدیران اجرایی و نهادهای نظارتی',
                    'اصلاح رویه ضمانت‌نامه‌های بانکی سنگین برای مناقصات شرکت‌های نوپا',
                    'تعریف استاندارد واحد برای تدوین محیط آزمون تنظیم‌گری (Sandbox)',
                ],
            ],
        ];

        $insert = $this->db->prepare(
            'INSERT IGNORE INTO sharaf_presskit_briefs (
                issue_id, background_summary, verified_statistics_json, parliament_hearing_json, controversy_points_json
            ) VALUES (
                :id, :summary, :stats, :hearing, :controversies
            )'
        );
        foreach ($seeds as $iid => $seed) {
            $insert->execute([
                'id' => $iid,
                'summary' => $seed['summary'],
                'stats' => json_encode($seed['stats'], JSON_UNESCAPED_UNICODE),
                'hearing' => json_encode($seed['hearing'], JSON_UNESCAPED_UNICODE),
                'controversies' => json_encode($seed['controversies'], JSON_UNESCAPED_UNICODE),
            ]);
        }

        $this->presskitSchemaEnsured = true;
    }

    public function getFieldBoard(?string $issueId = null, ?string $province = null): array
    {
        $sql = 'SELECT r.*, u.organization AS author_org, u.job_title AS author_title,
                       i.title_fa AS issue_title
                FROM sharaf_records r
                JOIN sharaf_users u ON u.id = r.user_id
                JOIN sharaf_issues i ON i.id = r.issue_id
                WHERE r.kind = "field"
                  AND r.status NOT IN ("draft", "archived")';
        $params = [];

        if ($issueId) {
            $sql .= ' AND r.issue_id = :issue_id';
            $params['issue_id'] = $issueId;
        }

        $sql .= ' ORDER BY r.created_at DESC';

        $stmt = $this->db->prepare($sql);
        $stmt->execute($params);
        $rows = $stmt->fetchAll(PDO::FETCH_ASSOC);

        $reports = [];
        $provincesCount = [];
        $availableProvinces = [];

        foreach ($rows as $row) {
            $fields = json_decode($row['fields_data'] ?? '{}', true) ?: [];
            $rowProvince = trim((string) (
                $fields['location_province']
                ?? $fields['province']
                ?? $fields['location']
                ?? $fields['area']
                ?? ''
            ));
            if ($rowProvince === '') {
                $rowProvince = 'نامشخص';
            }

            if ($rowProvince !== 'نامشخص') {
                $availableProvinces[$rowProvince] = true;
            }

            if ($province !== null && $province !== '' && $rowProvince !== $province) {
                continue;
            }

            $provincesCount[$rowProvince] = ($provincesCount[$rowProvince] ?? 0) + 1;

            $observations = trim((string) (
                $fields['observations']
                ?? $fields['summary']
                ?? $fields['description']
                ?? ''
            ));
            $communityImpact = trim((string) (
                $fields['community_impact']
                ?? $fields['suggestion']
                ?? ''
            ));
            $evidence = trim((string) ($fields['evidence'] ?? ''));

            $reports[] = [
                'id' => $row['id'],
                'issue_id' => $row['issue_id'],
                'issue_title' => $row['issue_title'],
                'title' => $row['title'],
                'province' => $rowProvince,
                'location' => (string) ($fields['location'] ?? $rowProvince),
                'observations' => $observations,
                'community_impact' => $communityImpact,
                'evidence' => $evidence,
                'status' => $row['status'],
                'attachment_url' => $fields['attachment_url'] ?? null,
                'attachment_name' => $fields['attachment_name'] ?? null,
                'safe_anon_verified' => true,
                // PII protection: display only organization or civic observer title
                'reporting_entity' => !empty($row['author_org']) ? $row['author_org'] : 'تشکل دیده‌بان محلی',
                'created_at' => $row['created_at'],
            ];
        }

        return [
            'total_reports' => count($reports),
            'provinces_represented' => count($provincesCount),
            'available_provinces' => array_keys($availableProvinces),
            'reports' => $reports,
        ];
    }

    public function submitFieldReport(array $user, array $data): array
    {
        $userId = (int) $user['id'];
        $issueId = trim((string) ($data['issue_id'] ?? 'water'));
        if ($issueId === '' || !$this->issueModel->findById($issueId)) {
            $firstIssue = $this->db->query(
                'SELECT id FROM sharaf_issues WHERE is_active = 1 ORDER BY sort_order ASC, created_at ASC LIMIT 1'
            )->fetchColumn();
            $issueId = is_string($firstIssue) && $firstIssue !== '' ? $firstIssue : $issueId;
        }
        $province = trim((string) (
            $data['location_province']
            ?? $data['province']
            ?? $data['location']
            ?? ''
        ));
        $location = trim((string) ($data['location'] ?? $province));
        $observations = trim((string) (
            $data['observations']
            ?? $data['description']
            ?? $data['summary']
            ?? ''
        ));
        $title = trim((string) ($data['title'] ?? ''));
        if ($title === '' && $location !== '' && $location !== $province) {
            $title = mb_substr($location, 0, 80);
        }
        if ($title === '' && $observations !== '') {
            $title = mb_substr($observations, 0, 60);
        }
        $communityImpact = trim((string) (
            $data['community_impact']
            ?? $data['suggestion']
            ?? ''
        ));
        $safeAssertion = (bool) (
            $data['safe']
            ?? $data['is_anonymous']
            ?? $data['safe_anon_check']
            ?? false
        );

        if (!$safeAssertion) {
            throw new InvalidArgumentException("تأیید گیت عدم افشای هویت اشخاص و رعایت حریم خصوصی الزامی است.");
        }

        if ($title === '' || $province === '' || $observations === '') {
            throw new InvalidArgumentException("عنوان، استان و شرح مشاهدات میدانی الزامی است.");
        }

        if (!$this->issueModel->findById($issueId)) {
            throw new InvalidArgumentException("مسئله راهبردی انتخاب‌شده یافت نشد.");
        }

        $fields = [
            'location_province' => $province,
            'location' => $location !== '' ? $location : $province,
            'observations' => $observations,
            'summary' => $observations,
            'community_impact' => $communityImpact,
            'suggestion' => $communityImpact,
            'safe_anon_check' => true,
        ];
        if (!empty($data['tags']) && is_array($data['tags'])) {
            $fields['tags'] = array_values(array_map('strval', $data['tags']));
        }

        $recordId = $this->recordModel->createRecord(
            $userId,
            $issueId,
            'field',
            $title,
            $fields,
            'group_only'
        );

        // Award points and badge
        $this->userModel->addImpactPoints($userId, 15);
        $this->userModel->awardBadge($userId, 'transparency_watch');

        return [
            'success' => true,
            'message' => 'گزارش میدانی شما با موفقیت ثبت شد و در تابلوی شواهد مدنی قرار گرفت.',
            'record_id' => $recordId,
            'version' => 1,
            'status' => 'submitted',
        ];
    }

    public function getPresskit(string $issueId): array
    {
        $this->ensurePresskitSchema();

        $issue = $this->issueModel->findById($issueId);
        if (!$issue) {
            throw new RuntimeException("مسئله راهبردی مورد نظر یافت نشد.");
        }

        $briefStmt = $this->db->prepare(
            'SELECT * FROM sharaf_presskit_briefs WHERE issue_id = :id LIMIT 1'
        );
        $briefStmt->execute(['id' => $issueId]);
        $brief = $briefStmt->fetch(PDO::FETCH_ASSOC) ?: [];

        $stats = json_decode((string) ($brief['verified_statistics_json'] ?? '[]'), true);
        if (!is_array($stats)) {
            $stats = [];
        }
        $hearing = json_decode((string) ($brief['parliament_hearing_json'] ?? 'null'), true);
        if (!is_array($hearing) || empty($hearing)) {
            $hearing = null;
        }
        $controversies = json_decode((string) ($brief['controversy_points_json'] ?? '[]'), true);
        if (!is_array($controversies)) {
            $controversies = [];
        }

        // Compute live DB metrics for this issue so even newly created Admin issues reflect real network state
        $metricsStmt = $this->db->prepare(
            'SELECT
                (SELECT COUNT(*) FROM sharaf_records r WHERE r.issue_id = :i1 AND r.status NOT IN ("draft", "archived")) AS total_records,
                (SELECT COUNT(*) FROM sharaf_records r WHERE r.issue_id = :i2 AND r.status IN ("approved", "packet_ready")) AS approved_records,
                (SELECT COUNT(*) FROM sharaf_collaborations c WHERE c.issue_id = :i3 AND c.join_status = "accepted") AS collaborators_count'
        );
        $metricsStmt->execute(['i1' => $issueId, 'i2' => $issueId, 'i3' => $issueId]);
        $metrics = $metricsStmt->fetch(PDO::FETCH_ASSOC) ?: [];
        $totalRecords = (int) ($metrics['total_records'] ?? 0);
        $approvedRecords = (int) ($metrics['approved_records'] ?? 0);
        $collaboratorsCount = (int) ($metrics['collaborators_count'] ?? 0);

        $pktStmt = $this->db->prepare(
            'SELECT id, packet_ref, title_fa, status, mp_question_text
             FROM sharaf_parliament_packets
             WHERE issue_id = :id
             ORDER BY updated_at DESC LIMIT 1'
        );
        $pktStmt->execute(['id' => $issueId]);
        $activePacket = $pktStmt->fetch(PDO::FETCH_ASSOC) ?: null;

        if (empty($stats)) {
            $stats = [
                ['label' => 'مشارکت‌های تخصصی ثبت‌شده', 'value' => "{$totalRecords} گزارش"],
                ['label' => 'پیشنهادهای تأییدشده کارگروه', 'value' => "{$approvedRecords} پیشنهاد"],
                ['label' => 'همکاران فعال کارگروه', 'value' => "{$collaboratorsCount} متخصص"],
                ['label' => 'وضعیت بسته سیاستی مجلس', 'value' => $activePacket ? (string) $activePacket['packet_ref'] : 'در حال تدوین'],
            ];
        }

        $backgroundSummary = trim((string) ($brief['background_summary'] ?? ''));
        if ($backgroundSummary === '') {
            $backgroundSummary = "بسته سیاستی رسانه‌ای تهیه شده توسط دبیرخانه شبکه راهبردی فرهیختگان مجلس شورای اسلامی پیرامون چالش‌های کلان {$issue['title_fa']}.";
        }

        return [
            'issue' => [
                'id' => $issue['id'],
                'title' => $issue['title_fa'],
                'title_fa' => $issue['title_fa'],
                'subtitle' => $issue['subtitle_fa'],
                'commission_name' => $issue['commission_name'],
                'description' => $issue['description_fa'],
            ],
            'background_summary' => $backgroundSummary,
            'verified_statistics' => $stats,
            'parliament_hearing' => $hearing,
            'key_controversy_points' => $controversies,
            'network_summary' => [
                'total_records' => $totalRecords,
                'approved_records' => $approvedRecords,
                'collaborators_count' => $collaboratorsCount,
                'active_packet' => $activePacket,
            ],
            'downloadable_digest_url' => "/api/sharaf/parliament/digest/{$issueId}.pdf",
        ];
    }

    public function submitJournalisticInquiry(array $user, array $data): array
    {
        $userId = (int) $user['id'];
        $issueId = trim((string) ($data['issue_id'] ?? 'water'));
        if ($issueId === '' || !$this->issueModel->findById($issueId)) {
            $firstIssue = $this->db->query(
                'SELECT id FROM sharaf_issues WHERE is_active = 1 ORDER BY sort_order ASC, created_at ASC LIMIT 1'
            )->fetchColumn();
            $issueId = is_string($firstIssue) && $firstIssue !== '' ? $firstIssue : $issueId;
        }
        if (!$this->issueModel->findById($issueId)) {
            throw new InvalidArgumentException("مسئله راهبردی انتخاب‌شده یافت نشد.");
        }

        $rawQuestions = trim((string) ($data['questions'] ?? ''));
        $evidenceSummary = trim((string) ($data['evidence_summary'] ?? $rawQuestions));
        $title = trim((string) ($data['title'] ?? ''));
        if ($title === '' && $evidenceSummary !== '') {
            $title = 'استعلام رسانه‌ای: ' . mb_substr($evidenceSummary, 0, 50);
        }
        $pressAngle = trim((string) ($data['press_angle'] ?? ''));
        if ($pressAngle === '' && $evidenceSummary !== '') {
            $pressAngle = mb_substr($evidenceSummary, 0, 120);
        }
        $targetCommission = trim((string) (
            $data['target_commission']
            ?? $data['target_ministry']
            ?? ''
        ));

        if ($title === '' || $evidenceSummary === '') {
            throw new InvalidArgumentException("عنوان مصاحبه، زاویه پرسش رسانه‌ای و خلاصه شواهد الزامی است.");
        }

        $fields = [
            'press_angle' => $pressAngle,
            'target_commission' => $targetCommission !== '' ? $targetCommission : 'کمیسیون تخصصی مجلس',
            'evidence_summary' => $evidenceSummary,
            'summary' => $evidenceSummary,
            'source' => $pressAngle,
        ];

        $recordId = $this->recordModel->createRecord(
            $userId,
            $issueId,
            'question',
            $title,
            $fields,
            'group_only'
        );

        $this->userModel->addImpactPoints($userId, 10);

        return [
            'success' => true,
            'message' => 'پرسش‌های رسانه‌ای شما با موفقیت ثبت شد و به دفتر کمیسیون مربوطه ارسال گردید.',
            'record_id' => $recordId,
            'version' => 1,
            'status' => 'submitted',
        ];
    }

    public function generateDigestPdfBinary(string $issueId): string
    {
        $presskit = $this->getPresskit($issueId);
        $issue = $presskit['issue'];
        $title = (string) ($issue['title'] ?? 'بسته سیاستی');
        $commission = (string) ($issue['commission_name'] ?? 'کمیسیون تخصصی مجلس شورای اسلامی');
        $summary = (string) ($presskit['background_summary'] ?? '');
        $stats = $presskit['verified_statistics'] ?? [];
        $hearing = $presskit['parliament_hearing'] ?? null;
        $controversies = $presskit['key_controversy_points'] ?? [];

        // Check for system TCPDF
        $tcpdfPaths = [
            '/usr/share/php/tcpdf/tcpdf.php',
            dirname(__DIR__) . '/vendor/tecnickcom/tcpdf/tcpdf.php',
            dirname(__DIR__) . '/utils/tcpdf/tcpdf.php',
        ];
        foreach ($tcpdfPaths as $path) {
            if (file_exists($path)) {
                require_once $path;
                break;
            }
        }

        if (class_exists('\\TCPDF')) {
            $pdf = new \TCPDF('P', 'mm', 'A4', true, 'UTF-8', false);
            $pdf->SetCreator('سامانه پارلینک شرف');
            $pdf->SetAuthor('دبیرخانه شبکه راهبردی فرهیختگان');
            $pdf->SetTitle('بسته سیاستی: ' . $title);
            $pdf->setRTL(true);
            $pdf->SetMargins(15, 15, 15);
            $pdf->SetAutoPageBreak(true, 15);
            $pdf->AddPage();

            $html = '<div style="text-align:center; font-size:16pt; font-weight:bold; color:#1a365d;">جمهوری اسلامی ایران - مجلس شورای اسلامی</div>';
            $html .= '<div style="text-align:center; font-size:12pt; color:#4a5568; margin-top:4px;">دبیرخانه شبکه راهبردی فرهیختگان (شرف)</div>';
            $html .= '<div style="text-align:center; font-size:14pt; font-weight:bold; color:#2b6cb0; margin-top:10px;">بسته سیاستی و خلاصه اجرایی: ' . htmlspecialchars($title) . '</div>';
            $html .= '<div style="text-align:right; font-size:10pt; color:#2d3748; margin-top:8px;"><strong>کمیسیون مرجع:</strong> ' . htmlspecialchars($commission) . '</div>';
            $html .= '<div style="text-align:right; font-size:10pt; color:#2d3748; margin-top:4px;"><strong>کد رهگیری سند:</strong> PARLINK-SHARAF-' . strtoupper($issueId) . '-' . date('Ymd') . '</div>';
            $html .= '<hr style="color:#cbd5e0; margin-top:10px; margin-bottom:12px;" />';

            $html .= '<div style="font-size:11pt; font-weight:bold; color:#2c5282;">۱. مقدمه و تشریح مسئله</div>';
            $html .= '<p style="font-size:10pt; line-height:1.6; text-align:justify;">' . htmlspecialchars($summary) . '</p>';

            if (!empty($stats)) {
                $html .= '<div style="font-size:11pt; font-weight:bold; color:#2c5282; margin-top:10px;">۲. شاخص‌ها و آمار رسمی صحت‌سنجی‌شده</div>';
                $html .= '<table border="1" cellpadding="5" cellspacing="0" style="border-collapse:collapse; width:100%; font-size:9.5pt; margin-top:5px;">';
                $html .= '<tr style="background-color:#edf2f7; font-weight:bold;"><th>ردیف</th><th>عنوان شاخص آماری</th><th>مقدار / وضعیت</th></tr>';
                foreach ($stats as $idx => $st) {
                    $rowNum = $idx + 1;
                    $html .= '<tr><td width="10%" align="center">' . $rowNum . '</td><td width="60%">' . htmlspecialchars((string) $st['label']) . '</td><td width="30%" align="center" style="font-weight:bold; color:#2b6cb0;">' . htmlspecialchars((string) $st['value']) . '</td></tr>';
                }
                $html .= '</table>';
            }

            if ($hearing) {
                $html .= '<div style="font-size:11pt; font-weight:bold; color:#2c5282; margin-top:12px;">۳. برنامه استماع و ارزیابی در کمیسیون</div>';
                $html .= '<p style="font-size:10pt;"><strong>تاریخ جلسه استماع:</strong> ' . htmlspecialchars((string) ($hearing['session_date'] ?? '')) . '<br/>';
                $html .= '<strong>محور جلسه:</strong> ' . htmlspecialchars((string) ($hearing['topic'] ?? '')) . '<br/>';
                $html .= '<strong>مدعوین و مطلعین:</strong> ' . htmlspecialchars((string) ($hearing['invited'] ?? '')) . '</p>';
            }

            if (!empty($controversies)) {
                $html .= '<div style="font-size:11pt; font-weight:bold; color:#2c5282; margin-top:10px;">۴. نقاط چالش و تصمیم‌گیری سیاستی</div><ul style="font-size:9.5pt;">';
                foreach ($controversies as $cp) {
                    $html .= '<li>' . htmlspecialchars((string) $cp) . '</li>';
                }
                $html .= '</ul>';
            }

            $html .= '<div style="margin-top:25px; border-top:1px dashed #a0aec0; padding-top:10px; font-size:9pt; color:#718096; text-align:center;">این سند به صورت رسمی توسط شبکه راهبردی فرهیختگان (پارلینک شرف) صادر شده و جهت بررسی به هیئت‌رئیسه کمیسیون مجلس ارائه می‌گردد.</div>';

            $pdf->writeHTML($html, true, false, true, false, '');
            return $pdf->Output('digest.pdf', 'S');
        }

        return $this->buildFallbackPdfStream($title, $commission, $issueId, $summary);
    }

    private function buildFallbackPdfStream(string $title, string $commission, string $issueId, string $summary): string
    {
        $text = "PARLINK SHARAF - POLICY DIGEST\n";
        $text .= "Issue: " . $issueId . "\n";
        $text .= "Commission: " . $commission . "\n";
        $text .= "Date: " . date('Y-m-d H:i:s') . "\n\n";
        $text .= "Summary:\n" . substr($summary, 0, 300) . "\n\n";
        $text .= "Status: Verified Official Parliamentary Legislative Digest\n";

        $escaped = str_replace(['\\', '(', ')'], ['\\\\', '\\(', '\\)'], $text);
        $lines = explode("\n", $escaped);
        $streamContent = "BT\n/F1 12 Tf\n50 750 Td\n18 TL\n";
        foreach ($lines as $line) {
            $streamContent .= "(" . $line . ") '\n";
        }
        $streamContent .= "ET\n";

        $objects = [];
        $objects[1] = "<< /Type /Catalog /Pages 2 0 R >>";
        $objects[2] = "<< /Type /Pages /Kids [3 0 R] /Count 1 >>";
        $objects[3] = "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Contents 4 0 R /Resources << /Font << /F1 5 0 R >> >> >>";
        $objects[4] = "<< /Length " . strlen($streamContent) . " >>\nstream\n" . $streamContent . "endstream";
        $objects[5] = "<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>";

        $pdf = "%PDF-1.4\n";
        $offsets = [0];
        $currentOffset = strlen($pdf);

        for ($i = 1; $i <= 5; $i++) {
            $offsets[$i] = $currentOffset;
            $objStr = "{$i} 0 obj\n" . $objects[$i] . "\nendobj\n";
            $pdf .= $objStr;
            $currentOffset += strlen($objStr);
        }

        $xrefOffset = $currentOffset;
        $pdf .= "xref\n0 6\n0000000000 65535 f \n";
        for ($i = 1; $i <= 5; $i++) {
            $pdf .= sprintf("%010d 00000 n \n", $offsets[$i]);
        }
        $pdf .= "trailer\n<< /Size 6 /Root 1 0 R >>\nstartxref\n{$xrefOffset}\n%%EOF";

        return $pdf;
    }

    public function handleFileUpload(array $file, array $config = []): array
    {
        $err = $file['error'] ?? UPLOAD_ERR_NO_FILE;
        if ($err !== UPLOAD_ERR_OK) {
            throw new InvalidArgumentException("خطا در بارگذاری فایل (کد خطا: {$err})");
        }

        $maxSize = 20 * 1024 * 1024; // 20 MB
        if (($file['size'] ?? 0) > $maxSize) {
            throw new InvalidArgumentException("حجم فایل نباید بیش از ۲۰ مگابایت باشد.");
        }

        $originalName = (string) ($file['name'] ?? 'file');
        $ext = strtolower(pathinfo($originalName, PATHINFO_EXTENSION));
        $allowed = ['pdf', 'doc', 'docx', 'xls', 'xlsx', 'png', 'jpg', 'jpeg', 'webp'];
        if (!in_array($ext, $allowed, true)) {
            throw new InvalidArgumentException("فرمت فایل غیرمجاز است. فرمت‌های مجاز: " . implode(', ', $allowed));
        }

        $uploadDir = dirname(__DIR__) . '/uploads/sharaf';
        if (!is_dir($uploadDir) && !mkdir($uploadDir, 0775, true) && !is_dir($uploadDir)) {
            throw new RuntimeException("امکان ایجاد مسیر ذخیره‌سازی فایل وجود ندارد.");
        }

        $uniqueName = 'sharaf_' . date('Ymd_His') . '_' . bin2hex(random_bytes(4)) . '.' . $ext;
        $targetPath = $uploadDir . '/' . $uniqueName;

        $moved = @move_uploaded_file($file['tmp_name'], $targetPath);
        if (!$moved) {
            $moved = @rename($file['tmp_name'], $targetPath) || @copy($file['tmp_name'], $targetPath);
        }

        if (!$moved) {
            throw new RuntimeException("خطا در ذخیره فیزیکی فایل بر روی سرور.");
        }

        $baseUrl = rtrim((string) ($config['public']['base_url'] ?? 'https://parlinkapp.ir/parlink_backend'), '/');
        $publicUrl = $baseUrl . '/uploads/sharaf/' . $uniqueName;

        return [
            'success' => true,
            'message' => 'فایل با موفقیت در مخزن اسناد ذخیره شد.',
            'url' => $publicUrl,
            'file_name' => $originalName,
            'stored_name' => $uniqueName,
            'size' => (int) ($file['size'] ?? 0),
            'extension' => $ext,
        ];
    }
}
