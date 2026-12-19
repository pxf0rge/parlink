<?php



declare(strict_types=1);



$app = require __DIR__ . '/bootstrap.php';



/** @var \Parlink\Core\Router $router */

$router = $app['router'];

/** @var \Parlink\Api\Auth\AuthController $auth */

$auth = $app['auth'];

/** @var \Parlink\Api\Cities\CitiesController $cities */

$cities = $app['cities'];

/** @var \Parlink\Api\Home\HomeController $home */

$home = $app['home'];

/** @var \Parlink\Api\Profile\ProfileController $profile */

$profile = $app['profile'];

/** @var \Parlink\Api\Laws\LawsController $laws */

$laws = $app['laws'];

/** @var \Parlink\Api\Reports\ReportsController $reports */

$reports = $app['reports'];



/** @var \Parlink\Api\Network\NetworkController $network */

$network = $app['network'];

/** @var \Parlink\Api\PeopleDialogue\PeopleDialogueController $peopleDialogue */

$peopleDialogue = $app['peopleDialogue'];

/** @var \Parlink\Api\Suggestions\SuggestionsController $suggestions */

$suggestions = $app['suggestions'];

/** @var \Parlink\Api\Points\PointsController $points */

$points = $app['points'];

/** @var \Parlink\Api\Media\MediaController $media */

$media = $app['media'];

/** @var \Parlink\Api\Representatives\RepresentativesController $representatives */

$representatives = $app['representatives'];

/** @var \Parlink\Api\Representatives\RepGamificationController $repGamification */

$repGamification = $app['repGamification'];

/** @var \Parlink\Api\Representatives\AiAssistantController $aiAssistant */

$aiAssistant = $app['aiAssistant'];



/** @var \Parlink\Api\LawGame\LawGameController $lawGame */

$lawGame = $app['lawGame'];

/** @var \Parlink\Api\Admin\LawGame\LawGameAdminController $lawGameAdmin */

$lawGameAdmin = $app['lawGameAdmin'];

/** @var \Parlink\Api\Admin\AdminDashboardController $adminDashboard */

$adminDashboard = $app['adminDashboard'];

/** @var \Parlink\Api\Admin\AdminCoreController $adminCore */

$adminCore = $app['adminCore'];

/** @var \Parlink\Api\Admin\AdminContentController $adminContent */

$adminContent = $app['adminContent'];

/** @var \Parlink\Api\Admin\AdminOpsController $adminOps */

$adminOps = $app['adminOps'];

/** @var \Parlink\Api\Health\HealthController $health */

$health = $app['health'];

/** @var \Parlink\Api\RepSpace\RepSpaceController $repSpace */

$repSpace = $app['repSpace'];

/** @var \Parlink\Api\RepVotes\RepVoteStanceController $repVotes */

$repVotes = $app['repVotes'];

/** @var \Parlink\Api\Support\SupportController $support */

$support = $app['support'];

/** @var \Parlink\Api\ContactRequests\ContactRequestController $contactRequests */

$contactRequests = $app['contactRequests'];

/** @var \Parlink\Api\OfficeChat\OfficeChatController $officeChat */

$officeChat = $app['officeChat'];

/** @var \Parlink\Api\Meetings\MeetingController $meetings */

$meetings = $app['meetings'];

/** @var \Parlink\Api\CityCouncil\CityCouncilController $cityCouncil */

$cityCouncil = $app['cityCouncil'];

/** @var \Parlink\Api\ExecutiveAgencies\ExecutiveAgencyController $executiveAgencies */

$executiveAgencies = $app['executiveAgencies'];

/** @var \Parlink\Api\ResearchFeedback\ResearchFeedbackController $researchFeedback */

$researchFeedback = $app['researchFeedback'];

/** @var \Parlink\Api\MediaInterview\MediaInterviewController $mediaInterview */

$mediaInterview = $app['mediaInterview'];

/** @var \Parlink\Api\OfficeCitizenCases\OfficeCitizenCaseController $officeCitizenCases */

$officeCitizenCases = $app['officeCitizenCases'];

/** @var \Parlink\Api\Notifications\NotificationController $notifications */

$notifications = $app['notifications'];

/** @var \Parlink\Api\RepPromises\RepPromiseController $repPromises */

$repPromises = $app['repPromises'];

/** @var \Parlink\Api\OfficeTraining\OfficeTrainingController $officeTraining */

$officeTraining = $app['officeTraining'];

/** @var \Parlink\Api\Laws\LawHistoryController $lawHistory */

$lawHistory = $app['lawHistory'];

/** @var \Parlink\Api\Laws\LawChatController $lawChat */

$lawChat = $app['lawChat'];

/** @var \Parlink\Api\VirtualSessions\VirtualSessionController $virtualSessions */

$virtualSessions = $app['virtualSessions'];

/** @var \Parlink\Middleware\AuthMiddleware $authMiddleware */

$authMiddleware = $app['authMiddleware'];

/** @var \Parlink\Middleware\AdminMiddleware $adminMiddleware */

$adminMiddleware = $app['adminMiddleware'];



$router->get('/api/health', static fn () => $health->check());

$router->get('/api/server-time', static function () {

    $now = new DateTimeImmutable('now', new DateTimeZone('Asia/Tehran'));

    \Parlink\Core\Response::json([

        'status' => 'success',

        'data' => [

            'iso' => $now->format(\DateTimeInterface::ATOM),

            'date' => $now->format('Y-m-d'),

            'time' => $now->format('H:i:s'),

            'timestamp' => $now->getTimestamp(),

            'timezone' => 'Asia/Tehran',

        ],

    ]);

});

$router->get('/api/provinces', static fn () => $cities->listProvinces());

$router->get('/api/cities', static fn () => $cities->list());

$router->get('/api/villages', static fn () => $cities->listVillages());



$router->post('/api/auth/otp/send', static fn () => $auth->sendOtp());

$router->post('/api/auth/otp/verify', static fn () => $auth->verifyOtp());

$router->post('/api/auth/register/complete', static fn () => $auth->completeRegistration());

$router->post('/api/auth/password/login', static fn () => $auth->passwordLogin());

$router->post('/api/auth/admin/login', static fn () => $auth->adminPasswordLogin());

$router->post('/api/auth/password/verify-otp', static fn () => $auth->passwordVerifyOtp());

$router->post('/api/auth/google', static fn () => $auth->google());

$router->post('/api/auth/google/complete', static fn () => $auth->googleComplete());

$router->post('/api/auth/refresh', static fn () => $auth->refresh());

$router->post('/api/auth/logout', static fn () => $auth->logout());

$router->get('/api/auth/me', static fn () => $authMiddleware->handle(static fn (array $user) => $auth->me($user)));

$router->post('/api/auth/phone/send', static fn () => $authMiddleware->handle(static fn (array $user) => $auth->sendLinkPhone($user)));

$router->post('/api/auth/phone/verify', static fn () => $authMiddleware->handle(static fn (array $user) => $auth->verifyLinkPhone($user)));

$router->post('/api/auth/phone/change/send', static fn () => $authMiddleware->handle(static fn (array $user) => $auth->sendChangePhone($user)));

$router->post('/api/auth/phone/change/verify', static fn () => $authMiddleware->handle(static fn (array $user) => $auth->verifyChangePhone($user)));

$router->post('/api/auth/password/change', static fn () => $authMiddleware->handle(static fn (array $user) => $auth->changePassword($user)));

$router->delete('/api/account', static fn () => $authMiddleware->handle(static fn (array $user) => $auth->deleteAccount($user)));

$router->delete('/api/auth/account', static fn () => $authMiddleware->handle(static fn (array $user) => $auth->deleteAccount($user)));



$router->get('/api/home', static fn () => $authMiddleware->handle(static fn (array $user) => $home->index($user)));

$router->get('/api/home/preferences', static fn () => $authMiddleware->handle(static fn (array $user) => $home->preferences($user)));

$router->patch('/api/home/preferences', static fn () => $authMiddleware->handle(static fn (array $user) => $home->updatePreferences($user)));



$router->get('/api/profile', static fn () => $authMiddleware->handle(static fn (array $user) => $profile->show($user)));

$router->put('/api/profile', static fn () => $authMiddleware->handle(static fn (array $user) => $profile->update($user)));

$router->post('/api/profile/avatar', static fn () => $authMiddleware->handle(static fn (array $user) => $profile->uploadAvatar($user)));

$router->get('/api/profile/interests', static fn () => $authMiddleware->handle(static fn (array $user) => $profile->interests($user)));

$router->put('/api/profile/interests', static fn () => $authMiddleware->handle(static fn (array $user) => $profile->updateInterests($user)));

$router->patch('/api/profile/interests', static fn () => $authMiddleware->handle(static fn (array $user) => $profile->updateInterests($user)));



$router->get('/api/laws', static fn () => $authMiddleware->optional(static fn (?array $user) => $laws->index($user)));

// جزئیات قانون — عمومی (فقط‌خواندنی) تا نسخهٔ وب دمو بدون توکن هم کار کند

$router->get('/api/laws/{id}', static fn (array $params) => $laws->show(null, (string) $params['id']));

$router->post('/api/laws/sync', static fn () => $laws->sync());

// «چت‌بات قوانین» — دستیار هوش مصنوعی بانک قوانین (عمومی برای دموی وب)

$router->post('/api/laws/chat', static fn () => $lawChat->ask());



// پایگاه و کرالر گزارش‌های مرکز پژوهش‌های مجلس

$router->get('/api/reports', static fn () => $authMiddleware->optional(static fn (?array $user) => $reports->index($user)));

$router->get('/api/reports/filters', static fn () => $reports->filters(null));

$router->get('/api/reports/{id}', static fn (array $params) => $reports->show(null, (string) $params['id']));

$router->post('/api/reports/sync', static fn () => $reports->sync());

