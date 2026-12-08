<?php

declare(strict_types=1);

namespace Parlink\Api\Admin\LawGame;

use Parlink\Core\Response;
use Parlink\Services\AdminAuditService;
use Parlink\Services\LawGameAdminService;
use Parlink\Utils\Request;
use RuntimeException;

final class LawGameAdminController
{
    public function __construct(
        private readonly LawGameAdminService $admin,
        private readonly AdminAuditService $audit,
    ) {
    }

    public function tree(array $user): void
    {
        Response::success($this->admin->tree());
    }

    public function levelQuestions(array $user, string $id): void
    {
        try {
            Response::success($this->admin->listLevelQuestions((int) $id));
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function question(array $user, string $id): void
    {
        try {
            Response::success(['question' => $this->admin->getQuestion((int) $id)]);
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function createCategory(array $user): void
    {
        try {
            $result = $this->admin->saveCategory(Request::jsonBody());
            $this->audit->record($user, 'law_game.category.create', 'law_game_category', (int) ($result['id'] ?? 0));
            Response::success($result);
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function updateCategory(array $user, string $id): void
    {
        try {
            $result = $this->admin->saveCategory(Request::jsonBody(), (int) $id);
            $this->audit->record($user, 'law_game.category.update', 'law_game_category', (int) $id);
            Response::success($result);
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function deleteCategory(array $user, string $id): void
    {
        $this->admin->deleteCategory((int) $id);
        $this->audit->record($user, 'law_game.category.delete', 'law_game_category', (int) $id);
        Response::success(['ok' => true]);
    }

    public function createLevel(array $user): void
    {
        try {
            $result = $this->admin->saveLevel(Request::jsonBody());
            $this->audit->record($user, 'law_game.level.create', 'law_game_level', (int) ($result['id'] ?? 0));
            Response::success($result);
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function updateLevel(array $user, string $id): void
    {
        try {
            $result = $this->admin->saveLevel(Request::jsonBody(), (int) $id);
            $this->audit->record($user, 'law_game.level.update', 'law_game_level', (int) $id);
            Response::success($result);
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function deleteLevel(array $user, string $id): void
    {
        $this->admin->deleteLevel((int) $id);
        $this->audit->record($user, 'law_game.level.delete', 'law_game_level', (int) $id);
        Response::success(['ok' => true]);
    }

    public function createQuestion(array $user): void
    {
        try {
            $result = $this->admin->saveQuestion(Request::jsonBody());
            $this->audit->record($user, 'law_game.question.create', 'law_game_question', (int) ($result['id'] ?? 0));
            Response::success(['question' => $result]);
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function updateQuestion(array $user, string $id): void
    {
        try {
            $result = $this->admin->saveQuestion(Request::jsonBody(), (int) $id);
            $this->audit->record($user, 'law_game.question.update', 'law_game_question', (int) $id);
            Response::success(['question' => $result]);
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function duplicateQuestion(array $user, string $id): void
    {
        try {
            $result = $this->admin->duplicateQuestion((int) $id);
            $this->audit->record($user, 'law_game.question.duplicate', 'law_game_question', (int) ($result['id'] ?? 0), [
                'fromId' => (int) $id,
            ]);
            Response::success(['question' => $result]);
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function deleteQuestion(array $user, string $id): void
    {
        $this->admin->deleteQuestion((int) $id);
        $this->audit->record($user, 'law_game.question.delete', 'law_game_question', (int) $id);
        Response::success(['ok' => true]);
    }

    public function reorderQuestions(array $user, string $levelId): void
    {
        $body = Request::jsonBody();
        $ids = $body['orderedIds'] ?? [];
        if (!is_array($ids)) {
            Response::error('VALIDATION', 'orderedIds نامعتبر است.', 422);
        }
        $this->admin->reorderQuestions((int) $levelId, $ids);
        $this->audit->record($user, 'law_game.questions.reorder', 'law_game_level', (int) $levelId, [
            'count' => count($ids),
        ]);
        Response::success(['ok' => true]);
    }

    public function createBadge(array $user): void
    {
        try {
            $result = $this->admin->saveBadge(Request::jsonBody());
            $this->audit->record($user, 'law_game.badge.create', 'law_game_badge', (int) ($result['id'] ?? 0));
            Response::success($result);
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    public function updateBadge(array $user, string $id): void
    {
        try {
            $result = $this->admin->saveBadge(Request::jsonBody(), (int) $id);
            $this->audit->record($user, 'law_game.badge.update', 'law_game_badge', (int) $id);
            Response::success($result);
        } catch (RuntimeException $e) {
            $this->handle($e);
        }
    }

    private function handle(RuntimeException $e): void
    {
        $map = [
            'LEVEL_NOT_FOUND' => [404, 'مرحله یافت نشد.'],
            'QUESTION_NOT_FOUND' => [404, 'سؤال یافت نشد.'],
            'VALIDATION' => [422, 'داده‌های ورودی ناقص است.'],
        ];
        $code = $e->getMessage();
        [$status, $message] = $map[$code] ?? [400, 'درخواست نامعتبر است.'];
        Response::error($code, $message, $status);
    }
}
