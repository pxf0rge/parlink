<?php

declare(strict_types=1);

namespace Parlink\Api\CityCouncil;

use Parlink\Core\Response;
use Parlink\Models\CityCouncil;

final class CityCouncilController
{
    public function __construct(
        private readonly CityCouncil $model,
        private readonly array $config = []
    ) {
    }

    /**
     * GET /api/councils/mine?cityId=
     * دریافت اطلاعات بسته معرفی شورا (شورای من / تهران) همراه با آمار، کمیسیون‌ها و حقایق
     */
    public function getCouncilMine(?array $user = null): void
    {
        $cityId = isset($_GET['cityId']) && is_numeric($_GET['cityId']) ? (int)$_GET['cityId'] : null;
        $district = isset($_GET['district']) ? trim((string)$_GET['district']) : null;

        $council = null;
        if ($cityId) {
            $council = $this->model->getCouncilByCityId($cityId);
        }
        if (!$council && $district) {
            $council = $this->model->getCouncilByDistrict($district);
        }
        if (!$council && $user && !empty($user['city_id'])) {
            $council = $this->model->getCouncilByCityId((int)$user['city_id']);
        }
        if (!$council && $user && !empty($user['electoral_district'])) {
            $council = $this->model->getCouncilByDistrict((string)$user['electoral_district']);
        }
        if (!$council) {
            $council = $this->model->getDefaultTehranCouncil();
        }

        if (!$council) {
            Response::json([
                'success' => false,
                'message' => 'اطلاعات شورای شهر برای این شهر ثبت نشده است.',
            ], 404);
            return;
        }

        $commissions = $this->model->getCouncilCommissions((int)$council['id']);

        // داده‌های آموزشی/کارکردی ثابت شورای اسلامی شهر
        $facts = [
            [
                'title' => 'انتخاب شهردار',
                'body' => 'شورای شهر شهردار را انتخاب می‌کند و بر کلیه عملکردهای اجرایی و مالی شهرداری نظارت دائمی دارد.',
                'icon' => 'how_to_vote',
            ],
            [
                'title' => 'بودجه و نظارت',
                'body' => 'بررسی بودجه سالانه، تصویب عوارض و نظارت بر نحوه هزینه‌کرد پروژه‌های عمرانی شهر بر عهده شوراست.',
                'icon' => 'account_balance_wallet',
            ],
            [
                'title' => 'خدمات شهری',
                'body' => 'از توسعه خطوط مترو و اتوبوسرانی تا فضای سبز، پسماند و نوسازی بافت فرسوده در شورا تصمیم‌گیری می‌شود.',
                'icon' => 'location_city',
            ],
            [
                'title' => 'مشارکت مردم',
                'body' => 'شهروندان می‌توانند پیشنهادها، مطالبات و گزارش‌های محله‌ای خود را از طریق پارلینک مستقیماً به اعضای شورا برسانند.',
                'icon' => 'forum',
            ],
        ];

        $stats = !empty($council['stats_cache'])
            ? $council['stats_cache']
            : $this->model->getDynamicStats((int)$council['id'], count($commissions));

        Response::json([
            'success' => true,
            'data' => [
                'council' => $council,
                'stats' => $stats,
                'commissions' => $commissions,
                'facts' => $facts,
            ],
        ]);
    }

    /**
     * GET /api/council-members?cityId=&commission=&q=
     */
    public function getMembers(?array $user = null): void
    {
        $cityId = isset($_GET['cityId']) && is_numeric($_GET['cityId']) ? (int)$_GET['cityId'] : null;
        $commission = isset($_GET['commission']) ? (string)$_GET['commission'] : null;
        $q = isset($_GET['q']) ? (string)$_GET['q'] : null;
        $userId = $user ? (int)$user['id'] : null;

        $council = null;
        if ($cityId) {
            $council = $this->model->getCouncilByCityId($cityId);
        }
        if (!$council) {
            $council = $this->model->getDefaultTehranCouncil();
        }

        if (!$council) {
            Response::json(['success' => true, 'data' => []]);
            return;
        }

        $members = $this->model->getMembers((int)$council['id'], $commission, $q, $userId);
        Response::json([
            'success' => true,
            'council' => [
                'id' => $council['id'],
                'city_name' => $council['city_name'],
                'term_label' => $council['term_label'],
            ],
            'data' => $members,
        ]);
    }