$router->get('/api/reports/analytics/frequency', static fn () => $reports->analytics(null));

$router->get('/api/admin/reports/analytics', static fn () => $adminMiddleware->handle(static fn (array $user) => $reports->analytics($user)));





$router->get('/api/network/room', static fn () => $authMiddleware->handle(static fn (array $user) => $network->room($user)));

$router->get('/api/network/messages', static fn () => $authMiddleware->handle(static fn (array $user) => $network->messages($user)));

$router->post('/api/network/messages', static fn () => $authMiddleware->handle(static fn (array $user) => $network->sendText($user)));

$router->post('/api/network/messages/image', static fn () => $authMiddleware->handle(static fn (array $user) => $network->sendImage($user)));

$router->post('/api/network/messages/poll', static fn () => $authMiddleware->handle(static fn (array $user) => $network->sendPoll($user)));

$router->post('/api/network/messages/{id}/react', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $network->react($user, (string) $params['id'])));

$router->post('/api/network/polls/{id}/vote', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $network->votePoll($user, (string) $params['id'])));



$router->get('/api/rep-network/room', static fn () => $authMiddleware->handle(static fn (array $user) => $network->repRoom($user)));

$router->get('/api/rep-network/messages', static fn () => $authMiddleware->handle(static fn (array $user) => $network->repMessages($user)));

$router->post('/api/rep-network/messages', static fn () => $authMiddleware->handle(static fn (array $user) => $network->repSendText($user)));

$router->post('/api/rep-network/messages/image', static fn () => $authMiddleware->handle(static fn (array $user) => $network->repSendImage($user)));

$router->post('/api/rep-network/messages/poll', static fn () => $authMiddleware->handle(static fn (array $user) => $network->repSendPoll($user)));

$router->post('/api/rep-network/messages/{id}/react', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $network->repReact($user, (string) $params['id'])));

$router->post('/api/rep-network/polls/{id}/vote', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $network->repVotePoll($user, (string) $params['id'])));



// گفتگوی مردم — فید کارت‌محور

$router->get('/api/people-dialogue/topics', static fn () => $authMiddleware->handle(static fn (array $user) => $peopleDialogue->topics($user)));

$router->get('/api/people-dialogue/feed', static fn () => $authMiddleware->handle(static fn (array $user) => $peopleDialogue->feed($user)));

$router->get('/api/people-dialogue/my-activity', static fn () => $authMiddleware->handle(static fn (array $user) => $peopleDialogue->myActivity($user)));

$router->post('/api/people-dialogue/posts', static fn () => $authMiddleware->handle(static fn (array $user) => $peopleDialogue->create($user)));

$router->get('/api/people-dialogue/posts/{id}', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $peopleDialogue->show($user, (string) $params['id'])));

$router->patch('/api/people-dialogue/posts/{id}', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $peopleDialogue->update($user, (string) $params['id'])));

$router->post('/api/people-dialogue/posts/{id}/publish', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $peopleDialogue->publish($user, (string) $params['id'])));

$router->post('/api/people-dialogue/posts/{id}/image', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $peopleDialogue->uploadImage($user, (string) $params['id'])));

$router->post('/api/people-dialogue/posts/{id}/replies', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $peopleDialogue->reply($user, (string) $params['id'])));

$router->post('/api/people-dialogue/posts/{id}/save', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $peopleDialogue->save($user, (string) $params['id'])));

$router->post('/api/people-dialogue/posts/{id}/follow', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $peopleDialogue->followPost($user, (string) $params['id'])));

$router->post('/api/people-dialogue/posts/{id}/report', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $peopleDialogue->report($user, (string) $params['id'])));

$router->post('/api/people-dialogue/posts/{id}/appeal', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $peopleDialogue->appeal($user, (string) $params['id'])));

$router->post('/api/people-dialogue/posts/{id}/convert-to-suggestion', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $peopleDialogue->convertToSuggestion($user, (string) $params['id'])));

$router->post('/api/people-dialogue/topics/{id}/follow', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $peopleDialogue->followTopic($user, (string) $params['id'])));

$router->post('/api/people-dialogue/polls/{id}/vote', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $peopleDialogue->votePoll($user, (string) $params['id'])));

$router->get('/api/admin/people-dialogue/reports', static fn () => $adminMiddleware->handle(static fn (array $user) => $peopleDialogue->adminReports($user)));

$router->post('/api/admin/people-dialogue/posts/{id}/needs-edit', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $peopleDialogue->adminNeedsEdit($user, (string) $params['id'])));



$router->post('/api/suggestions', static fn () => $authMiddleware->handle(static fn (array $user) => $suggestions->create($user)));

$router->post('/api/suggestions/upload', static fn () => $authMiddleware->handle(static fn (array $user) => $suggestions->upload($user)));

// «پیشنهادهای مردمی» — فهرست عمومی برای شهروندان و داشبورد نمایندگان

$router->get('/api/suggestions/popular', static fn () => $suggestions->list());

$router->get('/api/suggestions/mine', static fn () => $authMiddleware->handle(static fn (array $user) => $suggestions->mine($user)));

$router->get('/api/suggestions/supported', static fn () => $authMiddleware->handle(static fn (array $user) => $suggestions->supported($user)));

$router->get('/api/suggestions/saved', static fn () => $authMiddleware->handle(static fn (array $user) => $suggestions->saved($user)));

$router->get('/api/suggestions', static fn () => $authMiddleware->optional(static fn (?array $user) => $suggestions->list($user)));

$router->get('/api/suggestions/{id}', static fn (array $params) => $authMiddleware->optional(static fn (?array $user) => $suggestions->show($user, (string) $params['id'])));

$router->post('/api/suggestions/{id}/support', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $suggestions->support($user, (string) $params['id'])));

$router->delete('/api/suggestions/{id}/support', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $suggestions->unsupport($user, (string) $params['id'])));

$router->post('/api/suggestions/{id}/review', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $suggestions->review($user, (string) $params['id'])));

$router->post('/api/suggestions/{id}/clarify', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $suggestions->clarify($user, (string) $params['id'])));

$router->get('/api/suggestions/{id}/comments', static fn (array $params) => $suggestions->listComments((string) $params['id']));

$router->post('/api/suggestions/{id}/comments', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $suggestions->addComment($user, (string) $params['id'])));

$router->post('/api/suggestions/{id}/save', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $suggestions->save($user, (string) $params['id'])));

$router->delete('/api/suggestions/{id}/save', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $suggestions->unsave($user, (string) $params['id'])));



$router->get('/api/points', static fn () => $authMiddleware->handle(static fn (array $user) => $points->balance($user)));

$router->get('/api/points/ledger', static fn () => $authMiddleware->handle(static fn (array $user) => $points->ledger($user)));

$router->get('/api/rewards', static fn () => $authMiddleware->handle(static fn (array $user) => $points->offers($user)));

$router->post('/api/rewards/{id}/redeem', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $points->redeem($user, (string) $params['id'])));

$router->get('/api/rewards/redemptions', static fn () => $authMiddleware->handle(static fn (array $user) => $points->redemptions($user)));



// بخش رسانه — ثبت‌نام، تأیید (دمو) و محتوای رسانه‌های تأییدشده

$router->get('/api/media', static fn () => $media->list());

$router->get('/api/media/me', static fn () => $authMiddleware->handle(static fn (array $user) => $media->my($user)));

$router->post('/api/media/register', static fn () => $authMiddleware->handle(static fn (array $user) => $media->register($user)));

$router->post('/api/media/posts/{id}/like', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $media->toggleLike($user, (string) $params['id'])));

$router->get('/api/media/{id}', static fn (array $params) => $authMiddleware->optional(static fn (?array $user) => $media->show($user, (string) $params['id'])));

$router->post('/api/media/{id}/posts', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $media->createPost($user, (string) $params['id'])));

$router->post('/api/media/{id}/review', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $media->review($user, (string) $params['id'])));



$router->get('/api/representatives', static fn () => $authMiddleware->optional(static fn (?array $user) => $representatives->index($user)));

$router->get('/api/representatives/on-parlink', static fn () => $authMiddleware->optional(static fn (?array $user) => $representatives->onParlink($user)));

// گیمیفیکیشن، تابلوی امتیازات و فیدبک پایان گفتگو / جلسه

$router->get('/api/representatives/scoreboard', static fn () => $authMiddleware->optional(static fn (?array $user) => $repGamification->scoreboard($user)));

$router->get('/api/representatives/{id}/gamification', static fn (array $params) => $authMiddleware->optional(static fn (?array $user) => $repGamification->profile($user, (string) $params['id'])));

$router->post('/api/representatives/{id}/feedback', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $repGamification->submitFeedback($user, (string) $params['id'])));

$router->post('/api/admin/representatives/scoreboard/recalculate', static fn () => $adminMiddleware->handle(static fn (array $user) => $repGamification->recalculate($user)));



// دستیار هوش مصنوعی و گزارش‌های عملکرد دوره‌ای

$router->post('/api/representatives/{id}/ai-reports/generate', static fn (array $params) => $authMiddleware->optional(static fn (?array $user) => $aiAssistant->generateReport($user, (string) $params['id'])));

$router->get('/api/representatives/{id}/ai-reports', static fn (array $params) => $authMiddleware->optional(static fn (?array $user) => $aiAssistant->listReports($user, (string) $params['id'])));

$router->get('/api/representatives/{id}/ai-reports/{reportId}', static fn (array $params) => $authMiddleware->optional(static fn (?array $user) => $aiAssistant->getReport($user, (string) $params['id'], (string) $params['reportId'])));



// پایش اخبار تخصصی و نشانه‌گذاری اهم موضوعات

$router->get('/api/representatives/{id}/news', static fn (array $params) => $authMiddleware->optional(static fn (?array $user) => $aiAssistant->listNews($user, (string) $params['id'])));

