<?php

declare(strict_types=1);

namespace Parlink\Api\LawGame;

use Parlink\Core\Response;
use Parlink\Services\LawGameService;
use Parlink\Utils\Request;
use RuntimeException;

final class LawGameController
{
    public function __construct(private readonly LawGameService $lawGame)
    {
    }

    public function overview(array $user): void
    {
        Response::success($this->lawGame->overview((int) $user['id']));
    }

    public function category(array $user, string $id): void
    {
        try {
            Response::success($this->lawGame->categoryDetail((int) $user['id'], (int) $id));
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function level(array $user, string $id): void
    {
        try {
            Response::success($this->lawGame->levelDetail((int) $user['id'], (int) $id));
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function check(array $user, string $id): void
    {
        try {
            Response::success($this->lawGame->checkAnswer((int) $user['id'], (int) $id, Request::jsonBody()));
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function submit(array $user, string $id): void
    {
        try {
            Response::success($this->lawGame->submitAnswers((int) $user['id'], (int) $id, Request::jsonBody()));
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    private function handle(RuntimeException $e): void
    {
        $map = [
            'CATEGORY_NOT_FOUND' => [404, 'مسیر یافت نشد.'],
            'LEVEL_NOT_FOUND' => [404, 'مرحله یافت نشد.'],
            'QUESTION_NOT_FOUND' => [404, 'سؤال یافت نشد.'],
            'LEVEL_LOCKED' => [403, 'این مرحله هنوز باز نشده است.'],
            'INVALID_PHASE' => [422, 'فاز نامعتبر است.'],
            'ANSWERS_REQUIRED' => [422, 'پاسخ‌ها ارسال نشده‌اند.'],
        ];
        $code = $e->getMessage();
        [$status, $message] = $map[$code] ?? [400, 'درخواست نامعتبر است.'];
        Response::error($code, $message, $status);
    }
}