    /**
     * GET /api/council-members/{id}
     */
    public function getMember(?array $user, int $id): void
    {
        $userId = $user ? (int)$user['id'] : null;
        $member = $this->model->getMemberById($id, $userId);
        if (!$member) {
            Response::json(['success' => false, 'message' => 'عضو شورا یافت نشد.'], 404);
            return;
        }
        Response::json(['success' => true, 'data' => $member]);
    }

    /**
     * GET /api/council-members/mine
     */
    public function getMyMember(?array $user = null): void
    {
        $cityId = isset($_GET['cityId']) && is_numeric($_GET['cityId']) ? (int)$_GET['cityId'] : null;
        $userId = $user ? (int)$user['id'] : 0;

        $member = $this->model->getMyMember($userId, $cityId);
        if (!$member) {
            Response::json(['success' => true, 'data' => null]);
            return;
        }
        Response::json(['success' => true, 'data' => $member]);
    }

    /**
     * POST /api/council-members/{id}/follow
     */
    public function followMember(array $user, int $id): void
    {
        $userId = (int)$user['id'];
        $ok = $this->model->followMember($userId, $id);
        Response::json(['success' => $ok, 'message' => $ok ? 'عضو شورا با موفقیت دنبال شد.' : 'خطا در ثبت دنبال کردن.']);
    }

    /**
     * DELETE /api/council-members/{id}/follow
     */
    public function unfollowMember(array $user, int $id): void
    {
        $userId = (int)$user['id'];
        $ok = $this->model->unfollowMember($userId, $id);
        Response::json(['success' => $ok, 'message' => $ok ? 'دنبال کردن عضو شورا لغو شد.' : 'خطا در لغو دنبال کردن.']);
    }

    /**
     * GET /api/city-resolutions?cityId=&status=&category=&q=
     */
    public function getResolutions(): void
    {
        $cityId = isset($_GET['cityId']) && is_numeric($_GET['cityId']) ? (int)$_GET['cityId'] : null;
        $status = isset($_GET['status']) ? (string)$_GET['status'] : null;
        $category = isset($_GET['category']) ? (string)$_GET['category'] : null;
        $q = isset($_GET['q']) ? (string)$_GET['q'] : null;

        $council = null;
        if ($cityId) {
            $council = $this->model->getCouncilByCityId($cityId);
        }
        if (!$council) {
            $council = $this->model->getDefaultTehranCouncil();
        }

        if (!$council) {
            Response::json(['success' => true, 'data' => []]);
            return;
        }

        $resolutions = $this->model->getResolutions((int)$council['id'], $status, $category, $q);
        Response::json([
            'success' => true,
            'council' => [
                'id' => $council['id'],
                'city_name' => $council['city_name'],
                'term_label' => $council['term_label'],
            ],
            'data' => $resolutions,
        ]);
    }

    /**
     * GET /api/city-resolutions/{id}
     */
    public function getResolution(int $id): void
    {
        $res = $this->model->getResolutionById($id);
        if (!$res) {
            Response::json(['success' => false, 'message' => 'مصوبه یافت نشد.'], 404);
            return;
        }
        Response::json(['success' => true, 'data' => $res]);
    }

    /**
     * GET /api/council-suggestions?cityId=&commission=&q=
     */
    public function getSuggestions(?array $user = null): void
    {
        $cityId = isset($_GET['cityId']) && is_numeric($_GET['cityId']) ? (int)$_GET['cityId'] : null;
        $commission = isset($_GET['commission']) ? (string)$_GET['commission'] : null;
        $q = isset($_GET['q']) ? (string)$_GET['q'] : null;
        $userId = $user ? (int)$user['id'] : null;

        $council = null;
        if ($cityId) {
            $council = $this->model->getCouncilByCityId($cityId);
        }
        if (!$council && $user && !empty($user['city_id'])) {
            $council = $this->model->getCouncilByCityId((int)$user['city_id']);
        }
        if (!$council) {
            $council = $this->model->getDefaultTehranCouncil();
        }

        if (!$council) {
            Response::json(['success' => true, 'data' => []]);
            return;
        }

        $suggestions = $this->model->getCouncilSuggestions((int)$council['id'], $commission, $q, $userId);
        Response::json([
            'success' => true,
            'council' => [
                'id' => $council['id'],
                'city_name' => $council['city_name'],
                'term_label' => $council['term_label'],
            ],
            'data' => $suggestions,
        ]);
    }

