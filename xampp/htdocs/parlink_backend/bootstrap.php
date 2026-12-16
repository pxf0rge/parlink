<?php



declare(strict_types=1);



$config = require __DIR__ . '/config/config.php';



$localConfigPath = __DIR__ . '/config/config.local.php';

if (is_file($localConfigPath)) {

    $config = array_replace_recursive($config, require $localConfigPath);

}



$GLOBALS['config'] = $config;

date_default_timezone_set($config['app']['timezone']);



spl_autoload_register(static function (string $class): void {

    $prefix = 'Parlink\\';

    if (!str_starts_with($class, $prefix)) {

        return;

    }

    $relative = str_replace('\\', DIRECTORY_SEPARATOR, substr($class, strlen($prefix)));

    $segments = explode(DIRECTORY_SEPARATOR, $relative);

    $file = array_pop($segments) . '.php';



    // لینوکس به بزرگی/کوچکی حروف حساس است و نام پوشه‌ها یکدست نیست

    // (بعضی CamelCase مثل RepSpace، بعضی کوچک مثل auth)؛ پس هر سگمنت

    // را بدون توجه به حروف بزرگ/کوچک پیدا می‌کنیم.

    $dir = __DIR__;

    foreach ($segments as $segment) {

        $candidate = $dir . DIRECTORY_SEPARATOR . $segment;

        if (is_dir($candidate)) {

            $dir = $candidate;

            continue;

        }

        $listing = @scandir($dir) ?: [];

        $found = null;

        foreach ($listing as $entry) {

            if ($entry !== '.' && $entry !== '..' && strcasecmp($entry, $segment) === 0) {

                $found = $entry;

                break;

            }

        }

        if ($found === null) {

            return;

        }

        $dir .= DIRECTORY_SEPARATOR . $found;

    }



    $path = $dir . DIRECTORY_SEPARATOR . $file;

    if (!is_file($path)) {

        $listing = @scandir($dir) ?: [];

        foreach ($listing as $entry) {

            if (strcasecmp($entry, $file) === 0) {

                $path = $dir . DIRECTORY_SEPARATOR . $entry;

                break;

            }

        }

    }

    if (is_file($path)) {

        require $path;

    }

});



require __DIR__ . '/config/cors.php';

applyCors($config);



use Parlink\Api\Admin\AdminContentController;

use Parlink\Api\Admin\AdminCoreController;

use Parlink\Api\Admin\AdminDashboardController;

use Parlink\Api\Admin\AdminOpsController;

use Parlink\Api\Admin\LawGame\LawGameAdminController;

use Parlink\Api\Auth\AuthController;

use Parlink\Api\Cities\CitiesController;

use Parlink\Api\Health\HealthController;

use Parlink\Api\Home\HomeController;

use Parlink\Api\LawGame\LawGameController;

use Parlink\Api\Laws\LawChatController;

use Parlink\Api\Laws\LawHistoryController;

use Parlink\Api\Laws\LawsController;

use Parlink\Api\Reports\ReportsController;

use Parlink\Api\Media\MediaController;

use Parlink\Api\MediaInterview\MediaInterviewController;

use Parlink\Api\Notifications\NotificationController;

use Parlink\Api\RepPromises\RepPromiseController;

use Parlink\Api\RepVotes\RepVoteStanceController;

use Parlink\Api\OfficeCitizenCases\OfficeCitizenCaseController;

use Parlink\Api\Network\NetworkController;

use Parlink\Api\PeopleDialogue\PeopleDialogueController;

use Parlink\Api\OfficeTraining\OfficeTrainingController;

use Parlink\Api\Points\PointsController;

use Parlink\Api\Profile\ProfileController;

use Parlink\Api\RepSpace\RepSpaceController;

use Parlink\Api\Representatives\RepresentativesController;

use Parlink\Api\ExecutiveAgencies\ExecutiveAgencyController;

use Parlink\Api\ResearchFeedback\ResearchFeedbackController;

use Parlink\Api\Support\SupportController;

use Parlink\Api\Suggestions\SuggestionsController;

use Parlink\Api\ContactRequests\ContactRequestController;

use Parlink\Api\OfficeChat\OfficeChatController;

use Parlink\Api\Meetings\MeetingController;

use Parlink\Api\VirtualSessions\VirtualSessionController;

use Parlink\Api\CityCouncil\CityCouncilController;

use Parlink\Core\Database;

use Parlink\Core\Router;

use Parlink\Middleware\AdminMiddleware;