$router->post('/api/representatives/{id}/news/{newsId}/pin', static fn (array $params) => $authMiddleware->optional(static fn (?array $user) => $aiAssistant->togglePinNews($user, (string) $params['id'], (string) $params['newsId'])));

$router->get('/api/representatives/{id}/news/preferences', static fn (array $params) => $authMiddleware->optional(static fn (?array $user) => $aiAssistant->getPreferences($user, (string) $params['id'])));

$router->post('/api/representatives/{id}/news/preferences', static fn (array $params) => $authMiddleware->optional(static fn (?array $user) => $aiAssistant->savePreferences($user, (string) $params['id'])));

$router->post('/api/representatives/{id}/news/ai-digest', static fn (array $params) => $authMiddleware->optional(static fn (?array $user) => $aiAssistant->generateExecutiveDigest($user, (string) $params['id'])));





$router->get('/api/representatives/{id}', static fn (array $params) => $authMiddleware->optional(static fn (?array $user) => $representatives->show($user, (string) $params['id'])));

$router->post('/api/representatives/sync', static fn () => $representatives->sync());



// ---------------------------------------------------------------------------

// فضای کار نمایندگان — صفحه عمومی (شبکه‌ اجتماعی‌طور) + فضای همکاران

// ---------------------------------------------------------------------------

$router->get('/api/rep-space/page', static fn () => $authMiddleware->handle(static fn (array $user) => $repSpace->myPage($user)));

$router->post('/api/rep-space/posts', static fn () => $authMiddleware->handle(static fn (array $user) => $repSpace->createPost($user)));

$router->put('/api/rep-space/posts/{id}', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $repSpace->updatePost($user, (string) $params['id'])));

$router->patch('/api/rep-space/posts/{id}', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $repSpace->updatePost($user, (string) $params['id'])));

$router->post('/api/rep-space/media', static fn () => $authMiddleware->handle(static fn (array $user) => $repSpace->uploadMedia($user)));

$router->delete('/api/rep-space/posts/{id}', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $repSpace->deletePost($user, (string) $params['id'])));

$router->delete('/api/rep-space/comments/{id}', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $repSpace->deleteComment($user, (string) $params['id'])));

$router->post('/api/rep-space/posts/{id}/pin', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $repSpace->pinPost($user, (string) $params['id'])));

$router->get('/api/rep-space/colleagues', static fn () => $authMiddleware->handle(static fn (array $user) => $repSpace->colleaguesFeed($user)));

$router->post('/api/rep-space/posts/{id}/like', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $repSpace->toggleLike($user, (string) $params['id'])));

$router->get('/api/rep-space/hot-topics', static fn () => $authMiddleware->handle(static fn (array $user) => $repSpace->hotTopics($user)));

$router->post('/api/rep-space/hot-topics', static fn () => $authMiddleware->handle(static fn (array $user) => $repSpace->createHotTopic($user)));

$router->post('/api/rep-space/hot-topics/{id}/confirm', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $repSpace->confirmHotTopic($user, (string) $params['id'])));

$router->post('/api/rep-space/hot-topics/{id}/status', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $repSpace->setHotTopicStatus($user, (string) $params['id'])));

$router->get('/api/rep-space/domains', static fn () => $authMiddleware->handle(static fn (array $user) => $repSpace->domains($user)));

$router->get('/api/rep-space/field', static fn () => $authMiddleware->handle(static fn (array $user) => $repSpace->myField($user)));

$router->put('/api/rep-space/field', static fn () => $authMiddleware->handle(static fn (array $user) => $repSpace->setField($user)));



// آرا و مواضع — مدیریت توسط نماینده/دفتر + مشاهده عمومی

$router->get('/api/rep-space/votes-stances', static fn () => $authMiddleware->handle(static fn (array $user) => $repVotes->listMine($user)));

$router->post('/api/rep-space/votes-stances', static fn () => $authMiddleware->handle(static fn (array $user) => $repVotes->create($user)));

$router->put('/api/rep-space/votes-stances/{id}', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $repVotes->update($user, (string) $params['id'])));

$router->delete('/api/rep-space/votes-stances/{id}', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $repVotes->delete($user, (string) $params['id'])));

$router->get('/api/rep-pages/{repUserId}/votes-stances', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $repVotes->listPublic($user, (string) $params['repUserId'])));



// فهرست صفحات عمومی نمایندگان + صفحه هر نماینده — قابل مشاهده برای همه + دنبال‌کردن

$router->get('/api/rep-pages', static fn () => $repSpace->listPages());

$router->get('/api/rep-pages/{repUserId}', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $repSpace->publicPage($user, (string) $params['repUserId'])));

$router->get('/api/rep-pages/{repUserId}/activity-reports', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $repSpace->activityReports($user, (string) $params['repUserId'])));

$router->post('/api/rep-pages/{repUserId}/follow', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $repSpace->toggleFollow($user, (string) $params['repUserId'])));



// مطالب عمومی — جزئیات، لایک، سیو، کامنت، علاقه‌مندی‌ها

$router->get('/api/rep-posts/{id}', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $repSpace->getPost($user, (string) $params['id'])));

$router->post('/api/rep-posts/{id}/like', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $repSpace->toggleLike($user, (string) $params['id'])));

$router->post('/api/rep-posts/{id}/save', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $repSpace->toggleSave($user, (string) $params['id'])));

$router->post('/api/rep-posts/{id}/pin', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $repSpace->pinPost($user, (string) $params['id'])));

$router->post('/api/rep-posts/{id}/remind', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $repSpace->toggleLiveReminder($user, (string) $params['id'])));

$router->post('/api/rep-posts/{id}/followup-subscribe', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $repSpace->toggleFollowupSubscription($user, (string) $params['id'])));

$router->post('/api/rep-posts/{id}/comments', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $repSpace->addComment($user, (string) $params['id'])));

$router->post('/api/rep-posts/comments/{id}/like', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $repSpace->toggleCommentLike($user, (string) $params['id'])));

$router->post('/api/rep-posts/comments/{id}/report', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $repSpace->reportComment($user, (string) $params['id'])));

$router->get('/api/me/favorites', static fn () => $authMiddleware->handle(static fn (array $user) => $repSpace->favorites($user)));



// ---------------------------------------------------------------------------

// منابع حمایتی (اسکان/وام) + درخواست‌های مردمی

// ---------------------------------------------------------------------------

$router->get('/api/support/resources', static fn () => $authMiddleware->handle(static fn (array $user) => $support->resources($user)));

$router->get('/api/support/resources/{id}', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $support->resourceDetail($user, (string) $params['id'])));

// ثبت دستی «مسکن» توسط نماینده/ادمین

$router->post('/api/support/resources', static fn () => $authMiddleware->handle(static fn (array $user) => $support->createResource($user)));

$router->post('/api/support/requests', static fn () => $authMiddleware->handle(static fn (array $user) => $support->createRequest($user)));

$router->get('/api/support/requests', static fn () => $authMiddleware->handle(static fn (array $user) => $support->myRequests($user)));

$router->get('/api/support/rep-requests', static fn () => $authMiddleware->handle(static fn (array $user) => $support->repRequests($user)));

$router->post('/api/support/requests/{id}/review', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $support->reviewRequest($user, (string) $params['id'])));

$router->post('/api/support/loan-check', static fn () => $authMiddleware->handle(static fn (array $user) => $support->loanCheck($user)));

$router->get('/api/support/loan-programs', static fn () => $authMiddleware->handle(static fn (array $user) => $support->loanPrograms($user)));

$router->get('/api/support/credit-profile', static fn () => $authMiddleware->handle(static fn (array $user) => $support->creditProfile($user)));



// ---------------------------------------------------------------------------

// درخواست ارتباط با نماینده + گفتگو با دفتر

// ---------------------------------------------------------------------------

$router->post('/api/contact-requests', static fn () => $authMiddleware->handle(static fn (array $user) => $contactRequests->create($user)));

$router->post('/api/contact-requests/attachments', static fn () => $authMiddleware->handle(static fn (array $user) => $contactRequests->uploadAttachment($user)));

$router->get('/api/contact-requests', static fn () => $authMiddleware->handle(static fn (array $user) => $contactRequests->mine($user)));

$router->get('/api/contact-requests/inbox', static fn () => $authMiddleware->handle(static fn (array $user) => $contactRequests->inbox($user)));

$router->get('/api/contact-requests/{id}', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $contactRequests->show($user, (string) $params['id'])));

$router->post('/api/contact-requests/{id}/review', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $contactRequests->review($user, (string) $params['id'])));



$router->get('/api/office-chats/inbox', static fn () => $authMiddleware->handle(static fn (array $user) => $officeChat->inbox($user)));

$router->get('/api/office-chats/{peerId}/messages', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $officeChat->messages($user, (string) $params['peerId'])));

$router->post('/api/office-chats/{peerId}/messages', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $officeChat->post($user, (string) $params['peerId'])));

$router->post('/api/office-chats/{peerId}/attachment', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $officeChat->uploadAttachment($user, (string) $params['peerId'])));

$router->post('/api/office-chats/{peerId}/read', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $officeChat->read($user, (string) $params['peerId'])));



// ---------------------------------------------------------------------------

// ملاقات‌ها (شهروند ↔ دفتر نماینده) — حضوری، تلفنی، برخط

// ---------------------------------------------------------------------------

$router->post('/api/meetings', static fn () => $authMiddleware->handle(static fn (array $user) => $meetings->create($user)));

$router->get('/api/meetings/mine', static fn () => $authMiddleware->handle(static fn (array $user) => $meetings->mine($user)));

$router->get('/api/meetings/check-pending', static fn () => $authMiddleware->handle(static fn (array $user) => $meetings->checkPending($user)));

$router->get('/api/meetings/{id}', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $meetings->show($user, (string) $params['id'])));