    /**
     * GET /api/council-suggestions/{id}
     */
    public function getSuggestion(int $id, ?array $user = null): void
    {
        $userId = $user ? (int)$user['id'] : null;
        $sug = $this->model->getCouncilSuggestionById($id, $userId);
        if (!$sug) {
            Response::json(['success' => false, 'message' => 'پیشنهاد شهری یافت نشد.'], 404);
            return;
        }
        Response::json(['success' => true, 'data' => $sug]);
    }

    private function resolveCouncil(?int $councilId, ?int $cityId, ?array $user): ?array
    {
        if ($councilId && $councilId > 0) {
            $c = $this->model->getCouncilById($councilId);
            if ($c) {
                return $c;
            }
            // اگر با council_id یافت نشد، شاید شناسه ارسال‌شده شناسه شهر (city_id) باشد
            $c = $this->model->getCouncilByCityId($councilId);
            if ($c) {
                return $c;
            }
        }

        if ($cityId && $cityId > 0) {
            $c = $this->model->getCouncilByCityId($cityId);
            if ($c) {
                return $c;
            }
        }

        if ($user && !empty($user['city_id'])) {
            $c = $this->model->getCouncilByCityId((int)$user['city_id']);
            if ($c) {
                return $c;
            }
        }

        return $this->model->getDefaultTehranCouncil();
    }

    /**
     * POST /api/council-suggestions
     */
    public function createSuggestion(array $user): void
    {
        $body = (array)json_decode(file_get_contents('php://input'), true);
        if (empty($body['title']) || empty($body['description'])) {
            Response::json(['success' => false, 'message' => 'عنوان و شرح پیشنهاد الزامی است.'], 422);
            return;
        }

        $rawCouncilId = isset($body['council_id']) && is_numeric($body['council_id']) ? (int)$body['council_id'] : null;
        $rawCityId = isset($body['city_id']) && is_numeric($body['city_id']) ? (int)$body['city_id'] : null;

        $council = $this->resolveCouncil($rawCouncilId, $rawCityId, $user);
        if (!$council) {
            Response::json(['success' => false, 'message' => 'شورای شهر مربوطه یافت نشد.'], 422);
            return;
        }

        $councilId = (int)$council['id'];

        $data = [
            'council_id' => $councilId,
            'author_id' => (int)$user['id'],
            'commission_id' => isset($body['commission_id']) && is_numeric($body['commission_id']) ? (int)$body['commission_id'] : null,
            'commission_title' => trim((string)($body['commission_title'] ?? '')),
            'district' => trim((string)($body['district'] ?? '')),
            'title' => trim((string)$body['title']),
            'description' => trim((string)$body['description']),
            'status' => 'under_review',
        ];

        try {
            $id = $this->model->createCouncilSuggestion($data);
            Response::json([
                'success' => true,
                'id' => $id,
                'council_id' => $councilId,
                'city_name' => $council['city_name'] ?? null,
                'message' => 'پیشنهاد شما برای بررسی در شورای شهر ثبت شد.',
            ]);
        } catch (\Throwable $e) {
            Response::json([
                'success' => false,
                'message' => 'خطا در ثبت پیشنهاد: ' . $e->getMessage(),
            ], 500);
        }
    }

    /**
     * POST /api/council-suggestions/{id}/support
     */
    public function supportSuggestion(array $user, int $id): void
    {
        $ok = $this->model->supportCouncilSuggestion($id, (int)$user['id']);
        Response::json(['success' => $ok]);
    }

