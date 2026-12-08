<?php

declare(strict_types=1);

namespace Parlink\Api\Home;

use Parlink\Core\Response;
use Parlink\Services\HomeService;
use Parlink\Utils\Request;
use RuntimeException;

final class HomeController
{
    public function __construct(private readonly HomeService $home)
    {
    }

    public function index(array $user): void
    {
        try {
            Response::success($this->home->getHome((int) $user['id']));
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function preferences(array $user): void
    {
        try {
            Response::success($this->home->getPreferences((int) $user['id']));
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function updatePreferences(array $user): void
    {
        try {
            Response::success($this->home->updatePreferences((int) $user['id'], Request::jsonBody()));
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    private function handle(RuntimeException $e): void
    {
        $map = [
            'USER_NOT_FOUND' => [404, 'کاربر یافت نشد.'],
        ];
        [$status, $message] = $map[$e->getMessage()] ?? [400, 'درخواست ناموفق بود.'];
        Response::error($e->getMessage(), $message, $status);
    }
}