$router->post('/api/meetings/{id}/accept-offer', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $meetings->acceptOffer($user, (string) $params['id'])));

$router->post('/api/meetings/{id}/reschedule', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $meetings->reschedule($user, (string) $params['id'])));

$router->post('/api/meetings/{id}/cancel', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $meetings->cancel($user, (string) $params['id'])));

$router->get('/api/rep/meetings', static fn () => $authMiddleware->handle(static fn (array $user) => $meetings->repList($user)));

$router->post('/api/rep/meetings/{id}/offer', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $meetings->repOffer($user, (string) $params['id'])));

$router->post('/api/rep/meetings/{id}/confirm', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $meetings->repConfirm($user, (string) $params['id'])));



// ---------------------------------------------------------------------------

// دستگاه‌های اجرایی — فهرست، مشخصات تماس، پیام نماینده

// ---------------------------------------------------------------------------

$router->get('/api/executive-agencies', static fn () => $authMiddleware->handle(static fn (array $user) => $executiveAgencies->index($user)));

$router->get('/api/executive-agencies/{id}', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $executiveAgencies->show($user, (string) $params['id'])));

$router->post('/api/executive-agencies/{id}/messages', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $executiveAgencies->postMessage($user, (string) $params['id'])));



// ---------------------------------------------------------------------------

// ارتباط نمایندگان با مرکز پژوهش‌ها (پیشنهاد / انتقاد)

// ---------------------------------------------------------------------------

$router->get('/api/research-feedback/mine', static fn () => $authMiddleware->handle(static fn (array $user) => $researchFeedback->mine($user)));

$router->post('/api/research-feedback', static fn () => $authMiddleware->handle(static fn (array $user) => $researchFeedback->create($user)));

$router->get('/api/admin/research-feedback', static fn () => $adminMiddleware->handle(static fn (array $user) => $researchFeedback->adminList($user)));

$router->patch('/api/admin/research-feedback/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $researchFeedback->adminPatch($user, (string) $params['id'])));



// ---------------------------------------------------------------------------

// مصاحبه رسانه‌ها با نماینده

// ---------------------------------------------------------------------------

$router->post('/api/media-interviews', static fn () => $authMiddleware->handle(static fn (array $user) => $mediaInterview->create($user)));

$router->get('/api/media-interviews/mine', static fn () => $authMiddleware->handle(static fn (array $user) => $mediaInterview->my($user)));

$router->get('/api/media-interviews/inbox', static fn () => $authMiddleware->handle(static fn (array $user) => $mediaInterview->repInbox($user)));

$router->post('/api/media-interviews/{id}/review', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $mediaInterview->review($user, (string) $params['id'])));

$router->post('/api/media-interviews/{id}/publish', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $mediaInterview->publish($user, (string) $params['id'])));

$router->get('/api/media-interviews/published', static fn () => $mediaInterview->published());



// ---------------------------------------------------------------------------

// شورای اسلامی شهر و مدیریت شهری (City Council & Resolutions)

// ---------------------------------------------------------------------------

// دریافت اطلاعات بسته شورا (شورای من / تهران با آمار، کمیسیون‌ها و حقایق)

$router->get('/api/councils/mine', static fn () => $authMiddleware->optional(static fn (?array $user) => $cityCouncil->getCouncilMine($user)));



// اعضای شورا (فهرست، جزئیات، عضو من، فالو / آنفالو)

$router->get('/api/council-members', static fn () => $authMiddleware->optional(static fn (?array $user) => $cityCouncil->getMembers($user)));

$router->get('/api/council-members/mine', static fn () => $authMiddleware->optional(static fn (?array $user) => $cityCouncil->getMyMember($user)));

$router->get('/api/council-members/{id}', static fn (array $params) => $authMiddleware->optional(static fn (?array $user) => $cityCouncil->getMember($user, (int) $params['id'])));

$router->post('/api/council-members/{id}/follow', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $cityCouncil->followMember($user, (int) $params['id'])));

$router->delete('/api/council-members/{id}/follow', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $cityCouncil->unfollowMember($user, (int) $params['id'])));



// مصوبات شهر

$router->get('/api/city-resolutions', static fn () => $cityCouncil->getResolutions());

$router->get('/api/city-resolutions/{id}', static fn (array $params) => $cityCouncil->getResolution((int) $params['id']));



// پیشنهادهای مستقل شهروندان به شورای اسلامی شهر (Council Suggestions)

$router->get('/api/council-suggestions', static fn () => $authMiddleware->optional(static fn (?array $user) => $cityCouncil->getSuggestions($user)));

$router->get('/api/council-suggestions/{id}', static fn (array $params) => $authMiddleware->optional(static fn (?array $user) => $cityCouncil->getSuggestion((int) $params['id'], $user)));

$router->post('/api/council-suggestions', static fn () => $authMiddleware->handle(static fn (array $user) => $cityCouncil->createSuggestion($user)));

$router->post('/api/council-suggestions/{id}/support', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $cityCouncil->supportSuggestion($user, (int) $params['id'])));

$router->delete('/api/council-suggestions/{id}/support', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $cityCouncil->unsupportSuggestion($user, (int) $params['id'])));







// ---------------------------------------------------------------------------

// پرونده‌های درخواست مردمی دفتر (CitizenRequest)

// ---------------------------------------------------------------------------

$router->get('/api/office-cases/inbox', static fn () => $authMiddleware->handle(static fn (array $user) => $officeCitizenCases->inbox($user)));

$router->post('/api/office-cases', static fn () => $authMiddleware->handle(static fn (array $user) => $officeCitizenCases->create($user)));

$router->get('/api/office-cases/{id}', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $officeCitizenCases->show($user, (string) $params['id'])));

$router->post('/api/office-cases/{id}/status', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $officeCitizenCases->setStatus($user, (string) $params['id'])));

$router->post('/api/office-cases/{id}/respond', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $officeCitizenCases->respond($user, (string) $params['id'])));

$router->post('/api/office-cases/{id}/note', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $officeCitizenCases->addNote($user, (string) $params['id'])));

$router->post('/api/office-cases/{id}/refer', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $officeCitizenCases->refer($user, (string) $params['id'])));



// ---------------------------------------------------------------------------

// اعلان‌ها + تنظیمات اعلان/حریم

// ---------------------------------------------------------------------------

$router->get('/api/notifications', static fn () => $authMiddleware->handle(static fn (array $user) => $notifications->index($user)));

$router->post('/api/notifications/register-device', static fn () => $authMiddleware->handle(static fn (array $user) => $notifications->registerDevice($user)));

$router->post('/api/notifications/unregister-device', static fn () => $authMiddleware->handle(static fn (array $user) => $notifications->unregisterDevice($user)));

$router->post('/api/notifications/read-all', static fn () => $authMiddleware->handle(static fn (array $user) => $notifications->markAllRead($user)));

$router->post('/api/notifications/{id}/read', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $notifications->markRead($user, (string) $params['id'])));

$router->get('/api/app-settings', static fn () => $authMiddleware->handle(static fn (array $user) => $notifications->getSettings($user)));

$router->patch('/api/app-settings', static fn () => $authMiddleware->handle(static fn (array $user) => $notifications->updateSettings($user)));



// ---------------------------------------------------------------------------

// وعده‌ها و تعهدات نماینده

// ---------------------------------------------------------------------------

$router->get('/api/rep-promises', static fn () => $authMiddleware->handle(static fn (array $user) => $repPromises->index($user)));

$router->post('/api/rep-promises', static fn () => $authMiddleware->handle(static fn (array $user) => $repPromises->create($user)));

$router->patch('/api/rep-promises/{id}', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $repPromises->patch($user, (string) $params['id'])));

$router->post('/api/rep-promises/{id}/progress', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $repPromises->addProgress($user, (string) $params['id'])));



// ---------------------------------------------------------------------------

// آموزش مسئولان دفتر

// ---------------------------------------------------------------------------

$router->get('/api/office-trainings', static fn () => $authMiddleware->handle(static fn (array $user) => $officeTraining->index($user)));

$router->get('/api/office-trainings/{id}', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $officeTraining->show($user, (string) $params['id'])));

$router->post('/api/office-trainings/{id}/complete', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $officeTraining->complete($user, (string) $params['id'])));

$router->post('/api/office-trainings', static fn () => $authMiddleware->handle(static fn (array $user) => $officeTraining->create($user)));



// «سرگذشت قانون» با هوش مصنوعی — عمومی (فقط‌خواندنی) برای نسخهٔ وب دمو

$router->get('/api/laws/{id}/history', static fn (array $params) => $lawHistory->show([], (string) $params['id']));



$router->get('/api/law-game', static fn () => $authMiddleware->handle(static fn (array $user) => $lawGame->overview($user)));

$router->get('/api/law-game/categories/{id}', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $lawGame->category($user, (string) $params['id'])));

$router->get('/api/law-game/levels/{id}', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $lawGame->level($user, (string) $params['id'])));

$router->post('/api/law-game/levels/{id}/check', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $lawGame->check($user, (string) $params['id'])));

$router->post('/api/law-game/levels/{id}/submit', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $lawGame->submit($user, (string) $params['id'])));



// ---------------------------------------------------------------------------

// جلسات مجازی یک‌به‌چند — پخش تصویر/صدا روی SFU (LiveKit) است؛ این‌جا فقط کشف،

// عضویت، چت متنی، پرسش‌وپاسخ و یادآوری مدیریت می‌شود.

// ---------------------------------------------------------------------------

// فهرست جلسات حوزهٔ بیننده (زنده‌ها اول) + جلسات خود کاربر + جلسات دفتر

$router->get('/api/virtual-sessions', static fn () => $authMiddleware->handle(static fn (array $user) => $virtualSessions->index($user)));

