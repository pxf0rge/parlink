<?php

declare(strict_types=1);

namespace Parlink\Services;

use Parlink\Models\CivicUpdate;
use Parlink\Models\HomeBanner;
use Parlink\Models\HomeQuickAccess;
use Parlink\Models\User;
use Parlink\Models\UserFeedPreferences;
use Parlink\Services\ProfileCompletion;
use RuntimeException;

final class HomeService
{
    public function __construct(
        private readonly User $users,
        private readonly HomeQuickAccess $quickAccess,
        private readonly HomeBanner $banners,
        private readonly CivicUpdate $civicUpdates,
        private readonly UserFeedPreferences $feedPreferences,
        private readonly ?PointsService $points = null,
    ) {
    }

    public function getHome(int $userId): array
    {
        $user = $this->users->findById($userId);
        if ($user === null) {
            throw new RuntimeException('USER_NOT_FOUND');
        }

        $profile = $this->users->toPublic($user);
        $completion = $this->profileCompletion($user);
        $preferences = $this->feedPreferences->getOrCreate($userId);

        $cityId = $user['city_id'] !== null ? (int) $user['city_id'] : null;
        $district = $user['electoral_district'] !== null ? (string) $user['electoral_district'] : null;

        $interestTopicKeys = $this->feedPreferences->getInterestTopics($userId);
        $availableTopics = $this->feedPreferences->listActiveCivicTopics();
        if ($availableTopics === []) {
            $availableTopics = ProfileService::CIVIC_TOPICS;
        }
        $topicsMap = [];
        foreach ($availableTopics as $t) {
            $topicsMap[$t['key']] = $t['label'];
        }
        $selectedTopics = [];
        foreach ($interestTopicKeys as $k) {
            if (isset($topicsMap[$k])) {
                $selectedTopics[] = ['key' => $k, 'label' => $topicsMap[$k]];
            }
        }

        $updates = $this->filterUpdatesByPreferences(
            $this->civicUpdates->forUser($cityId, $district),
            $preferences
        );

        $mergedUpdates = $this->enrichAndPrioritizeUpdates($updates, $interestTopicKeys, $topicsMap);

        $pointsPayload = [
            'balance' => 0,
            'badgeCount' => 0,
        ];
        if ($this->points !== null) {
            try {
                $p = $this->points->balance($userId, true);
                $pointsPayload = [
                    'balance' => (int) $p['balance'],
                    'lifetimeEarned' => (int) $p['lifetimeEarned'],
                    'lifetimeSpent' => (int) $p['lifetimeSpent'],
                    'badgeCount' => (int) $p['badgeCount'],
                ];
            } catch (\Throwable) {
            }
        }

        return [
            'profile' => array_merge($profile, [
                'profileCompletionPercentage' => $completion['percentage'],
                'missingProfileFields' => $completion['missingFields'],
                'showProfileCompletionCard' => $completion['percentage'] < 100,
            ]),
            'points' => $pointsPayload,
            'selectedTopics' => $selectedTopics,
            'banners' => $this->banners->active(),
            'quickAccess' => $this->quickAccess->allActive(),
            'civicUpdates' => array_map(fn (array $u) => $this->formatUpdate($u, $interestTopicKeys, $topicsMap), $mergedUpdates),
            'feedPreferences' => $preferences,
            'lawGameTeaser' => [
                'title' => 'قانون روز',
                'description' => 'هر روز یک قانون جدید یاد بگیرید و امتیاز کسب کنید.',
                'ctaText' => 'شروع بازی',
                'route' => 'law_game',
                'available' => true,
            ],
        ];
    }

    public function getPreferences(int $userId): array
    {
        return ['preferences' => $this->feedPreferences->getOrCreate($userId)];
    }

    public function updatePreferences(int $userId, array $input): array
    {
        return [
            'preferences' => $this->feedPreferences->update($userId, [
                'showSessions' => filter_var($input['showSessions'] ?? true, FILTER_VALIDATE_BOOLEAN),
                'showLaws' => filter_var($input['showLaws'] ?? true, FILTER_VALIDATE_BOOLEAN),
                'showRepActivity' => filter_var($input['showRepActivity'] ?? true, FILTER_VALIDATE_BOOLEAN),
                'showHotSuggestions' => filter_var($input['showHotSuggestions'] ?? true, FILTER_VALIDATE_BOOLEAN),
            ]),
        ];
    }

