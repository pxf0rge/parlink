<?php

declare(strict_types=1);

namespace Parlink\Api\Admin;

use Parlink\Core\Response;
use Parlink\Services\AdminAuditService;
use Parlink\Services\AdminContentService;
use Parlink\Utils\Request;
use RuntimeException;

final class AdminContentController
{
    public function __construct(
        private readonly AdminContentService $content,
        private readonly AdminAuditService $audit,
    ) {
    }

    public function mediaList(array $user): void
    {
        Response::success($this->content->listMedia($this->query()));
    }

    public function mediaShow(array $user, string $id): void
    {
        $this->wrap(fn () => Response::success(['media' => $this->content->getMedia((int) $id)]));
    }

    public function mediaReview(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $body = Request::jsonBody();
            $result = $this->content->reviewMedia((int) $id, $body);
            $this->audit->record($user, 'media.review', 'media_organization', (int) $id, $body);
            Response::success(['media' => $result]);
        });
    }

    public function mediaPosts(array $user): void
    {
        Response::success($this->content->listMediaPosts($this->query()));
    }

    public function deleteMediaPost(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $this->content->deleteMediaPost((int) $id);
            $this->audit->record($user, 'media_posts.delete', 'media_post', (int) $id);
            Response::success(['deleted' => true]);
        });
    }

    public function interview(array $user, string $id): void
    {
        $this->wrap(function () use ($id): void {
            Response::success(['interview' => $this->content->getInterview((int) $id)]);
        });
    }

    public function interviews(array $user): void
    {
        Response::success($this->content->listInterviews($this->query()));
    }

    public function patchInterview(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $body = Request::jsonBody();
            $result = $this->content->patchInterview((int) $id, $body);
            $this->audit->record($user, 'media_interviews.patch', 'media_interview', (int) $id, $body);
            Response::success(['interview' => $result]);
        });
    }

    public function laws(array $user): void
    {
        Response::success($this->content->listLaws($this->query()));
    }

    public function law(array $user, string $id): void
    {
        $this->wrap(fn () => Response::success($this->content->getLaw((int) $id)));
    }

    public function patchLaw(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $body = Request::jsonBody();
            $result = $this->content->patchLaw((int) $id, $body);
            $this->audit->record($user, 'laws.patch', 'law', (int) $id, $body);
            Response::success($result);
        });
    }

    public function syncLaws(array $user): void
    {
        $this->wrap(function () use ($user): void {
            $result = $this->content->syncLaws();
            $this->audit->record($user, 'laws.sync', 'law', null, [
                'resultKeys' => array_keys(is_array($result) ? $result : []),
            ]);
            Response::success($result);
        });
    }

    public function lawSyncRuns(array $user): void
    {
        Response::success($this->content->recentSyncRuns());
    }

    public function reportSyncRuns(array $user): void
    {
        Response::success($this->content->reportSyncRuns());
    }

    public function lawGameAnalytics(array $user): void
    {
        Response::success($this->content->lawGameAnalytics());
    }

    /** @return array<string,mixed> */
    private function query(): array
    {
        return Request::query() ?? [];
    }

    private function wrap(callable $fn): void
    {
        try {
            $fn();
        } catch (RuntimeException $e) {
            $code = $e->getMessage();
            $map = [
                'MEDIA_NOT_FOUND' => [404, 'رسانه یافت نشد.'],
                'MEDIA_INVALID_STATUS' => [400, 'وضعیت نامعتبر است.'],
                'NOTE_REQUIRED' => [422, 'برای رد یا نیاز به اصلاح، یادداشت الزامی است.'],
                'POST_NOT_FOUND' => [404, 'پست یافت نشد.'],
                'INTERVIEW_NOT_FOUND' => [404, 'مصاحبه یافت نشد.'],
                'INVALID_STATUS' => [400, 'وضعیت نامعتبر است.'],
                'LAW_NOT_FOUND' => [404, 'قانون یافت نشد.'],
                'VALIDATION' => [422, 'ورودی ناقص است.'],
            ];
            [$status, $message] = $map[$code] ?? [400, $code];
            Response::error($code, $message, $status);
        }
    }
}