use Parlink\Middleware\AuthMiddleware;

use Parlink\Models\City;

use Parlink\Models\Village;

use Parlink\Models\CivicUpdate;

use Parlink\Models\FieldNews;

use Parlink\Models\HomeBanner;

use Parlink\Models\HomeQuickAccess;

use Parlink\Models\LawGame;

use Parlink\Models\Law;

use Parlink\Models\LawHistoryCache;

use Parlink\Models\LawSyncRun;

use Parlink\Models\ResearchReport;

use Parlink\Models\ReportSyncRun;

use Parlink\Models\LoanProgram;

use Parlink\Models\MediaInterviewRequest;

use Parlink\Models\OfficeCitizenCase;

use Parlink\Models\RepAppSettings;

use Parlink\Models\RepPromise;

use Parlink\Models\RepVoteStance;

use Parlink\Models\UserNotification;

use Parlink\Models\MediaOrganization;

use Parlink\Models\MediaPost;

use Parlink\Models\NetworkMessage;

use Parlink\Models\NetworkPoll;

use Parlink\Models\NetworkRoom;

use Parlink\Models\OfficeTraining;

use Parlink\Models\OtpVerification;

use Parlink\Models\Province;

use Parlink\Models\RefreshToken;

use Parlink\Models\RegistrationSession;

use Parlink\Models\RepDomain;

use Parlink\Models\RepHotTopic;

use Parlink\Models\RepPost;

use Parlink\Models\Representative;

use Parlink\Models\RepGamification;

use Parlink\Services\RepGamificationService;

use Parlink\Api\Representatives\RepGamificationController;

use Parlink\Models\AiPerformanceReport;

use Parlink\Models\RepNewsMonitor;

use Parlink\Services\AiPerformanceReportService;

use Parlink\Services\RepNewsMonitorService;

use Parlink\Api\Representatives\AiAssistantController;



use Parlink\Models\RepresentativeSyncRun;

use Parlink\Models\Suggestion;

use Parlink\Models\SuggestionSupport;

use Parlink\Models\SupportRequest;

use Parlink\Models\SupportResource;

use Parlink\Models\ContactRequest;

use Parlink\Models\Meeting;

use Parlink\Models\CityCouncil;

use Parlink\Models\OfficeChatMessage;

use Parlink\Models\VirtualSession;

use Parlink\Models\User;

use Parlink\Models\UserFeedPreferences;

use Parlink\Models\UserPoints;

use Parlink\Models\RewardOffer;

use Parlink\Services\AuthService;

use Parlink\Services\GapGptClient;

use Parlink\Services\GoogleIdTokenVerifier;

use Parlink\Services\HomeService;

use Parlink\Services\LawChatService;

use Parlink\Services\AdminContentService;

use Parlink\Services\AdminCoreService;

use Parlink\Services\AdminDashboardService;

use Parlink\Services\AdminAuditService;

use Parlink\Services\AdminSharafContentService;
use Parlink\Services\AdminSharafIssuesService;
use Parlink\Services\AdminSharafMembersService;
use Parlink\Services\AdminSharafNetworkService;
use Parlink\Services\AdminSharafParliamentService;
use Parlink\Services\AdminSharafSchoolService;
use Parlink\Services\AdminSharafService;

use Parlink\Services\LawGameAdminService;

use Parlink\Services\LawGameService;

use Parlink\Services\LawHistoryService;

use Parlink\Services\LawService;

use Parlink\Services\LawTextRewriter;

use Parlink\Services\MajlisLawScraper;

use Parlink\Services\MajlisReportScraper;

use Parlink\Services\ReportTextRewriter;

use Parlink\Services\ResearchReportService;

use Parlink\Services\MajlisRepresentativeScraper;

use Parlink\Services\MediaInterviewService;

use Parlink\Services\NotificationService;

use Parlink\Services\OfficeCitizenCaseService;

use Parlink\Services\RepPromiseService;

use Parlink\Services\RepVoteStanceService;

use Parlink\Services\MediaService;

use Parlink\Services\PeopleDialogueService;

use Parlink\Services\NetworkService;

use Parlink\Services\OfficeTrainingService;

use Parlink\Services\OtpService;

use Parlink\Services\PointsService;

use Parlink\Services\ProfileService;

use Parlink\Services\RepWorkspaceService;

use Parlink\Services\RepresentativeService;

use Parlink\Services\SmsIrService;

use Parlink\Services\SuggestionService;

use Parlink\Services\ExecutiveAgencyService;