    /** @return array{percentage:int,missingFields:list<string>} */
    private function profileCompletion(array $user): array
    {
        $result = ProfileCompletion::evaluate($user);
        return [
            'percentage' => $result['percentage'],
            'missingFields' => $result['missingFields'],
        ];
    }

    private function filterUpdatesByPreferences(array $updates, array $preferences): array
    {
        $typeMap = [
            'session' => 'showSessions',
            'law' => 'showLaws',
            'rep_activity' => 'showRepActivity',
            'hot_suggestion' => 'showHotSuggestions',
        ];

        return array_values(array_filter($updates, static function (array $update) use ($preferences, $typeMap): bool {
            $type = (string) ($update['updateType'] ?? '');
            $prefKey = $typeMap[$type] ?? null;
            if ($prefKey === null) {
                return true;
            }
            return (bool) ($preferences[$prefKey] ?? true);
        }));
    }

    private const TOPIC_TEMPLATES = [
        'housing' => [
            'type' => 'law',
            'title' => 'تسهیلات نوسازی بافت فرسوده و مسکن جوانان',
            'description' => 'تصویب وام حمایتی ودیعه و ساخت مسکن با نرخ ترجیحی در کمیسیون عمران مجلس.',
            'actionText' => 'پیگیری مسکن',
        ],
        'education' => [
            'type' => 'session',
            'title' => 'تجهیز مدارس مناطق کم‌برخوردار و کتابخانه‌ها',
            'description' => 'اختصاص ردیف بودجه ویژه برای نوسازی مدارس فرسوده و تأمین امکانات آموزشی هوشمند.',
            'actionText' => 'پیگیری آموزش',
        ],
        'health' => [
            'type' => 'law',
            'title' => 'گسترش پوشش بیمه تکمیلی و داروهای خاص',
            'description' => 'تصویب بسته حمایتی جدید وزارت بهداشت و نظارت مجلس بر توزیع عادلانه خدمات درمان.',
            'actionText' => 'مشاهده مصوبه سلامت',
        ],
        'roads' => [
            'type' => 'rep_activity',
            'title' => 'بهسازی ناوگان حمل‌ونقل عمومی و معابر شهری',
            'description' => 'پیگیری خرید اتوبوس‌های نوساز شهری و ایمن‌سازی نقاط حادثه‌خیز جاده‌ای توسط نماینده.',
            'actionText' => 'پیگیری حمل‌ونقل',
        ],
        'jobs' => [
            'type' => 'law',
            'title' => 'تسهیل صدور مجوزهای کسب‌وکار و اشتغال جوانان',
            'description' => 'رفع موانع اداری و اعطای تسهیلات خوداشتغالی به فارغ‌التحصیلان و کارآفرینان.',
            'actionText' => 'مشاهده طرح اشتغال',
        ],
        'agriculture' => [
            'type' => 'hot_suggestion',
            'title' => 'خرید تضمینی محصولات کشاورزی و نهاده‌های دامی',
            'description' => 'پرداخت به‌موقع مطالبات گندم‌کاران و توسعه الگوی کشت متناسب با اقلیم منطقه.',
            'actionText' => 'پیگیری بخش کشاورزی',
        ],
        'environment' => [
            'type' => 'rep_activity',
            'title' => 'مهار کانون‌های گردوغبار و حفاظت از فضای سبز',
            'description' => 'پیگیری اجرای قانون هوای پاک و برخورد با واحدهای صنعتی آلاینده زیست‌محیطی.',
            'actionText' => 'مشاهده اقدامات زیست‌محیطی',
        ],
        'water' => [
            'type' => 'session',
            'title' => 'مدیریت بحران آب و توسعه نیروگاه‌های پاک',
            'description' => 'بررسی راهکارهای مهار تنش آبی و حمایت از نصب سامانه‌های خورشیدی در مناطق روستایی.',
            'actionText' => 'مشاهده اقدامات انرژی',
        ],
        'culture' => [
            'type' => 'session',
            'title' => 'حمایت از برنامه‌های فرهنگی، هنری و اماکن تاریخی',
            'description' => 'توسعه سالن‌های نمایش و تخصیص اعتبارات به مراکز فرهنگی بومی استان.',
            'actionText' => 'مشاهده طرح فرهنگی',
        ],
        'sports' => [
            'type' => 'hot_suggestion',
            'title' => 'توسعه سالن‌های ورزشی محلات و استعدادهای جوان',
            'description' => 'مناسب‌سازی فضاهای ورزشی همگانی و حمایت از قهرمانان و تیم‌های استانی.',
            'actionText' => 'پیگیری طرح ورزشی',
        ],
        'security' => [
            'type' => 'rep_activity',
            'title' => 'پایش هوشمند شهری و امنیت محلات',
            'description' => 'افزایش گشت‌های انتظامی و نصب دوربین‌های نظارتی در نقاط حساس شهری.',
            'actionText' => 'مشاهده گزارش انتظامی',
        ],
        'economy' => [
            'type' => 'session',
            'title' => 'ثبات بازار، مهار تورم و نظارت بر کالاهای اساسی',
            'description' => 'جلسه ویژه کمیسیون اقتصادی مجلس پیرامون نظام توزیع کالابرگ و تنظیم بازار.',
            'actionText' => 'مشاهده گزارش اقتصادی',
        ],
        'welfare' => [
            'type' => 'law',
            'title' => 'افزایش مستمری مددجویان و حمایت از توان‌یابان',
            'description' => 'اجرای مرحله جدید قانون حمایت از حقوق معلولان و مناسب‌سازی معابر شهری.',
            'actionText' => 'مشاهده طرح حمایتی',
        ],
        'urban' => [
            'type' => 'session',
            'title' => 'ساماندهی خدمات شهری، آسفالت و مدیریت پسماند',
            'description' => 'طرح جامع بهسازی معابر و توسعه ایستگاه‌های تفکیک زباله با نظارت شورای شهر.',
            'actionText' => 'مشاهده خدمات شهری',
        ],
    ];