$router->get('/api/virtual-sessions/mine', static fn () => $authMiddleware->handle(static fn (array $user) => $virtualSessions->mine($user)));

$router->get('/api/virtual-sessions/rep', static fn () => $authMiddleware->handle(static fn (array $user) => $virtualSessions->repSessions($user)));

$router->get('/api/virtual-sessions/{id}', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $virtualSessions->show($user, (string) $params['id'])));



// مدیریت توسط نماینده/دفتر/ادمین

$router->post('/api/virtual-sessions', static fn () => $authMiddleware->handle(static fn (array $user) => $virtualSessions->schedule($user)));

$router->patch('/api/virtual-sessions/{id}', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $virtualSessions->update($user, (string) $params['id'])));

$router->post('/api/virtual-sessions/{id}/start', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $virtualSessions->start($user, (string) $params['id'])));

$router->post('/api/virtual-sessions/{id}/end', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $virtualSessions->end($user, (string) $params['id'])));

$router->post('/api/virtual-sessions/{id}/cancel', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $virtualSessions->cancel($user, (string) $params['id'])));



// عضویت، چت متنی، پرسش‌وپاسخ، یادآوری

$router->post('/api/virtual-sessions/{id}/join', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $virtualSessions->join($user, (string) $params['id'])));

$router->post('/api/virtual-sessions/{id}/leave', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $virtualSessions->leave($user, (string) $params['id'])));

$router->post('/api/virtual-sessions/{id}/reminder', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $virtualSessions->toggleReminder($user, (string) $params['id'])));

$router->get('/api/virtual-sessions/{id}/messages', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $virtualSessions->messages($user, (string) $params['id'])));

$router->post('/api/virtual-sessions/{id}/messages', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $virtualSessions->sendMessage($user, (string) $params['id'])));

$router->get('/api/virtual-sessions/{id}/questions', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $virtualSessions->questions($user, (string) $params['id'])));

$router->post('/api/virtual-sessions/{id}/questions', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $virtualSessions->askQuestion($user, (string) $params['id'])));

$router->post('/api/virtual-sessions/questions/{id}/like', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $virtualSessions->likeQuestion($user, (string) $params['id'])));

$router->post('/api/virtual-sessions/questions/{id}/answer', static fn (array $params) => $authMiddleware->handle(static fn (array $user) => $virtualSessions->answerQuestion($user, (string) $params['id'])));



// وب‌هوک LiveKit — پایان روم (room_finished) جلسه را ended می‌کند؛ احراز با webhook_secret.

$router->post('/api/livekit/webhook', static fn () => $virtualSessions->livekitWebhook());



// ادمین — مدیریت و نظارت جلسات مجازی

$router->get('/api/admin/virtual-sessions', static fn () => $adminMiddleware->handle(static fn (array $user) => $virtualSessions->adminIndex($user)));

$router->patch('/api/admin/virtual-sessions/{id}/recording', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $virtualSessions->setRecording($user, (string) $params['id'])));



// ---------------------------------------------------------------------------

// ادمین — بنیاد (فاز ۲)

// ---------------------------------------------------------------------------

$router->get('/api/admin/me', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminDashboard->me($user)));

$router->get('/api/admin/dashboard/summary', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminDashboard->summary($user)));



// ---------------------------------------------------------------------------

// ادمین — مدیریت هسته (فاز ۳)

// ---------------------------------------------------------------------------

$router->get('/api/admin/users', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminCore->users($user)));

$router->get('/api/admin/users/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminCore->user($user, (string) $params['id'])));

$router->patch('/api/admin/users/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminCore->patchUser($user, (string) $params['id'])));

$router->post('/api/admin/users/{id}/avatar', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminCore->uploadAvatar($user, (string) $params['id'])));

$router->get('/api/admin/representative-accounts', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminCore->representativeAccounts($user)));

$router->post('/api/admin/representative-accounts', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminCore->createRepresentativeAccount($user)));



$router->get('/api/admin/representatives', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminCore->representatives($user)));

$router->get('/api/admin/representatives/sync-runs', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminCore->representativeSyncRuns($user)));

$router->post('/api/admin/representatives/sync', static fn () => $adminMiddleware->handle(static fn () => Response::success($representatives->sync())));

$router->get('/api/admin/representatives/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminCore->representative($user, (string) $params['id'])));

$router->get('/api/admin/rep-votes', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminCore->voteStances($user)));



$router->get('/api/admin/suggestions', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminCore->suggestions($user)));

$router->get('/api/admin/suggestions/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminCore->suggestion($user, (string) $params['id'])));

$router->patch('/api/admin/suggestions/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminCore->patchSuggestion($user, (string) $params['id'])));

$router->post('/api/admin/suggestions/bulk-status', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminCore->bulkPatchSuggestions($user)));



$router->get('/api/admin/network/rooms', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminCore->networkRooms($user)));

$router->get('/api/admin/network/messages', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminCore->networkMessages($user)));

$router->delete('/api/admin/network/messages/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminCore->deleteNetworkMessage($user, (string) $params['id'])));



$router->get('/api/admin/support/requests', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminCore->supportRequests($user)));

$router->get('/api/admin/support/requests/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminCore->getSupportRequest($user, (string) $params['id'])));

$router->patch('/api/admin/support/requests/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminCore->patchSupportRequest($user, (string) $params['id'])));



$router->get('/api/admin/rep-posts', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminCore->repPosts($user)));

$router->get('/api/admin/rep-posts/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminCore->getRepPost($user, (string) $params['id'])));

$router->patch('/api/admin/rep-posts/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminCore->patchRepPost($user, (string) $params['id'])));

$router->post('/api/admin/rep-posts/{id}/media', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminCore->uploadRepPostMedia($user, (string) $params['id'])));

$router->delete('/api/admin/rep-posts/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminCore->deleteRepPost($user, (string) $params['id'])));

$router->get('/api/admin/hot-topics', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminCore->hotTopics($user)));

$router->patch('/api/admin/hot-topics/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminCore->patchHotTopic($user, (string) $params['id'])));



$router->get('/api/admin/home-cms', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminCore->homeCms($user)));

$router->post('/api/admin/home-cms/banners', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminCore->createBanner($user)));

$router->post('/api/admin/home-cms/banners/upload', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminCore->uploadBannerImage($user)));

$router->put('/api/admin/home-cms/banners/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminCore->updateBanner($user, (string) $params['id'])));

$router->delete('/api/admin/home-cms/banners/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminCore->deleteBanner($user, (string) $params['id'])));

$router->post('/api/admin/home-cms/quick-access', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminCore->createQuickAccess($user)));

$router->put('/api/admin/home-cms/quick-access/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminCore->updateQuickAccess($user, (string) $params['id'])));

$router->delete('/api/admin/home-cms/quick-access/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminCore->deleteQuickAccess($user, (string) $params['id'])));

$router->post('/api/admin/home-cms/civic-updates', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminCore->createCivicUpdate($user)));

$router->put('/api/admin/home-cms/civic-updates/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminCore->updateCivicUpdate($user, (string) $params['id'])));

$router->delete('/api/admin/home-cms/civic-updates/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminCore->deleteCivicUpdate($user, (string) $params['id'])));

$router->get('/api/admin/civic-topics', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminCore->civicTopics($user)));

$router->post('/api/admin/civic-topics', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminCore->createCivicTopic($user)));

$router->put('/api/admin/civic-topics/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminCore->updateCivicTopic($user, (string) $params['id'])));

$router->delete('/api/admin/civic-topics/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminCore->deleteCivicTopic($user, (string) $params['id'])));



// ---------------------------------------------------------------------------

// ادمین — محتوا / رسانه / قوانین / آنالیتیکس بازی (فاز ۴)

// ---------------------------------------------------------------------------

$router->get('/api/admin/media', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminContent->mediaList($user)));

$router->get('/api/admin/media/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminContent->mediaShow($user, (string) $params['id'])));

$router->post('/api/admin/media/{id}/review', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminContent->mediaReview($user, (string) $params['id'])));

$router->get('/api/admin/media-posts', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminContent->mediaPosts($user)));

$router->delete('/api/admin/media-posts/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminContent->deleteMediaPost($user, (string) $params['id'])));



$router->get('/api/admin/media-interviews', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminContent->interviews($user)));

$router->patch('/api/admin/media-interviews/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminContent->patchInterview($user, (string) $params['id'])));



$router->get('/api/admin/laws', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminContent->laws($user)));

$router->post('/api/admin/laws/sync', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminContent->syncLaws($user)));

$router->get('/api/admin/laws/sync-runs', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminContent->lawSyncRuns($user)));

$router->post('/api/admin/reports/sync', static fn () => $adminMiddleware->handle(static fn (array $user) => $reports->adminSync()));

$router->get('/api/admin/reports/sync-runs', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminContent->reportSyncRuns($user)));

$router->get('/api/admin/laws/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminContent->law($user, (string) $params['id'])));

$router->patch('/api/admin/laws/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminContent->patchLaw($user, (string) $params['id'])));



$router->get('/api/admin/law-game/analytics', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminContent->lawGameAnalytics($user)));



// ---------------------------------------------------------------------------

// ادمین — عملیات / ممیزی / امنیت (فاز ۵)

// ---------------------------------------------------------------------------

$router->get('/api/admin/audit-logs', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminOps->auditLogs($user)));

$router->get('/api/admin/security/overview', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminOps->securityOverview($user)));



// ---------------------------------------------------------------------------

// ادمین — بازی قوانین

// ---------------------------------------------------------------------------

$router->get('/api/admin/law-game/tree', static fn () => $adminMiddleware->handle(static fn (array $user) => $lawGameAdmin->tree($user)));

$router->get('/api/admin/law-game/levels/{id}/questions', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $lawGameAdmin->levelQuestions($user, (string) $params['id'])));

