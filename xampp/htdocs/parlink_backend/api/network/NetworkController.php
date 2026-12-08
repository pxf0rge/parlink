<?php

declare(strict_types=1);

namespace Parlink\Api\Network;

use Parlink\Core\Response;
use Parlink\Services\NetworkService;
use Parlink\Services\ValidationException;
use Parlink\Utils\Request;
use RuntimeException;

final class NetworkController
{
    public function __construct(private readonly NetworkService $network)
    {
    }

    public function room(array $user): void
    {
        try {
            Response::success($this->network->getRoomForUser((int) $user['id']));
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function messages(array $user): void
    {
        try {
            $beforeId = isset($_GET['beforeId']) ? (int) $_GET['beforeId'] : null;
            $afterId = isset($_GET['afterId']) ? (int) $_GET['afterId'] : null;
            $limit = isset($_GET['limit']) ? (int) $_GET['limit'] : 30;
            Response::success($this->network->listMessages((int) $user['id'], $beforeId, $afterId, $limit));
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function sendText(array $user): void
    {
        try {
            Response::success($this->network->sendText((int) $user['id'], Request::jsonBody()));
        } catch (ValidationException $e) {
            Response::error($e->errorCode(), 'Validation failed.', 422, $e->errors());
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function sendImage(array $user): void
    {
        try {
            $replyToId = isset($_POST['replyToId']) && $_POST['replyToId'] !== ''
                ? (int) $_POST['replyToId']
                : null;
            $caption = isset($_POST['caption']) ? (string) $_POST['caption'] : null;
            Response::success($this->network->sendImage(
                (int) $user['id'],
                $_FILES['image'] ?? [],
                $replyToId,
                $caption
            ));
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function sendPoll(array $user): void
    {
        try {
            Response::success($this->network->sendPoll((int) $user['id'], Request::jsonBody()));
        } catch (ValidationException $e) {
            Response::error($e->errorCode(), 'Validation failed.', 422, $e->errors());
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function react(array $user, string $id): void
    {
        try {
            $body = Request::jsonBody();
            $value = array_key_exists('value', $body) ? $body['value'] : null;
            if ($value === '') {
                $value = null;
            }
            Response::success($this->network->react((int) $user['id'], (int) $id, $value !== null ? (string) $value : null));
        } catch (ValidationException $e) {
            Response::error($e->errorCode(), 'Validation failed.', 422, $e->errors());
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function votePoll(array $user, string $id): void
    {
        try {
            $body = Request::jsonBody();
            $optionId = (int) ($body['optionId'] ?? 0);
            Response::success($this->network->votePoll((int) $user['id'], (int) $id, $optionId));
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    // ---- شبکه نمایندگان (جدا از شبکه افراد شهروندان) ----

    public function repRoom(array $user): void
    {
        try {
            Response::success($this->network->getRoomForUser(
                (int) $user['id'],
                \Parlink\Models\NetworkRoom::AUDIENCE_REPRESENTATIVE
            ));
        } catch (RuntimeException $e) {
            $this->handle($e, true);
        }
    }

    public function repMessages(array $user): void
    {
        try {
            $beforeId = isset($_GET['beforeId']) ? (int) $_GET['beforeId'] : null;
            $afterId = isset($_GET['afterId']) ? (int) $_GET['afterId'] : null;
            $limit = isset($_GET['limit']) ? (int) $_GET['limit'] : 30;
            Response::success($this->network->listMessages(
                (int) $user['id'],
                $beforeId,
                $afterId,
                $limit,
                \Parlink\Models\NetworkRoom::AUDIENCE_REPRESENTATIVE
            ));
        } catch (RuntimeException $e) {
            $this->handle($e, true);
        }
    }

    public function repSendText(array $user): void
    {
        try {
            Response::success($this->network->sendText(
                (int) $user['id'],
                Request::jsonBody(),
                \Parlink\Models\NetworkRoom::AUDIENCE_REPRESENTATIVE
            ));
        } catch (ValidationException $e) {
            Response::error($e->errorCode(), 'Validation failed.', 422, $e->errors());
        } catch (RuntimeException $e) {
            $this->handle($e, true);
        }
    }

    public function repSendImage(array $user): void
    {
        try {
            $replyToId = isset($_POST['replyToId']) && $_POST['replyToId'] !== ''
                ? (int) $_POST['replyToId']
                : null;
            $caption = isset($_POST['caption']) ? (string) $_POST['caption'] : null;
            Response::success($this->network->sendImage(
                (int) $user['id'],
                $_FILES['image'] ?? [],
                $replyToId,
                $caption,
                \Parlink\Models\NetworkRoom::AUDIENCE_REPRESENTATIVE
            ));
        } catch (RuntimeException $e) {
            $this->handle($e, true);
        }
    }

    public function repSendPoll(array $user): void
    {
        try {
            Response::success($this->network->sendPoll(
                (int) $user['id'],
                Request::jsonBody(),
                \Parlink\Models\NetworkRoom::AUDIENCE_REPRESENTATIVE
            ));
        } catch (ValidationException $e) {
            Response::error($e->errorCode(), 'Validation failed.', 422, $e->errors());
        } catch (RuntimeException $e) {
            $this->handle($e, true);
        }
    }

    public function repReact(array $user, string $id): void
    {
        try {
            $body = Request::jsonBody();
            $value = array_key_exists('value', $body) ? $body['value'] : null;
            if ($value === '') {
                $value = null;
            }
            Response::success($this->network->react(
                (int) $user['id'],
                (int) $id,
                $value !== null ? (string) $value : null,
                \Parlink\Models\NetworkRoom::AUDIENCE_REPRESENTATIVE
            ));
        } catch (ValidationException $e) {
            Response::error($e->errorCode(), 'Validation failed.', 422, $e->errors());
        } catch (RuntimeException $e) {
            $this->handle($e, true);
        }
    }

    public function repVotePoll(array $user, string $id): void
    {
        try {
            $body = Request::jsonBody();
            $optionId = (int) ($body['optionId'] ?? 0);
            Response::success($this->network->votePoll(
                (int) $user['id'],
                (int) $id,
                $optionId,
                \Parlink\Models\NetworkRoom::AUDIENCE_REPRESENTATIVE
            ));
        } catch (RuntimeException $e) {
            $this->handle($e, true);
        }
    }

    private function handle(RuntimeException $e, bool $forReps = false): void
    {
        $provinceMsg = $forReps
            ? 'برای ورود به گفتگوی نمایندگان، استان و شهر حساب باید در پنل ادمین تنظیم شده باشد.'
            : 'برای ورود به شبکه افراد، ابتدا استان و شهر خود را در پروفایل تکمیل کنید.';
        $map = [
            'USER_NOT_FOUND' => [404, 'کاربر یافت نشد.'],
            'PROVINCE_REQUIRED' => [400, $provinceMsg],
            'PROVINCE_NOT_FOUND' => [404, 'استان یافت نشد.'],
            'MESSAGE_NOT_FOUND' => [404, 'پیام یافت نشد.'],
            'REPLY_NOT_FOUND' => [400, 'پیام پاسخ‌داده‌شده معتبر نیست.'],
            'POLL_NOT_FOUND' => [404, 'نظرسنجی یافت نشد.'],
            'POLL_OPTION_NOT_FOUND' => [400, 'گزینه نظرسنجی معتبر نیست.'],
            'SUGGESTION_NOT_FOUND' => [404, 'پیشنهاد یافت نشد.'],
            'FORBIDDEN' => [403, 'دسترسی مجاز نیست.'],
            'IMAGE_UPLOAD_FAILED' => [400, 'آپلود تصویر ناموفق بود.'],
            'IMAGE_TOO_LARGE' => [400, 'حجم تصویر بیش از ۸ مگابایت است.'],
            'IMAGE_INVALID_TYPE' => [400, 'فرمت تصویر مجاز نیست.'],
            'SERVER_ERROR' => [500, 'خطای سرور.'],
        ];
        [$status, $message] = $map[$e->getMessage()] ?? [400, 'درخواست ناموفق بود.'];
        Response::error($e->getMessage(), $message, $status);
    }
}