    private const TOPIC_KEYWORDS = [
        'housing' => ['مسکن', 'خانه', 'اجاره', 'ودیعه', 'ساختمان', 'بافت فرسوده', 'شهرسازی'],
        'education' => ['آموزش', 'مدرسه', 'دانش‌آموز', 'معلم', 'دانشگاه', 'کتابخانه'],
        'health' => ['سلامت', 'بهداشت', 'درمان', 'بیمارستان', 'پزشک', 'دارو', 'بیمه'],
        'roads' => ['حمل‌ونقل', 'راه', 'جاده', 'ترافیک', 'اتوبوس', 'معابر', 'آسفالت'],
        'jobs' => ['اشتغال', 'کارآفرینی', 'بیکاری', 'کسب‌وکار', 'صنعت', 'استخدام'],
        'agriculture' => ['کشاورزی', 'گندم', 'کشت', 'دامداری', 'روستا', 'محصولات'],
        'environment' => ['محیط زیست', 'آلودگی', 'هوا', 'پسماند', 'فضای سبز'],
        'water' => ['آب', 'انرژی', 'برق', 'خشکسالی', 'سد', 'فاضلاب'],
        'culture' => ['فرهنگ', 'هنر', 'سینما', 'تئاتر', 'میراث', 'کتاب'],
        'sports' => ['ورزش', 'جوانان', 'باشگاه', 'ورزشگاه', 'مسابقات'],
        'security' => ['امنیت', 'انتظامی', 'پلیس', 'قضایی', 'دادگاه'],
        'economy' => ['اقتصاد', 'معیشت', 'تورم', 'ارز', 'گرانی', 'یارانه', 'بودجه'],
        'welfare' => ['حمایت اجتماعی', 'بهزیستی', 'امداد', 'معلولان', 'مستمری'],
        'urban' => ['خدمات شهری', 'شهرداری', 'زیباسازی', 'نظافت', 'پارک', 'بوستان'],
    ];

