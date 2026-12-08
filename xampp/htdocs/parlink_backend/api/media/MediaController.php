<?php

declare(strict_types=1);

namespace Parlink\Api\Media;

use Parlink\Core\Response;
use Parlink\Services\MediaService;
use Parlink\Services\ValidationException;
use Parlink\Utils\Request;
use RuntimeException;

final class MediaController
{
    public function __construct(private readonly MediaService $media)
    {
    }

    public function list(): void
    {
        try {
            Response::success(['media' => $this->media->listVerified()]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function my(array $user): void
    {
        try {
            Response::success(['registration' => $this->media->my((int) $user['id'])]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function register(array $user): void
    {
        try {
            $body = Request::jsonBody();
            if ($body === [] && !empty($_POST)) {
                $body = $_POST;
            }
            Response::success([
                'registration' => $this->media->register(
                    (int) $user['id'],
                    $body,
                    $_FILES['license'] ?? null,
                    $_FILES['logo'] ?? null
                ),
            ], 201);
        } catch (ValidationException $e) {
            Response::error($e->errorCode(), 'Validation failed.', 422, $e->errors());
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function show(?array $user, string $id): void
    {
        try {
            $viewerId = $user !== null ? (int) ($user['id'] ?? 0) : null;
            Response::success([
                'media' => $this->media->show(
                    (int) $id,
                    $viewerId !== null && $viewerId > 0 ? $viewerId : null
                ),
            ]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function toggleLike(array $user, string $postId): void
    {
        try {
            Response::success(
                $this->media->toggleLike((int) $user['id'], (int) $postId)
            );
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function createPost(array $user, string $id): void
    {
        try {
            $body = Request::jsonBody();
            if ($body === [] && !empty($_POST)) {
                $body = $_POST;
            }
            Response::success([
                'post' => $this->media->createPost(
                    (int) $user['id'],
                    (int) $id,
                    $body,
                    $_FILES['image'] ?? null
                ),
            ], 201);
        } catch (ValidationException $e) {
            Response::error($e->errorCode(), 'Validation failed.', 422, $e->errors());
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function review(array $user, string $id): void
    {
        try {
            Response::success([
                'registration' => $this->media->review(
                    (int) $user['id'],
                    (int) $id,
                    Request::jsonBody()
                ),
            ]);
        } catch (ValidationException $e) {
            Response::error($e->errorCode(), 'Validation failed.', 422, $e->errors());
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    private function fail(RuntimeException $e): void
    {
        $map = [
            'USER_NOT_FOUND' => [404, 'کاربر یافت نشد.'],
            'MEDIA_NOT_FOUND' => [404, 'رسانه یافت نشد.'],
            'POST_NOT_FOUND' => [404, 'گزارش یافت نشد.'],
            'MEDIA_NOT_OWNER' => [403, 'تنها مالک رسانه می‌تواند این کار را انجام دهد.'],
            'MEDIA_NOT_VERIFIED' => [400, 'رسانه هنوز تأیید نشده است.'],
            'MEDIA_INVALID_STATUS' => [400, 'وضعیت درخواستی معتبر نیست.'],
            'LICENSE_INVALID_TYPE' => [422, 'پروانه فعالیت باید تصویر یا PDF باشد.'],
            'LICENSE_TOO_LARGE' => [422, 'حجم پروانه فعالیت بیش از حد مجاز است.'],
            'LOGO_INVALID_TYPE' => [422, 'لوگو باید تصویر باشد.'],
            'LOGO_TOO_LARGE' => [422, 'حجم لوگو بیش از حد مجاز است.'],
            'IMAGE_INVALID_TYPE' => [422, 'تصویر نامعتبر است.'],
            'IMAGE_TOO_LARGE' => [422, 'حجم تصویر بیش از حد مجاز است.'],
            'MEDIA_REVIEW_ADMIN_ONLY' => [403, 'تأیید رسانه فقط از پنل ادمین انجام می‌شود.'],
        ];
        [$status, $message] = $map[$e->getMessage()] ?? [400, 'درخواست ناموفق بود.'];
        Response::error($e->getMessage(), $message, $status);
    }
}
