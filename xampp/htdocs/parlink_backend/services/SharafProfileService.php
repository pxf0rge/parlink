<?php

declare(strict_types=1);

namespace Parlink\Services;

use PDO;
use RuntimeException;
use InvalidArgumentException;
use Parlink\Models\SharafUser;
use Parlink\Models\SharafPortfolioWork;
use Parlink\Models\SharafPost;
use Parlink\Models\SharafRecord;

final class SharafProfileService
{
    private readonly SharafUser $userModel;
    private readonly SharafPortfolioWork $workModel;
    private readonly SharafPost $postModel;
    private readonly SharafRecord $recordModel;

    public function __construct(private readonly PDO $db)
    {
        $this->userModel = new SharafUser($this->db);
        $this->workModel = new SharafPortfolioWork($this->db);
        $this->postModel = new SharafPost($this->db);
        $this->recordModel = new SharafRecord($this->db);
    }

    public function getProfile(int $targetUserId, ?array $currentUser = null, ?string $requestedViewer = null): array
    {
        $targetUser = $this->userModel->findById($targetUserId);
        if (!$targetUser) {
            throw new RuntimeException("کاربر مورد نظر یافت نشد.");
        }

        // Determine viewer perspective
        $viewerRole = $currentUser['role_id'] ?? null;
        $isOwner = $currentUser && ((int) $currentUser['id'] === $targetUserId);

        $perspective = 'peer';
        if ($isOwner) {
            $perspective = in_array($requestedViewer, ['rep', 'peer'], true) ? $requestedViewer : 'owner';
        } elseif ($viewerRole === 'mp_office') {
            $perspective = 'rep';
        }

        $formattedUser = $this->userModel->formatForViewer($targetUser, $perspective);
        $works = $this->workModel->getByUser($targetUserId, $perspective);
        $posts = $this->postModel->getByUser($targetUserId, $perspective);
        $badges = $this->userModel->getBadges($targetUserId);
        $contributions = $this->recordModel->getByUser($targetUserId);

        // Filter contributions by perspective
        if ($perspective !== 'owner') {
            $contributions = array_values(array_filter($contributions, static fn ($c) => in_array($c['status'], ['approved', 'submitted', 'packet_ready'], true)));
        }

        return [
            'perspective' => $perspective,
            'user' => $formattedUser,
            'badges' => $badges,
            'portfolio_works' => $works,
            'posts' => $posts,
            'contributions' => $contributions,
        ];
    }

    public function updatePrivacy(int $userId, array $matrix): array
    {
        $allowedKeys = ['about', 'skills', 'posts', 'works', 'available'];
        $cleanMatrix = [];
        foreach ($allowedKeys as $k) {
            if (array_key_exists($k, $matrix)) {
                $cleanMatrix[$k] = (bool) $matrix[$k];
            }
        }

        $this->userModel->updatePrivacy($userId, $cleanMatrix);

        return [
            'success' => true,
            'message' => 'تنظیمات حریم خصوصی پروفایل به‌روزرسانی شد.',
            'privacy_settings' => $cleanMatrix,
        ];
    }

    public function addPortfolioWork(int $userId, array $data): array
    {
        $title = trim((string) ($data['title'] ?? ''));
        if ($title === '') {
            throw new InvalidArgumentException("عنوان نمونه‌کار الزامی است.");
        }

        $workId = $this->workModel->create($userId, $data);

        return [
            'success' => true,
            'message' => 'نمونه‌کار جدید با موفقیت به پروفایل شما افزوده شد.',
            'work_id' => $workId,
        ];
    }

    public function addPost(int $userId, array $data): array
    {
        $title = trim((string) ($data['title'] ?? ''));
        $body = trim((string) ($data['body'] ?? ''));

        if ($title === '' || $body === '') {
            throw new InvalidArgumentException("عنوان و متن یادداشت الزامی است.");
        }

        $postId = $this->postModel->create($userId, $data);

        return [
            'success' => true,
            'message' => 'یادداشت تخصصی شما با موفقیت منتشر شد.',
            'post_id' => $postId,
        ];
    }
}