use Parlink\Services\ResearchCenterFeedbackService;

use Parlink\Services\SupportService;

use Parlink\Services\ContactRequestService;

use Parlink\Services\MeetingService;

use Parlink\Services\OfficeChatService;

use Parlink\Services\VirtualSessionService;

use Parlink\Services\TokenService;



$db = Database::connection($config);

$users = new User($db);

$cities = new City($db);

$provinces = new Province($db);

$villages = new Village($db);

$otpModel = new OtpVerification($db);

$refreshModel = new RefreshToken($db);

$registrationSessions = new RegistrationSession($db);

$otpService = new OtpService($config, $otpModel, new SmsIrService($config));

$tokenService = new TokenService($config, $users, $refreshModel);

$googleVerifier = new GoogleIdTokenVerifier($config['google']['client_ids'] ?? []);

$authService = new AuthService(

    $config,

    $users,

    $cities,

    $otpService,

    $tokenService,

    $registrationSessions,

    $googleVerifier,

    $db

);

$lawGameModel = new LawGame($db);

$userPointsModel = new UserPoints($db);

$rewardOfferModel = new RewardOffer($db);

$pointsService = new PointsService($userPointsModel, $rewardOfferModel, $lawGameModel);

$feedPreferencesModel = new UserFeedPreferences($db);

$homeService = new HomeService(

    $users,

    new HomeQuickAccess($db),

    new HomeBanner($db),

    new CivicUpdate($db),

    $feedPreferencesModel,

    $pointsService,

);

$profileService = new ProfileService($config, $users, $cities, $pointsService, $feedPreferencesModel);

$lawModel = new Law($db);

$lawTextRewriter = new LawTextRewriter($config, new GapGptClient($config));

$lawService = new LawService(

    $config,

    $lawModel,

    new MajlisLawScraper($config, $lawModel, new LawSyncRun($db), $lawTextRewriter),

);

$researchReportModel = new ResearchReport($db);

$reportSyncRunModel = new ReportSyncRun($db);

$reportTextRewriter = new ReportTextRewriter($config, new GapGptClient($config));

$researchReportScraper = new MajlisReportScraper($config, $researchReportModel, $reportSyncRunModel, $reportTextRewriter);

$researchReportService = new ResearchReportService($config, $researchReportModel, $researchReportScraper);

$reportsController = new ReportsController($config, $researchReportService);



$networkService = new NetworkService(

    $config,

    $users,

    $provinces,

    new NetworkRoom($db),

    new NetworkMessage($db),

    new NetworkPoll($db),

    new Suggestion($db),

);

// اعلان‌ها — قبل از سرویس‌هایی که به آن وابسته‌اند ساخته می‌شود

$userDeviceTokens = new \Parlink\Models\UserDeviceToken($db);
$pushNotificationService = new \Parlink\Services\PushNotificationService($userDeviceTokens, $config);

$notificationService = new NotificationService(
    new UserNotification($db),
    new RepAppSettings($db),
    $db,
    $pushNotificationService,
);



$suggestionService = new SuggestionService(

    $users,

    new Suggestion($db),

    $networkService,

    new SuggestionSupport($db),

    $pointsService,

    $cities,

    $notificationService,

    $config,

);

$peopleDialogueService = new PeopleDialogueService($config, $db, $suggestionService);

$mediaService = new MediaService(

    $users,

    new MediaOrganization($db),

    new MediaPost($db),

);

$representativeModel = new Representative($db);

$repGamificationModel = new RepGamification($db);

$repGamificationService = new RepGamificationService($repGamificationModel);

$repGamificationController = new RepGamificationController($repGamificationService);

$aiPerformanceReportModel = new AiPerformanceReport($db);

$repNewsMonitorModel = new RepNewsMonitor($db);

$aiPerformanceReportService = new AiPerformanceReportService($config, $aiPerformanceReportModel, new GapGptClient($config));

$repNewsMonitorService = new RepNewsMonitorService($config, $repNewsMonitorModel, new GapGptClient($config));

$aiAssistantController = new AiAssistantController($aiPerformanceReportService, $repNewsMonitorService);

$representativeService = new RepresentativeService(

    $config,

    $representativeModel,

    new MajlisRepresentativeScraper($config, $representativeModel, new RepresentativeSyncRun($db)),

    $db,

);

$lawGameService = new LawGameService($lawGameModel, $pointsService);

$lawGameAdminService = new LawGameAdminService($lawGameModel, $db);

$adminDashboardService = new AdminDashboardService($db);

