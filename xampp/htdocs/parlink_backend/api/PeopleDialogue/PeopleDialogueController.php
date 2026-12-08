<?php

declare(strict_types=1);

namespace Parlink\Api\PeopleDialogue;

use Parlink\Core\Response;
use Parlink\Services\PeopleDialogueService;
use Parlink\Utils\Request;
use RuntimeException;

final class PeopleDialogueController
{
    public function __construct(private readonly PeopleDialogueService $service)
    {
    }

    public function topics(array $user): void
    {
        try {
            $scope = isset($_GET['scope']) && is_string($_GET['scope']) ? trim($_GET['scope']) : null;
            Response::success(['topics' => $this->service->topics($scope)]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function feed(array $user): void
    {
        try {
            Response::success($this->service->feed((int) $user['id'], $_GET));
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function myActivity(array $user): void
    {
        try {
            Response::success($this->service->myActivity((int) $user['id'], $_GET));
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function show(array $user, string $id): void
    {
        try {
            Response::success($this->service->getPost((int) $user['id'], (int) $id));
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function create(array $user): void
    {
        try {
            Response::success($this->service->createPost((int) $user['id'], Request::jsonBody()));
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function update(array $user, string $id): void
    {
        try {
            Response::success($this->service->updatePost((int) $user['id'], (int) $id, Request::jsonBody()));
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function publish(array $user, string $id): void
    {
        try {
            Response::success($this->service->publishPost((int) $user['id'], (int) $id));
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function uploadImage(array $user, string $id): void
    {
        try {
            Response::success($this->service->uploadImage((int) $user['id'], (int) $id, $_FILES['image'] ?? []));
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function reply(array $user, string $id): void
    {
        try {
            Response::success($this->service->addReply((int) $user['id'], (int) $id, Request::jsonBody()));
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function save(array $user, string $id): void
    {
        try {
            Response::success($this->service->toggleSave((int) $user['id'], (int) $id));
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function followPost(array $user, string $id): void
    {
        try {
            $body = Request::jsonBody();
            $follow = ($body['follow'] ?? true) !== false;
            Response::success($this->service->followPost((int) $user['id'], (int) $id, $follow));
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function followTopic(array $user, string $id): void
    {
        try {
            $body = Request::jsonBody();
            $follow = ($body['follow'] ?? true) !== false;
            Response::success($this->service->followTopic((int) $user['id'], (int) $id, $follow));
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function report(array $user, string $id): void
    {
        try {
            Response::success($this->service->reportPost((int) $user['id'], (int) $id, Request::jsonBody()));
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function appeal(array $user, string $id): void
    {
        try {
            Response::success($this->service->appealPost((int) $user['id'], (int) $id, Request::jsonBody()));
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function convertToSuggestion(array $user, string $id): void
    {
        try {
            Response::success($this->service->convertToSuggestion((int) $user['id'], (int) $id, Request::jsonBody()));
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function votePoll(array $user, string $id): void
    {
        try {
            $body = Request::jsonBody();
            Response::success($this->service->votePoll(
                (int) $user['id'],
                (int) $id,
                (int) ($body['optionId'] ?? 0)
            ));
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function adminNeedsEdit(array $user, string $id): void
    {
        try {
            Response::success($this->service->adminSetNeedsEdit((int) $user['id'], (int) $id, Request::jsonBody()));
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function adminReports(array $user): void
    {
        try {
            Response::success($this->service->adminListReports());
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    private function fail(RuntimeException $e): void
    {
        $map = [
            'POST_NOT_FOUND' => [404, 'پست یافت نشد.'],
            'TOPIC_NOT_FOUND' => [404, 'موضوع یافت نشد.'],
            'REPLY_NOT_FOUND' => [404, 'پاسخ یافت نشد.'],
            'POLL_NOT_FOUND' => [404, 'نظرسنجی یافت نشد.'],
            'TITLE_REQUIRED' => [422, 'عنوان را وارد کنید.'],
            'BODY_REQUIRED' => [422, 'متن را وارد کنید.'],
            'VALIDATION_EMPTY' => [422, 'فیلدهای ضروری خالی است.'],
            'INVALID_REASON' => [422, 'علت گزارش نامعتبر است.'],
            'EXPLANATION_REQUIRED' => [422, 'توضیح را بنویسید.'],
            'APPEAL_NOT_ALLOWED' => [400, 'برای این پست درخواست بازبینی ممکن نیست.'],
            'SUMMARY_REQUIRED' => [422, 'جمع‌بندی را بنویسید.'],
            'REASON_REQUIRED' => [422, 'دلیل بررسی لازم است.'],
            'IMAGE_UPLOAD_FAILED' => [400, 'آپلود تصویر ناموفق بود.'],
            'IMAGE_TOO_LARGE' => [400, 'حجم تصویر زیاد است.'],
            'IMAGE_INVALID_TYPE' => [400, 'فرمت تصویر پشتیبانی نمی‌شود.'],
        ];
        [$status, $message] = $map[$e->getMessage()] ?? [400, 'درخواست ناموفق بود.'];
        Response::error($e->getMessage(), $message, $status);
    }
}