    private function enrichAndPrioritizeUpdates(array $dbUpdates, array $interestTopicKeys, array $topicsMap): array
    {
        $result = [];

        // ابتدا اخبار اختصاصی بر اساس موضوعات منتخب کاربر
        $syntheticId = 9000;
        foreach ($interestTopicKeys as $key) {
            if (isset(self::TOPIC_TEMPLATES[$key])) {
                $tpl = self::TOPIC_TEMPLATES[$key];
                $result[] = [
                    'id' => ++$syntheticId,
                    'updateType' => $tpl['type'],
                    'title' => $tpl['title'],
                    'description' => $tpl['description'],
                    'actionText' => $tpl['actionText'],
                    'source' => 'app',
                    'externalUrl' => null,
                    'publishedAt' => date('Y-m-d H:i:s', time() - (count($result) * 3600)),
                    'cityId' => null,
                    'electoralDistrict' => null,
                    'topicKey' => $key,
                    'topicLabel' => $topicsMap[$key] ?? $key,
                    'isTopicMatch' => true,
                ];
            }
        }

        // بررسی و برچسب‌گذاری اخبار دیتابیس با تگ ثبت‌شده یا کلیدواژه‌ها
        foreach ($dbUpdates as $item) {
            $explicitKey = isset($item['topicKey']) && trim((string) $item['topicKey']) !== ''
                ? trim((string) $item['topicKey'])
                : null;
            $detectedTopic = $explicitKey ?? $this->detectTopic($item['title'] ?? '', $item['description'] ?? '');
            $isMatch = $detectedTopic !== null && in_array($detectedTopic, $interestTopicKeys, true);
            $item['topicKey'] = $detectedTopic;
            $item['topicLabel'] = $detectedTopic !== null ? ($topicsMap[$detectedTopic] ?? null) : null;
            $item['isTopicMatch'] = $isMatch;
            $result[] = $item;
        }

        // مرتب‌سازی: مواردی که با علایق کاربر تطبیق دارند در صدر قرار می‌گیرند
        usort($result, static function (array $a, array $b): int {
            $matchA = !empty($a['isTopicMatch']) ? 1 : 0;
            $matchB = !empty($b['isTopicMatch']) ? 1 : 0;
            if ($matchA !== $matchB) {
                return $matchB <=> $matchA;
            }
            return strcmp((string) ($b['publishedAt'] ?? ''), (string) ($a['publishedAt'] ?? ''));
        });

        return $result;
    }

    private function detectTopic(string $title, string $description): ?string
    {
        $text = $title . ' ' . $description;
        foreach (self::TOPIC_KEYWORDS as $topicKey => $keywords) {
            foreach ($keywords as $kw) {
                if (mb_stripos($text, $kw) !== false) {
                    return $topicKey;
                }
            }
        }
        return null;
    }

    private function formatUpdate(array $update, array $interestTopicKeys = [], array $topicsMap = []): array
    {
        $publishedAt = (string) ($update['publishedAt'] ?? '');
        $topicKey = $update['topicKey'] ?? null;
        $topicLabel = $update['topicLabel'] ?? ($topicKey !== null ? ($topicsMap[$topicKey] ?? null) : null);
        $isTopicMatch = !empty($update['isTopicMatch']) || ($topicKey !== null && in_array($topicKey, $interestTopicKeys, true));

        return [
            'id' => (int) $update['id'],
            'type' => (string) $update['updateType'],
            'title' => (string) $update['title'],
            'description' => (string) $update['description'],
            'actionText' => (string) $update['actionText'],
            'source' => (string) $update['source'],
            'externalUrl' => $update['externalUrl'] ?? null,
            'timeLabel' => $this->relativeTimeLabel($publishedAt),
            'publishedAt' => $publishedAt,
            'isLocal' => !empty($update['cityId']) || !empty($update['electoralDistrict']),
            'topicKey' => $topicKey,
            'topicLabel' => $topicLabel,
            'isTopicMatch' => $isTopicMatch,
        ];
    }

    private function relativeTimeLabel(string $publishedAt): string
    {
        if ($publishedAt === '') {
            return '';
        }
        $timestamp = strtotime($publishedAt);
        if ($timestamp === false) {
            return '';
        }
        $diff = time() - $timestamp;
        if ($diff < 3600) {
            return 'اکنون';
        }
        if ($diff < 86400) {
            $hours = max(1, (int) floor($diff / 3600));
            return $hours . ' ساعت پیش';
        }
        if ($diff < 172800) {
            return 'دیروز';
        }
        $days = (int) floor($diff / 86400);
        return $days . ' روز پیش';
    }
}
