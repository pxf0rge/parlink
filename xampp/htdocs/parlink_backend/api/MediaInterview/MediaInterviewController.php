<?php

declare(strict_types=1);

namespace Parlink\Api\MediaInterview;

use Parlink\Core\Response;
use Parlink\Services\MediaInterviewService;
use Parlink\Utils\Request;
use RuntimeException;

/**
 * مصاحبه/دیدار رسانه‌ها با نماینده — درخواست، تأیید، زمان‌بندی و انتشار.
 */
final class MediaInterviewController
{
    public function __construct(private readonly MediaInterviewService $interviews)
    {
    }

    public function create(array $user): void
    {
        try {
            Response::success([
                'request' => $this->interviews->createRequest((int) $user['id'], Request::jsonBody()),
            ], 201);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function my(array $user): void
    {
        try {
            Response::success(['requests' => $this->interviews->myRequests((int) $user['id'])]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    /** صف رسانه‌ها برای نماینده / مسئول دفتر. */
    public function repInbox(array $user): void
    {
        try {
            $this->ensureOffice($user);
            Response::success(['requests' => $this->interviews->officeInbox($user)]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function review(array $user, string $id): void
    {
        try {
            $this->ensureOffice($user);
            Response::success([
                'request' => $this->interviews->officeReview($user, (int) $id, Request::jsonBody()),
            ]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    /** انتشار مصاحبه توسط رسانه — فقط پس از تأیید نماینده. */
    public function publish(array $user, string $id): void
    {
        try {
            Response::success([
                'request' => $this->interviews->publishByMedia((int) $user['id'], (int) $id, Request::jsonBody()),
            ]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    /** مصاحبه‌های منتشرشده — عمومی. */
    public function published(): void
    {
        try {
            Response::success(['interviews' => $this->interviews->publishedInterviews()]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    private function ensureOffice(array $user): void
    {
        $role = (string) ($user['role'] ?? '');
        if (!in_array($role, ['representative', 'council_member', 'office_chief', 'admin'], true)) {
            Response::error('FORBIDDEN', 'این بخش مخصوص دفتر نماینده است.', 403);
        }
    }

    private function fail(RuntimeException $e): void
    {
        $map = [
            'MEDIA_NOT_FOUND' => [404, 'ابتدا حساب رسانه ثبت کنید.'],
            'MEDIA_NOT_VERIFIED' => [400, 'رسانه شما هنوز تأیید نشده است.'],
            'REP_NOT_SELECTED' => [422, 'نماینده موردنظر را انتخاب کنید.'],
            'INTERVIEW_ACTIVE_EXISTS' => [409, 'شما در حال حاضر یک درخواست مصاحبه فعال دارید. تا زمان تعیین تکلیف آن، امکان ثبت درخواست جدید وجود ندارد.'],
            'INTERVIEW_INVALID_TYPE' => [422, 'نوع مصاحبه معتبر نیست.'],
            'INTERVIEW_NOT_FOUND' => [404, 'درخواست مصاحبه یافت نشد.'],
            'INTERVIEW_INVALID_STATUS' => [400, 'وضعیت درخواستی معتبر نیست.'],
            'INTERVIEW_NOT_APPROVED' => [400, 'پس از تأیید نماینده می‌توانید مصاحبه را منتشر کنید.'],
            'REJECT_REASON_REQUIRED' => [422, 'برای رد درخواست، ذکر دلیل الزامی است.'],
            'VALIDATION_EMPTY' => [422, 'متن نمی‌تواند خالی باشد.'],
            'FORBIDDEN' => [403, 'دسترسی مجاز نیست.'],
        ];
        [$status, $message] = $map[$e->getMessage()] ?? [400, 'درخواست ناموفق بود.'];
        Response::error($e->getMessage(), $message, $status);
    }
}