$router->get('/api/admin/law-game/questions/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $lawGameAdmin->question($user, (string) $params['id'])));



$router->post('/api/admin/law-game/categories', static fn () => $adminMiddleware->handle(static fn (array $user) => $lawGameAdmin->createCategory($user)));

$router->put('/api/admin/law-game/categories/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $lawGameAdmin->updateCategory($user, (string) $params['id'])));

$router->delete('/api/admin/law-game/categories/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $lawGameAdmin->deleteCategory($user, (string) $params['id'])));



$router->post('/api/admin/law-game/levels', static fn () => $adminMiddleware->handle(static fn (array $user) => $lawGameAdmin->createLevel($user)));

$router->put('/api/admin/law-game/levels/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $lawGameAdmin->updateLevel($user, (string) $params['id'])));

$router->delete('/api/admin/law-game/levels/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $lawGameAdmin->deleteLevel($user, (string) $params['id'])));



$router->post('/api/admin/law-game/questions', static fn () => $adminMiddleware->handle(static fn (array $user) => $lawGameAdmin->createQuestion($user)));

$router->put('/api/admin/law-game/questions/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $lawGameAdmin->updateQuestion($user, (string) $params['id'])));

$router->post('/api/admin/law-game/questions/{id}/duplicate', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $lawGameAdmin->duplicateQuestion($user, (string) $params['id'])));

$router->delete('/api/admin/law-game/questions/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $lawGameAdmin->deleteQuestion($user, (string) $params['id'])));

$router->put('/api/admin/law-game/levels/{id}/questions/reorder', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $lawGameAdmin->reorderQuestions($user, (string) $params['id'])));



$router->post('/api/admin/law-game/badges', static fn () => $adminMiddleware->handle(static fn (array $user) => $lawGameAdmin->createBadge($user)));

$router->put('/api/admin/law-game/badges/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $lawGameAdmin->updateBadge($user, (string) $params['id'])));



// ---------------------------------------------------------------------------

// ادمین — مدیریت شورای اسلامی شهر، اعضا و مصوبات

// ---------------------------------------------------------------------------

$router->get('/api/admin/councils', static fn () => $adminMiddleware->handle(static fn (array $user) => $cityCouncil->adminListCouncils()));

$router->get('/api/admin/councils/provinces', static fn () => $adminMiddleware->handle(static fn (array $user) => $cityCouncil->adminGetProvinces()));

$router->get('/api/admin/councils/provinces/{id}/cities', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $cityCouncil->adminGetCitiesByProvince((int) $params['id'])));

$router->get('/api/admin/councils/search-cities', static fn () => $adminMiddleware->handle(static fn (array $user) => $cityCouncil->adminSearchCities()));

$router->get('/api/admin/councils/city/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $cityCouncil->adminGetCouncilByCityId((int) $params['id'])));

$router->post('/api/admin/councils', static fn () => $adminMiddleware->handle(static fn (array $user) => $cityCouncil->adminCreateCouncil()));

$router->patch('/api/admin/councils/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $cityCouncil->adminUpdateCouncil((int) $params['id'])));

$router->delete('/api/admin/councils/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $cityCouncil->adminDeleteCouncil((int) $params['id'])));

$router->post('/api/admin/councils/seed-tehran', static fn () => $adminMiddleware->handle(static fn (array $user) => $cityCouncil->adminSeedTehran()));



$router->post('/api/admin/council-members', static fn () => $adminMiddleware->handle(static fn (array $user) => $cityCouncil->adminCreateMember()));

$router->post('/api/admin/council-members/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $cityCouncil->adminUpdateMember((int) $params['id'])));

$router->patch('/api/admin/council-members/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $cityCouncil->adminUpdateMember((int) $params['id'])));

$router->delete('/api/admin/council-members/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $cityCouncil->adminDeleteMember((int) $params['id'])));



$router->post('/api/admin/city-resolutions', static fn () => $adminMiddleware->handle(static fn (array $user) => $cityCouncil->adminCreateResolution()));

$router->get('/api/admin/city-resolutions/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $cityCouncil->adminGetResolutionDetail((int) $params['id'])));

$router->patch('/api/admin/city-resolutions/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $cityCouncil->adminUpdateResolution((int) $params['id'])));

$router->delete('/api/admin/city-resolutions/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $cityCouncil->adminDeleteResolution((int) $params['id'])));

$router->post('/api/admin/city-resolutions/{id}/timeline', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $cityCouncil->adminAddTimelineStep((int) $params['id'])));

$router->delete('/api/admin/city-resolutions/timeline/{stepId}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $cityCouncil->adminDeleteTimelineStep((int) $params['stepId'])));

$router->post('/api/admin/city-resolutions/{id}/reports', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $cityCouncil->adminAddReport((int) $params['id'])));

$router->delete('/api/admin/city-resolutions/reports/{reportId}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $cityCouncil->adminDeleteReport((int) $params['reportId'])));



// ادمین — مدیریت نوبت‌ها و ملاقات‌های مردمی

$router->get('/api/admin/meetings', static fn () => $adminMiddleware->handle(static fn (array $user) => $meetings->adminList()));

$router->patch('/api/admin/meetings/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $meetings->adminUpdate($user, (string) $params['id'])));



// ادمین — ارسال اعلان همگانی و فهرست اعلان‌ها

$router->post('/api/admin/notifications/broadcast', static fn () => $adminMiddleware->handle(static fn (array $user) => $notifications->adminBroadcast()));

$router->get('/api/admin/notifications/recent', static fn () => $adminMiddleware->handle(static fn (array $user) => $notifications->adminList()));



// ادمین — پاداش‌ها و اعطای امتیاز

$router->get('/api/admin/rewards/offers', static fn () => $adminMiddleware->handle(static fn (array $user) => $points->adminListOffers()));

$router->post('/api/admin/rewards/offers', static fn () => $adminMiddleware->handle(static fn (array $user) => $points->adminUpsertOffer()));

$router->post('/api/admin/rewards/offers/{id}/toggle', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $points->adminToggleOffer((string) $params['id'])));

$router->post('/api/admin/points/credit', static fn () => $adminMiddleware->handle(static fn (array $user) => $points->adminCredit()));

// ---------------------------------------------------------------------------
// ادمین — پارلینک شرف (مدیریت فعالیت دانشجویی و ارسال‌ها)
// ---------------------------------------------------------------------------
/** @var \Parlink\Api\Admin\AdminSharafController $adminSharaf */
$adminSharaf = $app['adminSharaf'];
$router->get('/api/admin/sharaf/student-tasks', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->listStudentTasks($user)));
$router->get('/api/admin/sharaf/student-tasks/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->getStudentTask($user, (string) $params['id'])));
$router->post('/api/admin/sharaf/student-tasks', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->createStudentTask($user)));
$router->put('/api/admin/sharaf/student-tasks/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->updateStudentTask($user, (string) $params['id'])));
$router->patch('/api/admin/sharaf/student-tasks/{id}/toggle', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->toggleStudentTask($user, (string) $params['id'])));
$router->delete('/api/admin/sharaf/student-tasks/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->deleteStudentTask($user, (string) $params['id'])));

$router->get('/api/admin/sharaf/student-submissions', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->listStudentSubmissions($user)));
$router->get('/api/admin/sharaf/student-submissions/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->getStudentSubmission($user, (string) $params['id'])));
$router->post('/api/admin/sharaf/student-submissions/{id}/review', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->reviewStudentSubmission($user, (string) $params['id'])));
$router->delete('/api/admin/sharaf/student-submissions/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->deleteStudentSubmission($user, (string) $params['id'])));

// ادمین — پارلینک شرف (مسائل راهبردی، کارگروه‌ها و پیشنهادهای مسئله کاربران)
$router->get('/api/admin/sharaf/issues', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->listIssues($user)));
$router->get('/api/admin/sharaf/issues/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->getIssue($user, (string) $params['id'])));
$router->post('/api/admin/sharaf/issues', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->createIssue($user)));
$router->put('/api/admin/sharaf/issues/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->updateIssue($user, (string) $params['id'])));
$router->patch('/api/admin/sharaf/issues/{id}/toggle', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->toggleIssue($user, (string) $params['id'])));
$router->delete('/api/admin/sharaf/issues/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->deleteIssue($user, (string) $params['id'])));
$router->post('/api/admin/sharaf/issues/{id}/workgroups', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->createWorkgroup($user, (string) $params['id'])));
$router->delete('/api/admin/sharaf/workgroups/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->deleteWorkgroup($user, (string) $params['id'])));
$router->post('/api/admin/sharaf/collaborations/{id}/decide', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->decideCollaborator($user, (string) $params['id'])));
$router->get('/api/admin/sharaf/issue-proposals', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->listIssueProposals($user)));
$router->post('/api/admin/sharaf/issue-proposals/{id}/review', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->reviewIssueProposal($user, (string) $params['id'])));

// ادمین — پارلینک شرف (دعوت‌نامه‌های همکاری و ارسال‌های تخصصی شبکه)
$router->get('/api/admin/sharaf/invitations', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->listInvitations($user)));
$router->post('/api/admin/sharaf/invitations', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->createInvitation($user)));
$router->put('/api/admin/sharaf/invitations/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->updateInvitation($user, (string) $params['id'])));
$router->patch('/api/admin/sharaf/invitations/{id}/toggle', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->toggleInvitation($user, (string) $params['id'])));
$router->delete('/api/admin/sharaf/invitations/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->deleteInvitation($user, (string) $params['id'])));
$router->get('/api/admin/sharaf/submissions', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->listSubmissions($user)));
$router->get('/api/admin/sharaf/submissions/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->getSubmission($user, (string) $params['id'])));
$router->post('/api/admin/sharaf/submissions/{id}/review', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->reviewSubmission($user, (string) $params['id'])));
$router->delete('/api/admin/sharaf/submissions/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->deleteSubmission($user, (string) $params['id'])));

// ادمین — پارلینک شرف (اعضا، نقش‌ها، هماهنگ‌کنندگان و نشان‌ها)
$router->get('/api/admin/sharaf/members', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->listMembers($user)));
$router->get('/api/admin/sharaf/members/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->getMember($user, (string) $params['id'])));
$router->put('/api/admin/sharaf/members/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->updateMember($user, (string) $params['id'])));
$router->patch('/api/admin/sharaf/members/{id}/toggle', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->toggleMember($user, (string) $params['id'])));
$router->post('/api/admin/sharaf/members/{id}/badges', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->awardMemberBadge($user, (string) $params['id'])));
$router->delete('/api/admin/sharaf/members/{id}/badges/{badge_id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->revokeMemberBadge($user, (string) $params['id'], (string) $params['badge_id'])));
$router->post('/api/admin/sharaf/members/{id}/points', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->adjustMemberPoints($user, (string) $params['id'])));

// ادمین — پارلینک شرف (بسته‌های سیاستی مجلس و پل پارلمان)
$router->get('/api/admin/sharaf/parliament/packets', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->listParliamentPackets($user)));
$router->get('/api/admin/sharaf/parliament/candidates', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->listParliamentCandidates($user)));
$router->post('/api/admin/sharaf/parliament/packets/compile', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->compileParliamentPacket($user)));
$router->get('/api/admin/sharaf/parliament/packets/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->getParliamentPacket($user, (string) $params['id'])));
$router->put('/api/admin/sharaf/parliament/packets/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->updateParliamentPacket($user, (string) $params['id'])));
$router->post('/api/admin/sharaf/parliament/packets/{id}/feedback', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->feedbackParliamentPacket($user, (string) $params['id'])));
$router->delete('/api/admin/sharaf/parliament/packets/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->deleteParliamentPacket($user, (string) $params['id'])));

// ادمین — پارلینک شرف (مأموریت‌های کاوش دانش‌آموزی و مدارس همکار)
$router->get('/api/admin/sharaf/school-observations', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->listSchoolObservations($user)));
$router->get('/api/admin/sharaf/school-observations/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->getSchoolObservation($user, (string) $params['id'])));
$router->post('/api/admin/sharaf/school-observations', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->createSchoolObservation($user)));
$router->put('/api/admin/sharaf/school-observations/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->updateSchoolObservation($user, (string) $params['id'])));
$router->patch('/api/admin/sharaf/school-observations/{id}/toggle', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->toggleSchoolObservation($user, (string) $params['id'])));
$router->delete('/api/admin/sharaf/school-observations/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->deleteSchoolObservation($user, (string) $params['id'])));
$router->get('/api/admin/sharaf/school-missions', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->listSchoolMissions($user)));
$router->get('/api/admin/sharaf/school-missions/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->getSchoolMission($user, (string) $params['id'])));
$router->post('/api/admin/sharaf/school-missions/{id}/review', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->reviewSchoolMission($user, (string) $params['id'])));
$router->delete('/api/admin/sharaf/school-missions/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->deleteSchoolMission($user, (string) $params['id'])));

// ادمین — پارلینک شرف (رویدادها، بسته‌های رسانه‌ای و نظارت میز کار)
$router->get('/api/admin/sharaf/events', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->listEvents($user)));
$router->get('/api/admin/sharaf/events/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->getEvent($user, (string) $params['id'])));
$router->post('/api/admin/sharaf/events', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->createEvent($user)));
$router->put('/api/admin/sharaf/events/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->updateEvent($user, (string) $params['id'])));
$router->patch('/api/admin/sharaf/events/{id}/toggle', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->toggleEvent($user, (string) $params['id'])));
$router->delete('/api/admin/sharaf/events/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->deleteEvent($user, (string) $params['id'])));
$router->get('/api/admin/sharaf/presskits', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->listPresskits($user)));
$router->get('/api/admin/sharaf/presskits/{issue_id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->getPresskit($user, (string) $params['issue_id'])));
$router->put('/api/admin/sharaf/presskits/{issue_id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->savePresskit($user, (string) $params['issue_id'])));
$router->delete('/api/admin/sharaf/presskits/{issue_id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->deletePresskit($user, (string) $params['issue_id'])));
$router->get('/api/admin/sharaf/workspace-messages', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->listWorkspaceMessages($user)));
$router->post('/api/admin/sharaf/workspace-messages', static fn () => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->postWorkspaceMessage($user)));
$router->delete('/api/admin/sharaf/workspace-messages/{id}', static fn (array $params) => $adminMiddleware->handle(static fn (array $user) => $adminSharaf->deleteWorkspaceMessage($user, (string) $params['id'])));


// ==========================================
// Parlink Sharaf (Auth & RBAC Routes)
// ==========================================
/** @var \Parlink\Api\Sharaf\SharafAuthController $sharafAuth */
$sharafAuth = $app['sharafAuth'];
/** @var \Parlink\Middleware\SharafAuthMiddleware $sharafAuthMiddleware */
$sharafAuthMiddleware = $app['sharafAuthMiddleware'];
/** @var \Parlink\Api\Sharaf\SharafIssuesController $sharafIssues */
$sharafIssues = $app['sharafIssues'];
/** @var \Parlink\Api\Sharaf\SharafInvitationsController $sharafInvitations */
$sharafInvitations = $app['sharafInvitations'];
/** @var \Parlink\Api\Sharaf\SharafRecordsController $sharafRecords */
$sharafRecords = $app['sharafRecords'];
/** @var \Parlink\Api\Sharaf\SharafReviewsController $sharafReviews */
$sharafReviews = $app['sharafReviews'];
/** @var \Parlink\Api\Sharaf\SharafEducationController $sharafEducation */
$sharafEducation = $app['sharafEducation'];
/** @var \Parlink\Api\Sharaf\SharafCivicMediaController $sharafCivicMedia */
$sharafCivicMedia = $app['sharafCivicMedia'];
/** @var \Parlink\Api\Sharaf\SharafProfileController $sharafProfile */
$sharafProfile = $app['sharafProfile'];
/** @var \Parlink\Api\Sharaf\SharafGamificationController $sharafGamification */
$sharafGamification = $app['sharafGamification'];
/** @var \Parlink\Api\Sharaf\SharafAiController $sharafAi */
$sharafAi = $app['sharafAi'];
/** @var \Parlink\Api\Sharaf\SharafParliamentController $sharafParliament */
$sharafParliament = $app['sharafParliament'];
/** @var \Parlink\Api\Sharaf\SharafWorkspaceController $sharafWorkspace */
$sharafWorkspace = $app['sharafWorkspace'];
/** @var \Parlink\Api\Sharaf\SharafHomeController $sharafHome */
$sharafHome = $app['sharafHome'];
/** @var \Parlink\Api\Sharaf\SharafWorkgroupsController $sharafWorkgroups */
$sharafWorkgroups = $app['sharafWorkgroups'];

// Section 2: Auth Endpoints
$router->post('/api/sharaf/auth/send-otp', static fn () => $sharafAuth->sendOtp());
$router->post('/api/sharaf/auth/verify-otp', static fn () => $sharafAuth->verifyOtp());
$router->post('/api/sharaf/auth/onboard', static fn () => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafAuth->onboard($user)));
$router->get('/api/sharaf/auth/me', static fn () => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafAuth->me($user)));

// Section 3: Strategic Issues Endpoints
$router->get('/api/sharaf/issues', static fn () => $sharafIssues->list());
$router->get('/api/sharaf/issues/proposals/my', static fn () => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafIssues->myProposals($user)));
$router->get('/api/sharaf/issues/{id}', static fn (array $params) => $sharafIssues->detail((string) $params['id']));
$router->post('/api/sharaf/issues/{id}/apply', static fn (array $params) => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafIssues->apply((string) $params['id'], $user)));

// Section 3: Invitations & Workgroups Endpoints
$router->get('/api/sharaf/invitations/my', static fn () => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafInvitations->myInvitations($user)));
$router->post('/api/sharaf/invitations/{id}/respond', static fn (array $params) => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafInvitations->respond((string) $params['id'], $user)));
$router->get('/api/sharaf/collaborations/my', static fn () => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafInvitations->myCollaborations($user)));

// Section 3B: Workgroup Membership Applications (P1.2)
$router->get('/api/sharaf/workgroups', static fn () => $sharafWorkgroups->list());
$router->get('/api/sharaf/workgroups/applications/my', static fn () => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafWorkgroups->myApplications($user)));
$router->get('/api/sharaf/workgroups/applications/{id}', static fn (array $params) => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafWorkgroups->applicationDetail((string) $params['id'], $user)));
$router->post('/api/sharaf/workgroups/applications/{id}/cancel', static fn (array $params) => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafWorkgroups->cancel((string) $params['id'], $user)));
$router->post('/api/sharaf/workgroups/applications/{id}/approve', static fn (array $params) => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafWorkgroups->approve((string) $params['id'], $user)));
$router->post('/api/sharaf/workgroups/applications/{id}/reject', static fn (array $params) => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafWorkgroups->reject((string) $params['id'], $user)));
$router->post('/api/sharaf/workgroups/{workgroup_id}/apply', static fn (array $params) => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafWorkgroups->apply((string) $params['workgroup_id'], $user)));
$router->get('/api/sharaf/workgroups/{workgroup_id}/applications', static fn (array $params) => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafWorkgroups->listApplications((string) $params['workgroup_id'], $user)));

