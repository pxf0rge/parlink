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

        $claimedIds = $this->getClaimedQuestIds($userId);

        $quests = [
            [
                'id' => 'quest_profile',
                'title' => 'تکمیل پروفایل تخصصی',
                'description' => 'ثبت مشخصات، حوزه فعالیت و سازمان همکار',
                'points' => 10,
                'completed' => $profileCompleted,
                'claimed' => in_array('quest_profile', $claimedIds, true),
            ],
            [
                'id' => 'quest_collaboration',
                'title' => 'پذیرش همراهی در کارگروه یا فراخوان',
                'description' => 'اعلام آمادگی و ورود به میز کار یکی از مسائل مجلس',
                'points' => 10,
                'completed' => $hasAcceptedCollab,
                'claimed' => in_array('quest_collaboration', $claimedIds, true),
            ],
            [
                'id' => 'quest_first_record',
                'title' => 'ثبت اولین پیشنهاد یا گزارش تخصصی',
                'description' => 'ارائه یافته‌های پژوهشی، پایلوت یا گزارش میدانی',
                'points' => 20,
                'completed' => $hasSubmittedRecord,
                'claimed' => in_array('quest_first_record', $claimedIds, true),
            ],
            [
                'id' => 'quest_revision',
                'title' => 'بازنگری و ارتقای نگارش پیشنهاد',
                'description' => 'اعمال اصلاحات کارشناسی پس از دریافت بازخورد داور',
                'points' => 10,
                'completed' => $hasRevisions,
                'claimed' => in_array('quest_revision', $claimedIds, true),
            ],
            [
                'id' => 'quest_packet',
                'title' => 'تلفیق در بسته رسمی مجلس شورای اسلامی',
                'description' => 'انتخاب و درج پیشنهاد تخصصی در بسته تقدیمی به کمیسیون',
                'points' => 30,
                'completed' => $hasPacket,
                'claimed' => in_array('quest_packet', $claimedIds, true),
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

        $points = (int) $targetQuest['points'];

        $this->db->beginTransaction();
        try {
            // Serialize concurrent claim requests per user row
            $lockStmt = $this->db->prepare('SELECT impact_score FROM sharaf_users WHERE id = :id FOR UPDATE');
            $lockStmt->execute(['id' => $userId]);
            $currentScore = $lockStmt->fetchColumn();
            if ($currentScore === false) {
                $this->db->rollBack();
                throw new RuntimeException("کاربر یافت نشد.");
            }

            $checkStmt = $this->db->prepare(
                'SELECT id FROM sharaf_user_quests WHERE user_id = :u AND quest_id = :q LIMIT 1'
            );
            $checkStmt->execute(['u' => $userId, 'q' => $questId]);
            if ($checkStmt->fetchColumn() !== false) {
                $this->db->rollBack();
                throw new RuntimeException("QUEST_ALREADY_CLAIMED");
            }

            $insertStmt = $this->db->prepare(
                'INSERT INTO sharaf_user_quests (user_id, quest_id, points_awarded, claimed_at)
                 VALUES (:u, :q, :pts, CURRENT_TIMESTAMP)'
            );
            $insertStmt->execute([
                'u' => $userId,
                'q' => $questId,
                'pts' => $points,
            ]);

            $updateStmt = $this->db->prepare(
                'UPDATE sharaf_users SET impact_score = impact_score + :pts WHERE id = :id'
            );
            $updateStmt->execute(['pts' => $points, 'id' => $userId]);

            $newScore = (int) $currentScore + $points;
            $this->db->commit();

            return [
                'success' => true,
                'already_claimed' => false,
                'message' => "پاداش مأموریت «{$targetQuest['title']}» با موفقیت دریافت شد (+{$points} امتیاز).",
                'quest_id' => $questId,
                'points_awarded' => $points,
                'new_impact_score' => $newScore,
            ];
        } catch (\PDOException $e) {
            if ($this->db->inTransaction()) {
                $this->db->rollBack();
            }
            if ((string) $e->getCode() === '23000') {
                throw new RuntimeException("QUEST_ALREADY_CLAIMED");
            }
            throw $e;
        } catch (\Throwable $e) {
            if ($this->db->inTransaction()) {
                $this->db->rollBack();
            }
            throw $e;
        }
    }

    /** @return list<string> */
    private function getClaimedQuestIds(int $userId): array
    {
        try {
            $stmt = $this->db->prepare('SELECT quest_id FROM sharaf_user_quests WHERE user_id = :u');
            $stmt->execute(['u' => $userId]);
            return array_map('strval', $stmt->fetchAll(PDO::FETCH_COLUMN) ?: []);
        } catch (\PDOException) {
            return [];
        }
    }
}
