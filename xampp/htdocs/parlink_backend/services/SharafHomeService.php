<?php

declare(strict_types=1);

namespace Parlink\Services;

use PDO;
use Parlink\Models\SharafCollaboration;
use Parlink\Models\SharafRecord;
use Parlink\Models\SharafUser;

/**
 * سرویس تجمیعی صفحه خانه شرف (ادامه کار، مأموریت‌های مسیر، رویدادها و تکمیل نمایه).
 */
final class SharafHomeService
{
    private readonly SharafUser $userModel;
    private readonly SharafRecord $recordModel;
    private readonly SharafCollaboration $collabModel;
    private readonly SharafInvitationService $invitationService;
    private readonly SharafGamificationService $gamificationService;

    private bool $eventsSchemaEnsured = false;

    public function __construct(private readonly PDO $db)
    {
        $this->userModel = new SharafUser($this->db);
        $this->recordModel = new SharafRecord($this->db);
        $this->collabModel = new SharafCollaboration($this->db);
        $this->invitationService = new SharafInvitationService($this->db);
        $this->gamificationService = new SharafGamificationService($this->db);
    }

    public function ensureEventsSchema(): void
    {
        if ($this->eventsSchemaEnsured) {
            return;
        }

        $this->db->exec(
            'CREATE TABLE IF NOT EXISTS `sharaf_events` (
                `id` INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
                `issue_id` VARCHAR(64) NULL,
                `target_role_id` VARCHAR(32) NULL,
                `badge_label_fa` VARCHAR(120) NOT NULL,
                `title_fa` VARCHAR(255) NOT NULL,
                `summary_fa` TEXT NULL,
                `schedule_label_fa` VARCHAR(160) NOT NULL,
                `location_fa` VARCHAR(160) NULL,
                `sort_order` INT NOT NULL DEFAULT 0,
                `is_active` TINYINT(1) NOT NULL DEFAULT 1,
                `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci'
        );

        $seeds = [
            [
                'id' => 1,
                'issue_id' => 'water',
                'target_role_id' => null,
                'badge_label_fa' => 'جلسه استماع کمیسیون کشاورزی',
                'title_fa' => 'بررسی راهکارهای احیای آبخوان‌ها و بازچرخانی پساب',
                'summary_fa' => 'جمع‌بندی یافته‌های پژوهشی، گزارش‌های میدانی و طرح‌های بازچرخانی برای دستور کار کمیسیون تخصصی مجلس.',
                'schedule_label_fa' => 'سه‌شنبه‌ها · ساعت ۱۸:۰۰',
                'location_fa' => 'دبیرخانه شبکه و سالن جلسات کمیسیون',
                'sort_order' => 10,
            ],
            [
                'id' => 2,
                'issue_id' => 'water',
                'target_role_id' => 'academia',
                'badge_label_fa' => 'نشست تخصصی دانشگاهیان',
                'title_fa' => 'از شواهد علمی تا پیشنهاد اجرایی در حکمرانی آب',
                'summary_fa' => 'بررسی مقالات سیاستی و ساختاردهی خلاصه‌های اجرایی پژوهشگران برای بسته سیاستی کمیسیون.',
                'schedule_label_fa' => 'سه‌شنبه‌ها · ساعت ۱۸:۳۰',
                'location_fa' => 'نشست تخصصی برخط شبکه شرف',
                'sort_order' => 11,
            ],
            [
                'id' => 3,
                'issue_id' => 'energy',
                'target_role_id' => 'expert',
                'badge_label_fa' => 'اتاق تجربه خبرگان',
                'title_fa' => 'کجا هماهنگی اجرایی در کاهش ناترازی متوقف می‌شود؟',
                'summary_fa' => 'مرور موانع مقرراتی صنایع و نیروگاه‌های تجدیدپذیر با خبرگان و مدیران اجرایی.',
                'schedule_label_fa' => 'چهارشنبه‌ها · ساعت ۱۷:۰۰',
                'location_fa' => 'کارگروه تخصصی انرژی مجلس',
                'sort_order' => 12,
            ],
            [
                'id' => 4,
                'issue_id' => 'innovation',
                'target_role_id' => 'innovation',
                'badge_label_fa' => 'جلسه ارزیابی اجرای آزمایشی',
                'title_fa' => 'یک آزمایش کوچک با نتیجه قابل‌سنجش در دستگاه‌های اجرایی',
                'summary_fa' => 'بررسی پرونده‌های سندباکس و تسهیل قرارداد نخستین محصول شرکت‌های دانش‌بنیان.',
                'schedule_label_fa' => 'پنج‌شنبه‌ها · ساعت ۱۶:۰۰',
                'location_fa' => 'میز نوآوری و فناوری قوه مقننه',
                'sort_order' => 13,
            ],
            [
                'id' => 5,
                'issue_id' => 'access',
                'target_role_id' => 'ngo',
                'badge_label_fa' => 'نشست تشکل‌ها و کنشگران',
                'title_fa' => 'از مشاهده محلی تا گزارش مشترک دسترس‌پذیری شهری',
                'summary_fa' => 'جمع‌بندی گزارش‌های میدانی معابر و حمل‌ونقل فراگیر با تشکل‌های مردمی سراسر کشور.',
                'schedule_label_fa' => 'دوشنبه‌ها · ساعت ۱۷:۳۰',
                'location_fa' => 'کارگروه اجتماعی و شهری',
                'sort_order' => 14,
            ],
            [
                'id' => 6,
                'issue_id' => 'water',
                'target_role_id' => 'media',
                'badge_label_fa' => 'اتاق خبر و رسانه شرف',
                'title_fa' => 'بررسی ادعا و تعیین خلأ اطلاعاتی پرونده‌های اولویت‌دار',
                'summary_fa' => 'ارائه آخرین آمار استنادی بسته مطبوعاتی و پاسخ به استعلام‌های رسانه‌ای خبرنگاران.',
                'schedule_label_fa' => 'یک‌شنبه‌ها · ساعت ۱۶:۳۰',
                'location_fa' => 'بخش رسانه دبیرخانه شرف',
                'sort_order' => 15,
            ],
            [
                'id' => 7,
                'issue_id' => 'water',
                'target_role_id' => 'student',
                'badge_label_fa' => 'کارگاه تمرینی پژوهشگران جوان',
                'title_fa' => 'مقایسه دو راهکار بر پایه شواهد و پرسشگری علمی',
                'summary_fa' => 'تمرین ساختاردهی گزارش کوتاه و دریافت بازخورد از راهنمایان علمی کارگروه.',
                'schedule_label_fa' => 'پنج‌شنبه‌ها · ساعت ۱۸:۰۰',
                'location_fa' => 'میز کار آموزشی شبکه شرف',
                'sort_order' => 16,
            ],
            [
                'id' => 8,
                'issue_id' => 'water',
                'target_role_id' => 'mp_office',
                'badge_label_fa' => 'جلسه بررسی بسته‌های صحن و کمیسیون',
                'title_fa' => 'بررسی طرح مدیریت منابع آب و استعلام‌های نظارتی',
                'summary_fa' => 'تطبیق بسته‌های سیاستی تلفیق‌شده کارگروه‌ها با دستور کار و اولویت‌های کمیسیون.',
                'schedule_label_fa' => 'سه‌شنبه‌ها · ساعت ۰۹:۳۰',
                'location_fa' => 'کمیسیون کشاورزی و منابع طبیعی مجلس',
                'sort_order' => 17,
            ],
        ];

        $insert = $this->db->prepare(
            'INSERT IGNORE INTO sharaf_events (
                id, issue_id, target_role_id, badge_label_fa, title_fa, summary_fa, schedule_label_fa, location_fa, sort_order, is_active
            ) VALUES (
                :id, :issue_id, :target_role_id, :badge_label_fa, :title_fa, :summary_fa, :schedule_label_fa, :location_fa, :sort_order, 1
            )'
        );
        foreach ($seeds as $seed) {
            $insert->execute($seed);
        }

        $this->eventsSchemaEnsured = true;
    }

    /**
     * @return list<array<string,mixed>>
     */
    public function getEvents(?array $user = null, ?string $issueId = null, ?string $roleId = null): array
    {
        $this->ensureEventsSchema();

        $sql = 'SELECT e.*, i.title_fa AS issue_title, i.commission_name
                FROM sharaf_events e
                LEFT JOIN sharaf_issues i ON i.id = e.issue_id
                WHERE e.is_active = 1';
        $params = [];

        if ($issueId !== null && $issueId !== '') {
            $sql .= ' AND e.issue_id = :issue_id';
            $params['issue_id'] = $issueId;
        }

        if ($roleId !== null && $roleId !== '') {
            $aliases = $this->roleAliases($roleId);
            $placeholders = [];
            foreach ($aliases as $idx => $r) {
                $k = 'rf' . $idx;
                $placeholders[] = ':' . $k;
                $params[$k] = $r;
            }
            $sql .= ' AND (e.target_role_id IS NULL OR e.target_role_id IN (' . implode(', ', $placeholders) . '))';
        }

        $sql .= ' ORDER BY e.sort_order ASC, e.id ASC';

        $stmt = $this->db->prepare($sql);
        $stmt->execute($params);
        $rows = $stmt->fetchAll(PDO::FETCH_ASSOC) ?: [];

        $effectiveRole = $roleId ?: ((string) ($user['role_id'] ?? ''));
        if ($effectiveRole !== '') {
            $aliases = $this->roleAliases($effectiveRole);
            usort($rows, static function (array $a, array $b) use ($aliases): int {
                $ra = (string) ($a['target_role_id'] ?? '');
                $rb = (string) ($b['target_role_id'] ?? '');
                $sa = $ra !== '' && in_array($ra, $aliases, true) ? 0 : ($ra === '' ? 1 : 2);
                $sb = $rb !== '' && in_array($rb, $aliases, true) ? 0 : ($rb === '' ? 1 : 2);
                if ($sa !== $sb) {
                    return $sa <=> $sb;
                }
                return ((int) ($a['sort_order'] ?? 0)) <=> ((int) ($b['sort_order'] ?? 0));
            });
        }

        return array_values($rows);
    }

    /**
     * @return array<string,mixed>
     */
    public function getHomeOverview(array $user): array
    {
        $userId = (int) ($user['id'] ?? 0);
        $freshUser = $userId > 0 ? ($this->userModel->findById($userId) ?? $user) : $user;

        $profileCompletion = $this->computeProfileCompletion($freshUser);
        $gamification = $this->gamificationService->getStatus($freshUser);
        $records = $userId > 0 ? $this->recordModel->getByUser($userId) : [];
        $invitations = $this->invitationService->getMyInvitations($freshUser);
        $collaborations = $userId > 0 ? $this->collabModel->getUserCollaborations($userId) : [];

        $revisions = [];
        $drafts = [];
        $activeSubmitted = [];
        foreach ($records as $rec) {
            $st = (string) ($rec['status'] ?? '');
            if ($st === 'revise_requested') {
                $revisions[] = $rec;
            } elseif ($st === 'draft') {
                $drafts[] = $rec;
            } elseif ($st !== 'archived') {
                $activeSubmitted[] = $rec;
            }
        }

        $pendingInvitations = array_values(array_filter(
            $invitations,
            static fn (array $inv): bool => ($inv['user_join_status'] ?? 'none') === 'none'
        ));
        $acceptedCollabs = array_values(array_filter(
            $collaborations,
            static fn (array $col): bool => ($col['join_status'] ?? '') === 'accepted'
        ));

        $items = [];
        foreach ($revisions as $rev) {
            $items[] = [
                'item_type' => 'revision',
                'badge_label' => 'نیاز به اصلاح کارگروه',
                'title' => (string) ($rev['title'] ?? ''),
                'subtitle' => ((string) ($rev['issue_title'] ?? '')) . ' · آماده ویرایش و ارسال مجدد',
                'issue_id' => (string) ($rev['issue_id'] ?? ''),
                'issue_title' => (string) ($rev['issue_title'] ?? ''),
                'record' => $rev,
            ];
        }
        foreach ($drafts as $draft) {
            $items[] = [
                'item_type' => 'draft',
                'badge_label' => 'پیش‌نویس ذخیره شده',
                'title' => (string) ($draft['title'] ?? ''),
                'subtitle' => ((string) ($draft['issue_title'] ?? '')) . ' · تکمیل و ارسال نهایی',
                'issue_id' => (string) ($draft['issue_id'] ?? ''),
                'issue_title' => (string) ($draft['issue_title'] ?? ''),
                'record' => $draft,
            ];
        }
        foreach ($pendingInvitations as $inv) {
            $items[] = [
                'item_type' => 'invitation',
                'badge_label' => 'دعوت جدید کارگروه',
                'title' => (string) ($inv['title_fa'] ?? 'دعوت همکاری'),
                'subtitle' => ((string) ($inv['issue_title'] ?? '')) . (!empty($inv['task_description_fa']) ? ' · ' . (string) $inv['task_description_fa'] : ''),
                'issue_id' => (string) ($inv['issue_id'] ?? ''),
                'issue_title' => (string) ($inv['issue_title'] ?? ''),
                'invitation_id' => (int) ($inv['id'] ?? 0),
            ];
        }
        foreach ($acceptedCollabs as $col) {
            $recCnt = (int) ($col['user_records_count'] ?? 0);
            $items[] = [
                'item_type' => 'collaboration',
                'badge_label' => 'کارگروه فعال شما',
                'title' => (string) ($col['issue_title'] ?? ''),
                'subtitle' => $recCnt > 0
                    ? "{$recCnt} مشارکت ثبت‌شده شما در این کارگروه"
                    : 'میز کارگروه فعال است؛ گفت‌وگو و ثبت مشارکت',
                'issue_id' => (string) ($col['issue_id'] ?? ''),
                'issue_title' => (string) ($col['issue_title'] ?? ''),
                'user_records_count' => $recCnt,
            ];
        }
        foreach (array_slice($activeSubmitted, 0, 2) as $rec) {
            $statusLabel = match ((string) ($rec['status'] ?? '')) {
                'approved' => 'تأیید کارگروه',
                'packet_ready' => 'درج‌شده در بسته مجلس',
                'reviewing' => 'در حال داوری',
                default => 'ارسال‌شده برای بررسی',
            };
            $items[] = [
                'item_type' => 'record',
                'badge_label' => $statusLabel,
                'title' => (string) ($rec['title'] ?? ''),
                'subtitle' => ((string) ($rec['issue_title'] ?? '')) . ' · ' . $statusLabel,
                'issue_id' => (string) ($rec['issue_id'] ?? ''),
                'issue_title' => (string) ($rec['issue_title'] ?? ''),
                'record' => $rec,
            ];
        }

        $events = $this->getEvents($freshUser);

        return [
            'user' => [
                'id' => (int) ($freshUser['id'] ?? 0),
                'full_name' => (string) ($freshUser['full_name'] ?? ''),
                'role_id' => (string) ($freshUser['role_id'] ?? 'expert'),
                'organization' => (string) ($freshUser['organization'] ?? ''),
                'job_title' => (string) ($freshUser['job_title'] ?? ''),
                'focus_area' => (string) ($freshUser['focus_area'] ?? ''),
                'impact_score' => (int) ($freshUser['impact_score'] ?? 0),
                'avatar_url' => $freshUser['avatar_url'] ?? null,
                'profile_completion' => $profileCompletion,
            ],
            'gamification' => $gamification,
            'continue_work' => [
                'primary_item' => $items[0] ?? null,
                'items' => array_slice($items, 0, 5),
                'counts' => [
                    'revisions' => count($revisions),
                    'drafts' => count($drafts),
                    'pending_invitations' => count($pendingInvitations),
                    'active_collaborations' => count($acceptedCollabs),
                    'total_records' => count($activeSubmitted) + count($revisions),
                ],
            ],
            'unread_invitations_count' => count($pendingInvitations),
            'events' => $events,
        ];
    }

    private function computeProfileCompletion(array $user): float
    {
        $score = 0.2;
        foreach (['full_name', 'organization', 'job_title', 'focus_area', 'avatar_url'] as $key) {
            if (trim((string) ($user[$key] ?? '')) !== '') {
                $score += 0.16;
            }
        }
        return round(min(1.0, max(0.2, $score)), 2);
    }

    /**
     * @return list<string>
     */
    private function roleAliases(string $roleId): array
    {
        return array_values(array_unique(match ($roleId) {
            'university_prof', 'academia' => ['academia', 'university_prof'],
            'specialist', 'expert' => ['expert', 'specialist'],
            'young_innovator', 'innovation' => ['innovation', 'young_innovator'],
            'civic_lead', 'ngo' => ['ngo', 'civic_lead'],
            'press_rep', 'media' => ['media', 'press_rep'],
            'student', 'school' => ['student', 'school'],
            'mp_rep', 'mp_office' => ['mp_office', 'mp_rep'],
            default => [$roleId],
        }));
    }
}