// Section 3C: Targeted Workgroup Invitations (P1.3)
$router->get('/api/sharaf/workgroups/invitations/my', static fn () => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafWorkgroups->myWorkgroupInvitations($user)));
$router->get('/api/sharaf/workgroups/invitations/{id}', static fn (array $params) => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafWorkgroups->workgroupInvitationDetail((string) $params['id'], $user)));
$router->post('/api/sharaf/workgroups/invitations/{id}/accept', static fn (array $params) => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafWorkgroups->acceptWorkgroupInvitation((string) $params['id'], $user)));
$router->post('/api/sharaf/workgroups/invitations/{id}/decline', static fn (array $params) => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafWorkgroups->declineWorkgroupInvitation((string) $params['id'], $user)));
$router->post('/api/sharaf/workgroups/invitations/{id}/revoke', static fn (array $params) => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafWorkgroups->revokeWorkgroupInvitation((string) $params['id'], $user)));
$router->post('/api/sharaf/workgroups/{workgroup_id}/invitations', static fn (array $params) => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafWorkgroups->createInvitation((string) $params['workgroup_id'], $user)));
$router->get('/api/sharaf/workgroups/{workgroup_id}/invitations', static fn (array $params) => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafWorkgroups->listWorkgroupInvitations((string) $params['workgroup_id'], $user)));