$adminCoreService = new AdminCoreService($db, $networkService, $config, $pointsService);

$adminContentService = new AdminContentService($db, $config, $lawService, $notificationService);

$adminAuditService = new AdminAuditService($db);

$adminSharafService = new AdminSharafService($db);

$adminSharafIssuesService = new AdminSharafIssuesService($db);

$adminSharafNetworkService = new AdminSharafNetworkService($db);

$adminSharafMembersService = new AdminSharafMembersService($db);

$adminSharafParliamentService = new AdminSharafParliamentService($db);

$adminSharafSchoolService = new AdminSharafSchoolService($db);

$adminSharafContentService = new AdminSharafContentService($db);



// فضای کار نمایندگان (صفحه عمومی + فضای همکاران + موضوعات پرتکرار + حوزه)

$repDomainModel = new RepDomain($db);

$repWorkspaceService = new RepWorkspaceService(

    new RepPost($db),

    new RepHotTopic($db),

    $repDomainModel,

    new ResearchReport($db),

    new FieldNews($db),

    $db,

    $config,

    $notificationService,

    $config,

);



// منابع حمایتی (اسکان/وام) + درخواست‌های مردمی

$executiveAgencyService = new ExecutiveAgencyService($db);

$researchFeedbackService = new ResearchCenterFeedbackService($db);



$supportService = new SupportService(

    new SupportResource($db),

    new SupportRequest($db),

    new LoanProgram($db),

    $db,

    $notificationService,

    $config,

);



$contactRequestService = new ContactRequestService(new ContactRequest($db), $db, $notificationService, $config);

$officeChatService = new OfficeChatService(new OfficeChatMessage($db), $db, $notificationService);

$meetingService = new MeetingService(new Meeting($db), $notificationService);



// جلسات مجازی یک‌به‌چند (نماینده ↔ مردم حوزه) — مدیا روی LiveKit، منطق این‌جا.

$virtualSessionService = new VirtualSessionService(

    $config,

    new VirtualSession($db),

    $users,

    $notificationService,

    $config,

);



// مصاحبه رسانه‌ها با نماینده — انتشار به‌عنوان پست رسانه

$mediaInterviewService = new MediaInterviewService(

    new MediaInterviewRequest($db),

    new MediaOrganization($db),

    new MediaPost($db),

    $db,

    $notificationService,

    $networkService,

);



// پرونده‌های درخواست مردمی دفتر

$officeCitizenCaseService = new OfficeCitizenCaseService(

    new OfficeCitizenCase($db),

    $db,

    $notificationService,

    $config,

);



$repPromiseService = new RepPromiseService(new RepPromise($db), $db);

$repVoteStanceService = new RepVoteStanceService(new RepVoteStance($db), $db);



// آموزش مسئولان دفتر

$officeTrainingService = new OfficeTrainingService(new OfficeTraining($db));



// سرگذشت قوانین با هوش مصنوعی

$lawHistoryService = new LawHistoryService(

    $lawModel,

    new LawHistoryCache($db),

    new GapGptClient($config),

    $config,

);



// چت‌بات قوانین با هوش مصنوعی

$lawChatService = new LawChatService($config, $lawModel, new GapGptClient($config));



$cityCouncilModel = new CityCouncil($db);