    /**
     * DELETE /api/council-suggestions/{id}/support
     */
    public function unsupportSuggestion(array $user, int $id): void
    {
        $ok = $this->model->unsupportCouncilSuggestion($id, (int)$user['id']);
        Response::json(['success' => $ok]);
    }

    // --- Admin Endpoints ---
    public function adminListCouncils(): void
    {
        $q = isset($_GET['q']) ? trim((string)$_GET['q']) : null;
        $list = $this->model->listAllCouncils($q);
        Response::json(['success' => true, 'data' => $list]);
    }

    public function adminSearchCities(): void
    {
        $q = isset($_GET['q']) ? trim((string)$_GET['q']) : '';
        $list = $this->model->searchCities($q);
        Response::json(['success' => true, 'data' => $list]);
    }

    public function adminGetCouncilByCityId(int $cityId): void
    {
        $council = $this->model->getCouncilByCityId($cityId);
        if (!$council) {
            Response::json(['success' => false, 'message' => 'شهر مورد نظر یافت نشد.'], 404);
            return;
        }
        $councilId = (int)$council['id'];
        $commissions = $this->model->getCouncilCommissions($councilId);
        $members = $this->model->getMembers($councilId);
        $resolutions = $this->model->getResolutions($councilId);
        $stats = $this->model->getDynamicStats($councilId, count($commissions));

        Response::json([
            'success' => true,
            'data' => [
                'council' => $council,
                'commissions' => $commissions,
                'members' => $members,
                'resolutions' => $resolutions,
                'stats' => $stats,
            ],
        ]);
    }

    public function adminGetProvinces(): void
    {
        $list = $this->model->getProvinces();
        Response::json(['success' => true, 'data' => $list]);
    }

    public function adminGetCitiesByProvince(int $provinceId): void
    {
        $list = $this->model->getCitiesByProvince($provinceId);
        Response::json(['success' => true, 'data' => $list]);
    }

    public function adminCreateCouncil(): void
    {
        $body = (array)json_decode(file_get_contents('php://input'), true);
        if (empty($body['city_id']) || empty($body['city_name'])) {
            Response::json(['success' => false, 'message' => 'شناسه و نام شهر الزامی است.'], 422);
            return;
        }
        $id = $this->model->createCouncil($body);
        Response::json(['success' => true, 'id' => $id]);
    }

    public function adminUpdateCouncil(int $id): void
    {
        $body = (array)json_decode(file_get_contents('php://input'), true);
        $ok = $this->model->updateCouncil($id, $body);
        Response::json(['success' => $ok]);
    }

    public function adminDeleteCouncil(int $id): void
    {
        $ok = $this->model->deleteCouncil($id);
        Response::json(['success' => $ok]);
    }

