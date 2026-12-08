<?php

declare(strict_types=1);

namespace Parlink\Api\Profile;

use Parlink\Core\Response;
use Parlink\Services\ProfileService;
use Parlink\Services\ValidationException;
use Parlink\Utils\Request;
use RuntimeException;

final class ProfileController
{
    public function __construct(private readonly ProfileService $profile)
    {
    }

    public function show(array $user): void
    {
        try {
            Response::success($this->profile->getProfile((int) $user['id']));
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function update(array $user): void
    {
        try {
            Response::success($this->profile->updateProfile((int) $user['id'], Request::jsonBody()));
        } catch (ValidationException $e) {
            Response::error($e->errorCode(), 'Validation failed.', 422, $e->errors());
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function uploadAvatar(array $user): void
    {
        try {
            Response::success($this->profile->uploadAvatar((int) $user['id'], $_FILES['avatar'] ?? []));
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function interests(array $user): void
    {
        try {
            Response::success($this->profile->getInterests((int) $user['id']));
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function updateInterests(array $user): void
    {
        try {
            Response::success(
                $this->profile->updateInterests((int) $user['id'], Request::jsonBody())
            );
        } catch (ValidationException $e) {
            Response::error($e->errorCode(), 'Validation failed.', 422, $e->errors());
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    private function handle(RuntimeException $e): void
    {
        if ($e instanceof \PDOException || str_starts_with($e->getMessage(), 'SQLSTATE[')) {
            if (str_contains($e->getMessage(), 'uq_users_email')) {
                Response::error('EMAIL_ALREADY_EXISTS', 'این ایمیل قبلاً استفاده شده است.', 409);
                return;
            }
            Response::error('SERVER_ERROR', 'خطای سرور.', 500);
            return;
        }

        $map = [
            'USER_NOT_FOUND' => [404, 'کاربر یافت نشد.'],
            'CITY_NOT_FOUND' => [404, 'شهر انتخاب‌شده معتبر نیست.'],
            'EMAIL_ALREADY_EXISTS' => [409, 'این ایمیل قبلاً استفاده شده است.'],
            'AVATAR_UPLOAD_FAILED' => [400, 'آپلود تصویر ناموفق بود.'],
            'AVATAR_TOO_LARGE' => [400, 'حجم تصویر بیش از ۵ مگابایت است.'],
            'AVATAR_INVALID_TYPE' => [400, 'فرمت تصویر مجاز نیست.'],
            'INTERESTS_UNAVAILABLE' => [503, 'سرویس علاقه‌مندی‌ها آماده نیست. کمی بعد تلاش کنید.'],
        ];
        [$status, $message] = $map[$e->getMessage()] ?? [400, 'درخواست ناموفق بود.'];
        Response::error($e->getMessage(), $message, $status);
    }
}
