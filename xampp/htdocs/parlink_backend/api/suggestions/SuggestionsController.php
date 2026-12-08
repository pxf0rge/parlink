<?php

declare(strict_types=1);

namespace Parlink\Api\Suggestions;

use Parlink\Core\Response;
use Parlink\Services\SuggestionService;
use Parlink\Services\ValidationException;
use Parlink\Utils\Request;
use RuntimeException;

final class SuggestionsController
{
    public function __construct(private readonly SuggestionService $suggestions)
    {
    }

    public function create(array $user): void
    {
        try {
            Response::success($this->suggestions->create((int) $user['id'], Request::jsonBody()));
        } catch (ValidationException $e) {
            Response::error($e->errorCode(), 'Validation failed.', 422, $e->errors());
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function upload(array $user): void
    {
        try {
            $file = $_FILES['file'] ?? $_FILES['attachment'] ?? [];
            Response::success([
                'attachment' => $this->suggestions->uploadAttachment((int) $user['id'], $file),
            ]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    /**
     * فهرست پیشنهادهای منتشرشده — عمومی (برای شهروندان و نمایندگان).
     * نمایندگان از همین خروجی «پیشنهادهای مورد توجه مردم» را می‌بینند.
     */
    public function list(?array $user = null): void
    {
        try {
            $viewerId = $user === null ? null : (int) $user['id'];
            $viewerId = $user === null ? null : (int) $user['id'];
            $repViewerId = null;
            if ($user !== null) {
                $role = (string) ($user['role'] ?? '');
                if ($role === 'representative') {
                    $repViewerId = (int) $user['id'];
                } elseif ($role === 'office_chief' && !empty($user['supervisor_user_id'])) {
                    $repViewerId = (int) $user['supervisor_user_id'];
                }
            }
            Response::success(['suggestions' => $this->suggestions->list($viewerId, true, 60, $repViewerId)]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    /** پیشنهادهای خود کاربر — برای «پیگیری پیشنهاد» در اپ شهروندان. */
    public function mine(array $user): void
    {
        try {
            Response::success([
                'suggestions' => $this->suggestions->listMine((int) $user['id'], 50),
            ]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function show(?array $user, string $id): void
    {
        try {
            $viewerId = $user === null ? null : (int) $user['id'];
            Response::success(['suggestion' => $this->suggestions->show((int) $id, $viewerId)]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function support(array $user, string $id): void
    {
        try {
            Response::success([
                'suggestion' => $this->suggestions->setSupport((int) $user['id'], (int) $id, true),
            ]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function unsupport(array $user, string $id): void
    {
        try {
            Response::success([
                'suggestion' => $this->suggestions->setSupport((int) $user['id'], (int) $id, false),
            ]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    /** فهرست پیشنهادهای حمایت‌شده توسط کاربر جاری */
    public function supported(array $user): void
    {
        try {
            Response::success([
                'suggestions' => $this->suggestions->listSupported((int) $user['id']),
            ]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    /** فهرست پیشنهادهای ذخیره‌شده توسط کاربر جاری */
    public function saved(array $user): void
    {
        try {
            Response::success([
                'suggestions' => $this->suggestions->listSaved((int) $user['id']),
            ]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    /** ذخیره / نشان کردن پیشنهاد */
    public function save(array $user, string $id): void
    {
        try {
            Response::success([
                'result' => $this->suggestions->setSave((int) $user['id'], (int) $id, true),
            ]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    /** لغو ذخیره پیشنهاد */
    public function unsave(array $user, string $id): void
    {
        try {
            Response::success([
                'result' => $this->suggestions->setSave((int) $user['id'], (int) $id, false),
            ]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    /** رسیدگی نماینده به پیشنهاد منتشرشده (وضعیت دفتر، پاسخ رسمی، تایم‌لاین). */
    public function review(array $user, string $id): void
    {
        try {
            Response::success([
                'suggestion' => $this->suggestions->reviewByRepresentative(
                    (int) $user['id'],
                    (int) $id,
                    Request::jsonBody()
                ),
            ]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    /** ارسال توضیحات و پیوست تکمیلی توسط شهروند برای رفع نقص. */
    public function clarify(array $user, string $id): void
    {
        try {
            $body = Request::jsonBody();
            $answer = trim((string) ($body['answer'] ?? $body['clarificationAnswer'] ?? $body['description'] ?? ''));
            $attachmentUrl = isset($body['attachmentUrl']) ? trim((string) $body['attachmentUrl']) : null;
            $attachmentName = isset($body['attachmentName']) ? trim((string) $body['attachmentName']) : null;
            if ($answer === '') {
                Response::error('VALIDATION_FAILED', 'توضیحات تکمیلی الزامی است.', 422);
                return;
            }
            Response::success([
                'suggestion' => $this->suggestions->answerClarification((int) $user['id'], (int) $id, $answer, $attachmentUrl, $attachmentName),
            ]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    /** دریافت فهرست نظرات و پیام‌های گفت‌وگوی پیشنهاد */
    public function listComments(string $id): void
    {
        try {
            $comments = $this->suggestions->listComments((int) $id);
            Response::success([
                'comments' => $comments,
            ]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    /** ارسال نظر جدید در گفت‌وگوی پیشنهاد */
    public function addComment(array $user, string $id): void
    {
        try {
            $body = Request::jsonBody();
            $text = trim((string) ($body['body'] ?? $body['comment'] ?? $body['message'] ?? ''));
            $parentId = isset($body['parentCommentId']) && is_numeric($body['parentCommentId']) ? (int) $body['parentCommentId'] : null;
            if ($text === '') {
                Response::error('VALIDATION_FAILED', 'متن نظر الزامی است.', 422);
                return;
            }
            $created = $this->suggestions->addComment((int) $user['id'], (int) $id, $text, $parentId);
            Response::success([
                'comment' => $created,
            ]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    private function fail(RuntimeException $e): void
    {
        $map = [
            'USER_NOT_FOUND' => [404, 'کاربر یافت نشد.'],
            'PROVINCE_REQUIRED' => [400, 'برای انتشار در شبکه افراد، استان و شهر لازم است.'],
            'SUGGESTION_NOT_FOUND' => [404, 'پیشنهاد یافت نشد.'],
            'SUGGESTION_NOT_APPROVED' => [400, 'امکان حمایت از پیشنهاد پیش از تأیید وجود ندارد.'],
            'VOTE_LOCKED' => [400, 'امکان تغییر رأی پس از ثبت وجود ندارد.'],
            'FORBIDDEN' => [403, 'دسترسی مجاز نیست.'],
            'INVALID_STATUS' => [400, 'وضعیت رسیدگی معتبر نیست.'],
            'ATTACHMENT_UPLOAD_FAILED' => [500, 'بارگذاری فایل ناموفق بود.'],
            'ATTACHMENT_INVALID_FILE' => [400, 'فایل نامعتبر است.'],
            'ATTACHMENT_FILE_TOO_LARGE' => [413, 'حجم فایل بیشتر از حد مجاز (حداکثر ۲۵ مگابایت) است.'],
            'ATTACHMENT_INVALID_TYPE' => [415, 'فرمت فایل مجاز نیست (فقط تصاویر JPG, PNG, WEBP یا اسناد PDF و Word).'],
            'SERVER_ERROR' => [500, 'خطای سرور.'],
        ];
        [$status, $message] = $map[$e->getMessage()] ?? [400, 'درخواست ناموفق بود.'];
        Response::error($e->getMessage(), $message, $status);
    }
}
