<?php

declare(strict_types=1);

namespace Parlink\Services;

use PDO;
use RuntimeException;
use InvalidArgumentException;
use Parlink\Models\SharafUser;
use Parlink\Models\SharafRecord;
use Parlink\Models\SharafCollaboration;

final class SharafGamificationService
{
    private readonly SharafUser $userModel;
    private readonly SharafRecord $recordModel;
    private readonly SharafCollaboration $collabModel;

    public function __construct(private readonly PDO $db)
    {
        $this->userModel = new SharafUser($this->db);
        $this->recordModel = new SharafRecord($this->db);
        $this->collabModel = new SharafCollaboration($this->db);
    }

    public function getStatus(array $user): array
    {
        $userId = (int) $user['id'];
        $freshUser = $this->userModel->findById($userId);
        $score = (int) ($freshUser['impact_score'] ?? 0);

        // Evaluate dynamic quests
        $profileCompleted = !empty($freshUser['full_name']) && !empty($freshUser['focus_area']);

        $collabStmt = $this->db->prepare('SELECT COUNT(*) FROM sharaf_collaborations WHERE user_id = :u AND join_status = "accepted"');
        $collabStmt->execute(['u' => $userId]);
        $hasAcceptedCollab = ((int) $collabStmt->fetchColumn()) > 0;

        $records = $this->recordModel->getByUser($userId);
        $activeRecords = array_values(array_filter(
            $records,
            static fn (array $r): bool => !in_array((string) ($r['status'] ?? ''), ['draft', 'archived'], true)
        ));
        $hasSubmittedRecord = count($activeRecords) > 0;

        $hasRevisions = false;
        $hasApproved = false;
        foreach ($records as $r) {
            if ((int) $r['version'] >= 2) {
                $hasRevisions = true;
            }
            if ($r['status'] === 'approved' || $r['status'] === 'packet_ready') {
                $hasApproved = true;
            }
        }

        $packetStmt = $this->db->prepare(
            'SELECT COUNT(*) FROM sharaf_records WHERE user_id = :u AND status = "packet_ready"'
        );
        $packetStmt->execute(['u' => $userId]);
        $hasPacket = ((int) $packetStmt->fetchColumn()) > 0;

        $quests = [
            [
                'id' => 'quest_profile',
                'title' => 'تکمیل پروفایل تخصصی',
                'description' => 'ثبت مشخصات، حوزه فعالیت و سازمان همکار',
                'points' => 10,
                'completed' => $profileCompleted,
            ],
            [
                'id' => 'quest_collaboration',
                'title' => 'پذیرش همراهی در کارگروه یا فراخوان',
                'description' => 'اعلام آمادگی و ورود به میز کار یکی از مسائل مجلس',
                'points' => 10,
                'completed' => $hasAcceptedCollab,
            ],
            [
                'id' => 'quest_first_record',
                'title' => 'ثبت اولین پیشنهاد یا گزارش تخصصی',
                'description' => 'ارائه یافته‌های پژوهشی، پایلوت یا گزارش میدانی',
                'points' => 20,
                'completed' => $hasSubmittedRecord,
            ],
            [
                'id' => 'quest_revision',
                'title' => 'بازنگری و ارتقای نگارش پیشنهاد',
                'description' => 'اعمال اصلاحات کارشناسی پس از دریافت بازخورد داور',
                'points' => 10,
                'completed' => $hasRevisions,
            ],
            [
                'id' => 'quest_packet',
                'title' => 'تلفیق در بسته رسمی مجلس شورای اسلامی',
                'description' => 'انتخاب و درج پیشنهاد تخصصی در بسته تقدیمی به کمیسیون',
                'points' => 30,
                'completed' => $hasPacket,
            ],
        ];

        // Badges
        $earnedBadges = $this->userModel->getBadges($userId);
        $earnedBadgeIds = array_column($earnedBadges, 'id');

        $allBadgesStmt = $this->db->query('SELECT * FROM sharaf_badges ORDER BY points ASC');
        $allBadges = $allBadgesStmt->fetchAll(PDO::FETCH_ASSOC);

        foreach ($allBadges as &$b) {
            $b['unlocked'] = in_array($b['id'], $earnedBadgeIds, true);
        }

        return [
            'impact_score' => $score,
            'quests' => $quests,
            'badges' => $allBadges,
        ];
    }

    public function claimQuest(array $user, string $questId): array
    {
        $userId = (int) $user['id'];
        $status = $this->getStatus($user);

        $targetQuest = null;
        foreach ($status['quests'] as $q) {
            if ($q['id'] === $questId) {
                $targetQuest = $q;
                break;
            }
        }

        if (!$targetQuest) {
            throw new InvalidArgumentException("مأموریت مورد نظر یافت نشد.");
        }

        if (!$targetQuest['completed']) {
            throw new RuntimeException("شرایط تکمیل این مأموریت هنوز محقق نشده است.");
        }

        // Add impact points if claiming
        $points = (int) $targetQuest['points'];
        $newScore = $this->userModel->addImpactPoints($userId, $points);

        return [
            'success' => true,
            'message' => "پاداش مأموریت «{$targetQuest['title']}» با موفقیت دریافت شد (+{$points} امتیاز).",
            'quest_id' => $questId,
            'points_awarded' => $points,
            'new_impact_score' => $newScore,
        ];
    }
}