return [
    'db' => $db,

    'config' => $config,

    'router' => new Router(),

    'auth' => new AuthController($authService),

    'cities' => new CitiesController($cities, $provinces, $villages),

    'home' => new HomeController($homeService),

    'profile' => new ProfileController($profileService),

    'laws' => new LawsController($config, $lawService),

    'reports' => $reportsController,

    'reportService' => $researchReportService,

    'researchReportModel' => $researchReportModel,

    'reportTextRewriter' => $reportTextRewriter,

    'researchReportScraper' => $researchReportScraper,

    'network' => new NetworkController($networkService),

    'peopleDialogue' => new PeopleDialogueController($peopleDialogueService),

    'suggestions' => new SuggestionsController($suggestionService),

    'points' => new PointsController($pointsService),

    'media' => new MediaController($mediaService),

        'repGamification' => $repGamificationController,

    'aiAssistant' => $aiAssistantController,

    'aiReportService' => $aiPerformanceReportService,

    'repNewsService' => $repNewsMonitorService,

    'repGamificationService' => $repGamificationService,

    'representatives' => new RepresentativesController($config, $representativeService),

    'lawGame' => new LawGameController($lawGameService),

    'lawGameAdmin' => new LawGameAdminController($lawGameAdminService, $adminAuditService),

    'adminDashboard' => new AdminDashboardController($adminDashboardService, $users),

    'adminCore' => new AdminCoreController($adminCoreService, $adminAuditService),

    'adminContent' => new AdminContentController($adminContentService, $adminAuditService),

    'adminOps' => new AdminOpsController($adminAuditService),

    'adminSharaf' => new \Parlink\Api\Admin\AdminSharafController($adminSharafService, $adminAuditService, $adminSharafIssuesService, $adminSharafNetworkService, $adminSharafMembersService, $adminSharafParliamentService, $adminSharafSchoolService, $adminSharafContentService),

    'repSpace' => new RepSpaceController($repWorkspaceService),

    'support' => new SupportController($supportService),

    'contactRequests' => new ContactRequestController($contactRequestService),

    'officeChat' => new OfficeChatController($officeChatService),

    'meetings' => new MeetingController($meetingService),

    'meetingService' => $meetingService,

    'virtualSessions' => new VirtualSessionController($virtualSessionService, $config),
    'virtualSessionService' => $virtualSessionService,

    'cityCouncil' => new CityCouncilController($cityCouncilModel, $config),

    'executiveAgencies' => new ExecutiveAgencyController($executiveAgencyService),

    'researchFeedback' => new ResearchFeedbackController($researchFeedbackService),

    'mediaInterview' => new MediaInterviewController($mediaInterviewService),

    'officeCitizenCases' => new OfficeCitizenCaseController($officeCitizenCaseService),

    'notifications' => new NotificationController($notificationService, $userDeviceTokens),
    'pushNotificationService' => $pushNotificationService,
    'userDeviceTokens' => $userDeviceTokens,

    'repPromises' => new RepPromiseController($repPromiseService),

    'repVotes' => new RepVoteStanceController($repVoteStanceService),

    'officeTraining' => new OfficeTrainingController($officeTrainingService),
    'officeTrainingService' => $officeTrainingService,

    'lawHistory' => new LawHistoryController($config, $lawModel, new LawHistoryCache($db), new GapGptClient($config)),

    'lawChat' => new LawChatController($lawChatService),

    'lawService' => $lawService,

    'lawTextRewriter' => $lawTextRewriter,

    'lawModel' => $lawModel,

    'representativeService' => $representativeService,

    'health' => new HealthController(),

    'authMiddleware' => new AuthMiddleware($tokenService),

    'adminMiddleware' => new AdminMiddleware($tokenService, $adminAuditService),

    'mediaService' => $mediaService,

    'sharafAuth' => new \Parlink\Api\Sharaf\SharafAuthController($db, $config),
    'sharafAuthMiddleware' => new \Parlink\Middleware\SharafAuthMiddleware($db, $config),
    'sharafIssues' => new \Parlink\Api\Sharaf\SharafIssuesController($db, $config, new \Parlink\Middleware\SharafAuthMiddleware($db, $config)),
    'sharafInvitations' => new \Parlink\Api\Sharaf\SharafInvitationsController($db, $config),
    'sharafRecords' => new \Parlink\Api\Sharaf\SharafRecordsController($db, $config),
    'sharafReviews' => new \Parlink\Api\Sharaf\SharafReviewsController($db, $config),
    'sharafEducation' => new \Parlink\Api\Sharaf\SharafEducationController($db, $config),
    'sharafCivicMedia' => new \Parlink\Api\Sharaf\SharafCivicMediaController($db, $config),
    'sharafProfile' => new \Parlink\Api\Sharaf\SharafProfileController($db, $config, new \Parlink\Middleware\SharafAuthMiddleware($db, $config)),
    'sharafGamification' => new \Parlink\Api\Sharaf\SharafGamificationController($db, $config),
    'sharafAi' => new \Parlink\Api\Sharaf\SharafAiController($db, $config),
    'sharafParliament' => new \Parlink\Api\Sharaf\SharafParliamentController($db, $config),
    'sharafWorkspace' => new \Parlink\Api\Sharaf\SharafWorkspaceController($db, new \Parlink\Middleware\SharafAuthMiddleware($db, $config)),
    'sharafHome' => new \Parlink\Api\Sharaf\SharafHomeController($db, new \Parlink\Middleware\SharafAuthMiddleware($db, $config)),
    'sharafWorkgroups' => new \Parlink\Api\Sharaf\SharafWorkgroupsController($db, $config, new \Parlink\Middleware\SharafAuthMiddleware($db, $config)),
];