// Section 3D: Workgroup Member, Leadership & Lifecycle Management (P1.4)
$router->get('/api/sharaf/workgroups/{workgroup_id}', static fn (array $params) => $sharafWorkgroups->detail((string) $params['workgroup_id']));
$router->put('/api/sharaf/workgroups/{workgroup_id}', static fn (array $params) => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafWorkgroups->update((string) $params['workgroup_id'], $user)));
$router->post('/api/sharaf/workgroups/{workgroup_id}/archive', static fn (array $params) => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafWorkgroups->archive((string) $params['workgroup_id'], $user)));
$router->post('/api/sharaf/workgroups/{workgroup_id}/reactivate', static fn (array $params) => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafWorkgroups->reactivate((string) $params['workgroup_id'], $user)));
$router->post('/api/sharaf/workgroups/{workgroup_id}/leave', static fn (array $params) => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafWorkgroups->leave((string) $params['workgroup_id'], $user)));
$router->post('/api/sharaf/workgroups/{workgroup_id}/transfer-leadership', static fn (array $params) => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafWorkgroups->transferLeadership((string) $params['workgroup_id'], $user)));
$router->get('/api/sharaf/workgroups/{workgroup_id}/members', static fn (array $params) => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafWorkgroups->listMembers((string) $params['workgroup_id'], $user)));
$router->get('/api/sharaf/workgroups/{workgroup_id}/members/{user_id}', static fn (array $params) => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafWorkgroups->memberDetail((string) $params['workgroup_id'], (string) $params['user_id'], $user)));
$router->put('/api/sharaf/workgroups/{workgroup_id}/members/{user_id}/role', static fn (array $params) => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafWorkgroups->changeMemberRole((string) $params['workgroup_id'], (string) $params['user_id'], $user)));
$router->post('/api/sharaf/workgroups/{workgroup_id}/members/{user_id}/suspend', static fn (array $params) => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafWorkgroups->suspendMember((string) $params['workgroup_id'], (string) $params['user_id'], $user)));
$router->post('/api/sharaf/workgroups/{workgroup_id}/members/{user_id}/restore', static fn (array $params) => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafWorkgroups->restoreMember((string) $params['workgroup_id'], (string) $params['user_id'], $user)));
$router->post('/api/sharaf/workgroups/{workgroup_id}/members/{user_id}/remove', static fn (array $params) => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafWorkgroups->removeMember((string) $params['workgroup_id'], (string) $params['user_id'], $user)));
$router->get('/api/sharaf/workgroups/{workgroup_id}/activity', static fn (array $params) => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafWorkgroups->listActivity((string) $params['workgroup_id'], $user)));
$router->get('/api/sharaf/workgroups/{workgroup_id}/stats', static fn (array $params) => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafWorkgroups->stats((string) $params['workgroup_id'], $user)));

// Section 3: Records, Proposals & Versioning Endpoints
$router->post('/api/sharaf/records', static fn () => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafRecords->create($user)));
$router->put('/api/sharaf/records/{id}', static fn (array $params) => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafRecords->update((string) $params['id'], $user)));
$router->get('/api/sharaf/records/my', static fn () => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafRecords->myRecords($user)));
$router->get('/api/sharaf/records/by-issue/{issue_id}', static fn (array $params) => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafRecords->byIssue((string) $params['issue_id'], $user)));
$router->get('/api/sharaf/records/{id}', static fn (array $params) => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafRecords->detail((string) $params['id'], $user)));

// Section: Workspace Collaboration Messages & Overview
$router->get('/api/sharaf/workspace/{issue_id}/overview', static fn (array $params) => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafWorkspace->overview((string) $params['issue_id'], $user)));
$router->get('/api/sharaf/workspace/{issue_id}/messages', static fn (array $params) => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafWorkspace->getMessages((string) $params['issue_id'], $user)));
$router->post('/api/sharaf/workspace/{issue_id}/messages', static fn (array $params) => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafWorkspace->postMessage((string) $params['issue_id'], $user)));

// Section 4: Reviews & Coordinator Feedback Endpoints (Phase 07)
$router->get('/api/sharaf/reviews/queue', static fn () => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafReviews->queue($user)));
$router->post('/api/sharaf/reviews/{record_id}/action', static fn (array $params) => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafReviews->action((string) $params['record_id'], $user)));

// Section 4: Education Missions & Tasks Endpoints (Phase 08)
$router->get('/api/sharaf/education/tasks', static fn () => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafEducation->studentTasks($user)));
$router->get('/api/sharaf/education/missions/current', static fn () => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafEducation->currentMission($user)));
$router->post('/api/sharaf/education/missions/progress', static fn () => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafEducation->progressMission($user)));
$router->post('/api/sharaf/education/tasks/claim', static fn () => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafEducation->claimTask($user)));

// Section 4: Civic Field Board & Media Endpoints (Phase 09)
$router->get('/api/sharaf/civic/field-board', static fn () => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafCivicMedia->fieldBoard($user)));
$router->post('/api/sharaf/civic/field-report', static fn () => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafCivicMedia->submitFieldReport($user)));
$router->get('/api/sharaf/media/presskit/{issue_id}', static fn (array $params) => $sharafCivicMedia->presskit((string) $params['issue_id']));
$router->get('/api/sharaf/media/digest/{issue_id}.pdf', static fn (array $params) => $sharafCivicMedia->downloadDigestPdf((string) $params['issue_id']));
$router->post('/api/sharaf/media/inquiry', static fn () => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafCivicMedia->inquiry($user)));
$router->post('/api/sharaf/upload', static fn () => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafCivicMedia->upload($user)));

// Section 5: Multi-Perspective Professional Profile & Admin Member Management Endpoints
$router->get('/api/sharaf/profile/{id}', static fn (array $params) => $sharafProfile->show((string) $params['id']));
$router->put('/api/sharaf/profile/privacy', static fn () => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafProfile->updatePrivacy($user)));
$router->post('/api/sharaf/profile/works', static fn () => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafProfile->createWork($user)));
$router->post('/api/sharaf/profile/posts', static fn () => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafProfile->createPost($user)));
$router->get('/api/sharaf/admin/users', static fn () => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafProfile->listUsers($user)));
$router->post('/api/sharaf/admin/users/role', static fn () => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafProfile->promoteRole($user)));

// Section 5: Gamification, Quests, Home Overview & Events Endpoints
$router->get('/api/sharaf/gamification/status', static fn () => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafGamification->status($user)));
$router->post('/api/sharaf/gamification/claim-quest', static fn () => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafGamification->claimQuest($user)));
$router->get('/api/sharaf/home/overview', static fn () => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafHome->overview($user)));
$router->get('/api/sharaf/events', static fn () => $sharafHome->events());

// Section 5: AI Policy Assistant & Structuring Endpoints (Phase 12)
$router->post('/api/sharaf/ai/generate', static fn () => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafAi->generate($user)));
$router->get('/api/sharaf/ai/saved-drafts', static fn () => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafAi->savedDrafts($user)));
$router->delete('/api/sharaf/ai/saved-drafts/{id}', static fn (array $params) => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafAi->deleteDraft((int) $params['id'], $user)));

// Section 5: Parliament Pipeline & Packet Compiler Endpoints (Phase 13)
$router->get('/api/sharaf/parliament/pipeline/{issue_id}', static fn (array $params) => $sharafParliament->pipeline((string) $params['issue_id']));
$router->get('/api/sharaf/parliament/digest/{issue_id}.pdf', static fn (array $params) => $sharafCivicMedia->downloadDigestPdf((string) $params['issue_id']));
$router->post('/api/sharaf/parliament/packet/compile', static fn () => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafParliament->compilePacket($user)));
$router->post('/api/sharaf/parliament/packet/{id}/mp-inquiry', static fn (array $params) => $sharafAuthMiddleware->handle(static fn (array $user) => $sharafParliament->mpInquiry((string) $params['id'], $user)));







$requestUri = $_SERVER['REQUEST_URI'] ?? '/';

$path = parse_url($requestUri, PHP_URL_PATH) ?: '/';

$config = $app['config'];

$mountPath = rtrim((string) ($config['public']['mount_path'] ?? '/parlink_backend'), '/');

if ($mountPath !== '' && str_starts_with($path, $mountPath)) {

    $path = substr($path, strlen($mountPath)) ?: '/';

}



try {

    $router->dispatch($_SERVER['REQUEST_METHOD'] ?? 'GET', $path);

} catch (Throwable $exception) {

    error_log($exception->getMessage());

    $debug = ($config['app']['debug'] ?? false) === true;

    \Parlink\Core\Response::error(

        'SERVER_ERROR',

        $debug ? $exception->getMessage() : 'Unexpected server error.',

        500

    );

}