    private function saveUploadedPhoto(array $file): ?string
    {
        if (($file['error'] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_OK) {
            return null;
        }

        $tmpPath = (string)($file['tmp_name'] ?? '');
        if ($tmpPath === '' || !is_uploaded_file($tmpPath)) {
            return null;
        }

        $maxBytes = 5 * 1024 * 1024;
        if ((int)($file['size'] ?? 0) > $maxBytes) {
            return null;
        }

        $finfo = new \finfo(FILEINFO_MIME_TYPE);
        $mime = $finfo->file($tmpPath) ?: '';
        $ext = match ($mime) {
            'image/jpeg' => 'jpg',
            'image/png' => 'png',
            'image/webp' => 'webp',
            default => null,
        };
        if (!$ext) {
            return null;
        }

        $uploadDir = dirname(__DIR__, 2) . '/uploads/avatars';
        if (!is_dir($uploadDir) && !mkdir($uploadDir, 0775, true) && !is_dir($uploadDir)) {
            return null;
        }

        $filename = 'council_member_' . time() . '_' . bin2hex(random_bytes(4)) . '.' . $ext;
        $target = $uploadDir . DIRECTORY_SEPARATOR . $filename;
        if (!move_uploaded_file($tmpPath, $target)) {
            return null;
        }

        $baseUrl = rtrim((string)($this->config['public']['base_url'] ?? ''), '/');
        if ($baseUrl === '') {
            return '/uploads/avatars/' . $filename;
        }
        return $baseUrl . '/uploads/avatars/' . $filename;
    }

    public function adminCreateMember(): void
    {
        $contentType = (string)($_SERVER['CONTENT_TYPE'] ?? $_SERVER['HTTP_CONTENT_TYPE'] ?? '');
        $isMultipart = str_contains(strtolower($contentType), 'multipart/form-data');
        $body = $isMultipart ? ($_POST ?: []) : (array)json_decode(file_get_contents('php://input'), true);

        if (empty($body['council_id']) && !empty($body['city_id'])) {
            $council = $this->model->getCouncilByCityId((int)$body['city_id']);
            if ($council) {
                $body['council_id'] = (int)$council['id'];
            }
        }
        if (empty($body['council_id']) || empty($body['full_name'])) {
            Response::json(['success' => false, 'message' => 'انتخاب شهر و نام عضو الزامی است.'], 422);
            return;
        }

        $photoFile = $_FILES['avatar'] ?? $_FILES['photo'] ?? $_FILES['photo_file'] ?? null;
        if (is_array($photoFile) && ($photoFile['error'] ?? UPLOAD_ERR_NO_FILE) === UPLOAD_ERR_OK) {
            $uploadedUrl = $this->saveUploadedPhoto($photoFile);
            if ($uploadedUrl) {
                $body['photo_url'] = $uploadedUrl;
            }
        }

        try {
            $result = $this->model->createMemberWithAccount($body);
            Response::json([
                'success' => true,
                'id' => $result['id'],
                'user_id' => $result['user_id'] ?? null,
                'council_id' => $result['council_id'],
                'city_id' => $body['city_id'] ?? null,
                'photo_url' => $body['photo_url'] ?? null,
                'credentials' => $result['credentials'] ?? null,
            ]);
        } catch (\RuntimeException $e) {
            $msg = match ($e->getMessage()) {
                'INVALID_USERNAME' => 'نام کاربری وارد شده نامعتبر است (حداقل ۳ نویسه، حروف انگلیسی، اعداد یا زیرخط).',
                'USERNAME_TAKEN' => 'این نام کاربری قبلاً توسط کاربر دیگری ثبت شده است.',
                'INVALID_PHONE' => 'شماره همراه وارد شده نامعتبر است (فرمت ۰۹xxxxxxxxx).',
                'PHONE_TAKEN' => 'این شماره همراه قبلاً در سیستم ثبت شده است.',
                'INVALID_PASSWORD' => 'رمز عبور باید حداقل ۶ نویسه باشد.',
                'FULL_NAME_REQUIRED' => 'نام و نام خانوادگی عضو الزامی است.',
                default => 'خطا در ثبت حساب کاربری عضو شورا: ' . $e->getMessage(),
            };
            Response::json(['success' => false, 'message' => $msg], 422);
        } catch (\Throwable $t) {
            Response::json(['success' => false, 'message' => 'خطای سرور: ' . $t->getMessage()], 500);
        }
    }

    public function adminUpdateMember(int $id): void
    {
        $contentType = (string)($_SERVER['CONTENT_TYPE'] ?? $_SERVER['HTTP_CONTENT_TYPE'] ?? '');
        $isMultipart = str_contains(strtolower($contentType), 'multipart/form-data');
        $body = $isMultipart ? ($_POST ?: []) : (array)json_decode(file_get_contents('php://input'), true);

        if (empty($body['council_id']) && !empty($body['city_id'])) {
            $council = $this->model->getCouncilByCityId((int)$body['city_id']);
            if ($council) {
                $body['council_id'] = (int)$council['id'];
            }
        }

        $photoFile = $_FILES['avatar'] ?? $_FILES['photo'] ?? $_FILES['photo_file'] ?? null;
        if (is_array($photoFile) && ($photoFile['error'] ?? UPLOAD_ERR_NO_FILE) === UPLOAD_ERR_OK) {
            $uploadedUrl = $this->saveUploadedPhoto($photoFile);
            if ($uploadedUrl) {
                $body['photo_url'] = $uploadedUrl;
            }
        }

        try {
            $ok = $this->model->updateMemberWithAccount($id, $body);
            Response::json(['success' => $ok]);
        } catch (\RuntimeException $e) {
            $msg = match ($e->getMessage()) {
                'MEMBER_NOT_FOUND' => 'عضو شورا یافت نشد.',
                'INVALID_USERNAME' => 'نام کاربری نامعتبر است.',
                'USERNAME_TAKEN' => 'این نام کاربری قبلاً ثبت شده است.',
                'INVALID_PHONE' => 'شماره همراه نامعتبر است.',
                'PHONE_TAKEN' => 'این شماره همراه قبلاً ثبت شده است.',
                'INVALID_PASSWORD' => 'رمز عبور باید حداقل ۶ نویسه باشد.',
                default => 'خطا در ویرایش عضو شورا: ' . $e->getMessage(),
            };
            Response::json(['success' => false, 'message' => $msg], 422);
        } catch (\Throwable $t) {
            Response::json(['success' => false, 'message' => 'خطای سرور: ' . $t->getMessage()], 500);
        }
    }

    public function adminDeleteMember(int $id): void
    {
        $ok = $this->model->deleteMember($id);
        Response::json(['success' => $ok]);
    }

    public function adminCreateResolution(): void
    {
        $body = (array)json_decode(file_get_contents('php://input'), true);
        if (empty($body['council_id']) && !empty($body['city_id'])) {
            $council = $this->model->getCouncilByCityId((int)$body['city_id']);
            if ($council) {
                $body['council_id'] = (int)$council['id'];
            }
        }
        if (empty($body['council_id']) || empty($body['title']) || empty($body['summary'])) {
            Response::json(['success' => false, 'message' => 'شناسه شورا، عنوان و خلاصه مصوبه الزامی است.'], 422);
            return;
        }
        $id = $this->model->createResolution($body);
        Response::json(['success' => true, 'id' => $id]);
    }

    public function adminGetResolutionDetail(int $id): void
    {
        $res = $this->model->getResolutionById($id);
        if (!$res) {
            Response::json(['success' => false, 'message' => 'مصوبه مورد نظر یافت نشد.'], 404);
            return;
        }
        Response::json(['success' => true, 'data' => $res]);
    }

    public function adminUpdateResolution(int $id): void
    {
        $body = (array)json_decode(file_get_contents('php://input'), true);
        $ok = $this->model->updateResolution($id, $body);
        Response::json(['success' => $ok]);
    }

    public function adminDeleteResolution(int $id): void
    {
        $ok = $this->model->deleteResolution($id);
        Response::json(['success' => $ok]);
    }

    public function adminAddTimelineStep(int $resolutionId): void
    {
        $body = (array)json_decode(file_get_contents('php://input'), true);
        if (empty($body['step_title'])) {
            Response::json(['success' => false, 'message' => 'عنوان مرحله روند کار الزامی است.'], 422);
            return;
        }
        $id = $this->model->addResolutionTimelineStep($resolutionId, $body);
        Response::json(['success' => true, 'id' => $id]);
    }

    public function adminDeleteTimelineStep(int $stepId): void
    {
        $ok = $this->model->deleteResolutionTimelineStep($stepId);
        Response::json(['success' => $ok]);
    }

    public function adminAddReport(int $resolutionId): void
    {
        $body = (array)json_decode(file_get_contents('php://input'), true);
        if (empty($body['title']) || empty($body['report_text'])) {
            Response::json(['success' => false, 'message' => 'عنوان و متن گزارش الزامی است.'], 422);
            return;
        }
        $id = $this->model->addResolutionReport($resolutionId, $body);
        Response::json(['success' => true, 'id' => $id]);
    }

    public function adminDeleteReport(int $reportId): void
    {
        $ok = $this->model->deleteResolutionReport($reportId);
        Response::json(['success' => $ok]);
    }

    public function adminSeedTehran(): void
    {
        ob_start();
        require dirname(__DIR__, 2) . '/tools/migrate_city_council.php';
        ob_end_clean();
        Response::json(['success' => true, 'message' => 'سید داده‌های شورای تهران با موفقیت انجام شد.']);
    }
}
