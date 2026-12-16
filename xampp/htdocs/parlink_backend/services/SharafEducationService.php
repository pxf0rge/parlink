<?php

declare(strict_types=1);

namespace Parlink\Services;

use PDO;
use RuntimeException;
use InvalidArgumentException;
use Parlink\Models\SharafRecord;
use Parlink\Models\SharafFeedback;
use Parlink\Models\SharafCollaboration;
use Parlink\Models\SharafUser;
use Parlink\Models\SharafIssue;

final class SharafEducationService
{
    private readonly SharafRecord $recordModel;
    private readonly SharafFeedback $feedbackModel;
    private readonly SharafCollaboration $collabModel;
    private readonly SharafUser $userModel;
    private readonly SharafIssue $issueModel;

    public function __construct(private readonly PDO $db)
    {
        $this->recordModel = new SharafRecord($this->db);
        $this->feedbackModel = new SharafFeedback($this->db);
        $this->collabModel = new SharafCollaboration($this->db);
        $this->userModel = new SharafUser($this->db);
        $this->issueModel = new SharafIssue($this->db);
    }

    public function getStudentTasks(array $user): array
    {
        $userId = (int) $user['id'];
        $freshUser = $this->userModel->findById($userId);
        $impactScore = (int) ($freshUser['impact_score'] ?? 0);

        $stmt = $this->db->prepare(
            'SELECT t.*, i.title_fa AS issue_title, i.commission_name,
                    c.id AS claim_id, c.status AS claim_status, c.record_id AS claim_record_id,
                    c.points_awarded, c.claimed_at
             FROM sharaf_student_tasks t
             JOIN sharaf_issues i ON i.id = t.issue_id
             LEFT JOIN sharaf_student_task_claims c ON c.task_id = t.id AND c.user_id = :user_id
             WHERE t.is_active = 1
             ORDER BY t.sort_order ASC, t.id ASC'
        );
        $stmt->execute(['user_id' => $userId]);
        $rows = $stmt->fetchAll(PDO::FETCH_ASSOC);

        // Load user's real student/assignment records and reviewer feedbacks
        $recStmt = $this->db->prepare(
            'SELECT r.*, i.title_fa AS issue_title
             FROM sharaf_records r
             JOIN sharaf_issues i ON i.id = r.issue_id
             WHERE r.user_id = :user_id AND r.kind IN ("assignment", "student")
             ORDER BY r.updated_at DESC'
        );
        $recStmt->execute(['user_id' => $userId]);
        $rawRecords = $recStmt->fetchAll(PDO::FETCH_ASSOC);

        $allSubmissions = [];
        foreach ($rawRecords as $rec) {
            $rec['fields_data'] = json_decode((string) ($rec['fields_data'] ?? '{}'), true) ?: [];
            $rec['feedbacks'] = $this->feedbackModel->getByRecord((string) $rec['id']);
            $allSubmissions[] = $rec;
        }

        $totalClaimed = 0;
        $tasks = [];
        $assignedIds = [];
        $firstTaskByIssue = [];
        foreach ($rows as $row) {
            $tid = (int) $row['id'];
            $iid = (string) $row['issue_id'];
            if (!isset($firstTaskByIssue[$iid])) {
                $firstTaskByIssue[$iid] = $tid;
            }
        }

        foreach ($rows as $row) {
            $taskId = (int) $row['id'];
            $issueId = (string) $row['issue_id'];
            $approaches = json_decode((string) ($row['approaches_json'] ?? '[]'), true);
            if (!is_array($approaches)) {
                $approaches = [];
            }

            $taskSubmissions = [];
            foreach ($allSubmissions as $sub) {
                $subTaskId = (int) ($sub['fields_data']['student_task_id'] ?? 0);
                $matched = ($subTaskId === $taskId)
                    || ($row['claim_record_id'] !== null && (string) $row['claim_record_id'] === (string) $sub['id'])
                    || ($subTaskId === 0 && (string) $sub['issue_id'] === $issueId && ($firstTaskByIssue[$issueId] ?? 0) === $taskId);
                if ($matched) {
                    $taskSubmissions[] = $sub;
                    $assignedIds[(string) $sub['id']] = true;
                }
            }

            $submittedSubs = array_values(array_filter(
                $taskSubmissions,
                static fn (array $s): bool => (string) ($s['status'] ?? 'submitted') !== 'draft'
            ));

            $isClaimed = $row['claim_id'] !== null || !empty($submittedSubs);
            if (!$isClaimed) {
                $collab = $this->collabModel->getStatus($userId, $issueId);
                if (!empty($collab['claimed_task'])) {
                    $isClaimed = true;
                }
            }
            if ($isClaimed) {
                $totalClaimed++;
            }

            $claimStatus = 'none';
            if (!empty($row['claim_status'])) {
                $claimStatus = (string) $row['claim_status'];
            } elseif (!empty($submittedSubs)) {
                $latestStatus = (string) ($submittedSubs[0]['status'] ?? 'submitted');
                $claimStatus = in_array($latestStatus, ['approved', 'revise_requested', 'reviewing', 'packet_ready'], true)
                    ? 'reviewed'
                    : 'submitted';
            } elseif ($isClaimed) {
                $claimStatus = 'claimed';
            }

            $tasks[] = [
                'id' => $taskId,
                'issue_id' => $issueId,
                'issue_title' => (string) ($row['issue_title'] ?? ''),
                'commission_name' => (string) ($row['commission_name'] ?? ''),
                'badge_label_fa' => (string) $row['badge_label_fa'],
                'title_fa' => (string) $row['title_fa'],
                'summary_fa' => (string) $row['summary_fa'],
                'approaches' => $approaches,
                'expected_output_fa' => (string) $row['expected_output_fa'],
                'mentor_name_fa' => (string) $row['mentor_name_fa'],
                'form_kind' => (string) ($row['form_kind'] ?: 'assignment'),
                'points_reward' => (int) $row['points_reward'],
                'is_claimed' => $isClaimed,
                'claim_status' => $claimStatus,
                'claimed_at' => $row['claimed_at'] ?? null,
                'submissions' => $taskSubmissions,
            ];
        }

        // Preserve any orphaned student records not linked to the current list
        foreach ($allSubmissions as $sub) {
            if (empty($assignedIds[(string) $sub['id']]) && !empty($tasks)) {
                $tasks[0]['submissions'][] = $sub;
            }
        }

        return [
            'tasks' => $tasks,
            'submissions' => $allSubmissions,
            'impact_score' => $impactScore,
            'total_claimed' => $totalClaimed,
            'total_submitted' => count($allSubmissions),
        ];
    }

    public function getCurrentMission(array $user): array
    {
        $userId = (int) $user['id'];

        $obsStmt = $this->db->query(
            'SELECT id, issue_id, title_fa AS title, description_fa AS description, points_reward
             FROM sharaf_school_observations
             WHERE is_active = 1
             ORDER BY sort_order ASC, id ASC'
        );
        $observations = $obsStmt ? $obsStmt->fetchAll(PDO::FETCH_ASSOC) : [];

        // Find existing school mission record
        $stmt = $this->db->prepare(
            'SELECT * FROM sharaf_records WHERE user_id = :u AND kind = "mission" ORDER BY created_at DESC LIMIT 1'
        );
        $stmt->execute(['u' => $userId]);
        $record = $stmt->fetch(PDO::FETCH_ASSOC);

        if (!$record) {
            return [
                'has_active_mission' => false,
                'stage' => 1,
                'available_observations' => $observations,
                'observation_choice' => null,
                'idea_text' => null,
                'feedbacks' => [],
                'points_reward' => !empty($observations) ? (int) $observations[0]['points_reward'] : 10,
            ];
        }

        $fields = json_decode($record['fields_data'] ?? '{}', true) ?: [];
        $feedbacks = $this->feedbackModel->getByRecord($record['id']);

        $stage = 1;
        if (in_array((string) ($record['status'] ?? ''), ['submitted', 'reviewing', 'revise_requested', 'approved', 'packet_ready'], true) || !empty($fields['idea_text'])) {
            $stage = 3;
        } elseif (!empty($fields['observation_choice'])) {
            $stage = 2;
        }

        $progressPercent = $this->calculateMissionProgress((string) ($record['status'] ?? 'draft'), $stage);

        $selectedReward = !empty($observations) ? (int) $observations[0]['points_reward'] : 10;
        if (!empty($fields['observation_choice'])) {
            foreach ($observations as $obsRow) {
                if ((string) ($obsRow['title'] ?? '') === (string) $fields['observation_choice']) {
                    $selectedReward = (int) ($obsRow['points_reward'] ?? $selectedReward);
                    break;
                }
            }
        }

        return [
            'has_active_mission' => true,
            'record_id' => $record['id'],
            'issue_id' => $record['issue_id'],
            'status' => $record['status'],
            'stage' => $stage,
            'progress_percent' => $progressPercent,
            'available_observations' => $observations,
            'observation_choice' => $fields['observation_choice'] ?? null,
            'idea_text' => $fields['idea_text'] ?? null,
            'feedbacks' => $feedbacks,
            'points_reward' => $selectedReward,
        ];
    }

    public function progressMission(array $user, array $data): array
    {
        $userId = (int) $user['id'];
        $issueId = trim((string) ($data['issue_id'] ?? 'water'));
        $obsChoice = trim((string) ($data['observation_choice'] ?? ($data['observation'] ?? '')));
        $ideaText = trim((string) ($data['idea_text'] ?? ($data['idea'] ?? '')));

        if ($obsChoice === '') {
            throw new InvalidArgumentException("انتخاب مشاهده میدانی مدرسه الزامی است.");
        }

        $issueStmt = $this->db->prepare('SELECT 1 FROM sharaf_issues WHERE id = :id LIMIT 1');
        $issueStmt->execute(['id' => $issueId]);
        if (!$issueStmt->fetchColumn()) {
            throw new InvalidArgumentException("مسئله مورد نظر یافت نشد.");
        }

        // Find existing or create new mission record
        $stmt = $this->db->prepare(
            'SELECT * FROM sharaf_records WHERE user_id = :u AND kind = "mission" AND issue_id = :issue ORDER BY created_at DESC LIMIT 1'
        );
        $stmt->execute(['u' => $userId, 'issue' => $issueId]);
        $existing = $stmt->fetch(PDO::FETCH_ASSOC);

        $existingStatus = $existing ? (string) ($existing['status'] ?? 'draft') : '';
        $submittedStatuses = ['submitted', 'reviewing', 'revise_requested', 'approved', 'packet_ready'];
        $wasSubmitted = $existing && in_array($existingStatus, $submittedStatuses, true);

        $fields = [
            'observation_choice' => $obsChoice,
            'idea_text' => $ideaText,
            'school_student_safe_anon' => true,
        ];

        $newStage = $ideaText !== '' ? 3 : 2;
        $status = $newStage === 3 ? 'submitted' : 'draft';

        // Preserve terminal or active-review statuses instead of regressing
        if ($existing && in_array($existingStatus, ['approved', 'packet_ready', 'reviewing'], true)) {
            $status = $existingStatus;
            $newStage = 3;
        }

        if (!$existing) {
            $recordId = $this->recordModel->createRecord(
                $userId,
                $issueId,
                'mission',
                'مأموریت کاوش دانش‌آموزی: ' . mb_substr($obsChoice, 0, 40),
                $fields,
                'group_only'
            );
            if ($status !== 'submitted') {
                $this->recordModel->setStatus($recordId, $status);
            }
        } else {
            $recordId = (string) $existing['id'];
            $this->db->prepare(
                'UPDATE sharaf_records
                 SET fields_data = :fields,
                     status = :st,
                     updated_at = CURRENT_TIMESTAMP
                 WHERE id = :id'
            )->execute([
                'fields' => json_encode($fields, JSON_UNESCAPED_UNICODE),
                'st' => $status,
                'id' => $recordId,
            ]);
        }

        // Award points strictly once when advancing to submitted for the first time
        $pointsAwarded = 0;
        if ($newStage === 3 && !$wasSubmitted) {
            $ptsStmt = $this->db->prepare(
                'SELECT points_reward FROM sharaf_school_observations WHERE title_fa = :t LIMIT 1'
            );
            $ptsStmt->execute(['t' => $obsChoice]);
            $rowReward = $ptsStmt->fetchColumn();
            $pointsAwarded = ($rowReward !== false && (int) $rowReward > 0) ? (int) $rowReward : 10;
            $this->userModel->addImpactPoints($userId, $pointsAwarded);
            $this->userModel->awardBadge($userId, 'transparency_watch');
        }

        $progressPercent = $this->calculateMissionProgress($status, $newStage);

        return [
            'success' => true,
            'message' => $newStage === 3 ? 'مأموریت شما با موفقیت ثبت شد و به تسهیلگر ارسال گردید.' : 'مشاهده شما ثبت شد. اکنون ایده خود را بنویسید.',
            'record_id' => $recordId,
            'stage' => $newStage,
            'status' => $status,
            'progress_percent' => $progressPercent,
            'points_awarded' => $pointsAwarded,
        ];
    }

    private function calculateMissionProgress(string $status, int $stage): int
    {
        return match ($status) {
            'approved', 'packet_ready' => 100,
            'reviewing' => 85,
            'submitted' => 75,
            'revise_requested' => 60,
            'rejected', 'archived' => 0,
            'draft' => $stage >= 2 ? 50 : 0,
            default => $stage >= 3 ? 75 : ($stage === 2 ? 50 : 0),
        };
    }

    public function claimStudentTask(array $user, array $data): array
    {
        $userId = (int) $user['id'];
        $taskId = isset($data['task_id']) ? (int) $data['task_id'] : 0;
        $requestedIssueId = trim((string) ($data['issue_id'] ?? ''));
        $invitationId = isset($data['invitation_id']) ? (int) $data['invitation_id'] : null;

        $task = null;
        if ($taskId > 0) {
            $tStmt = $this->db->prepare('SELECT * FROM sharaf_student_tasks WHERE id = :id AND is_active = 1 LIMIT 1');
            $tStmt->execute(['id' => $taskId]);
            $task = $tStmt->fetch(PDO::FETCH_ASSOC) ?: null;
        }
        if (!$task && $requestedIssueId !== '') {
            $tStmt = $this->db->prepare('SELECT * FROM sharaf_student_tasks WHERE issue_id = :issue AND is_active = 1 ORDER BY sort_order ASC LIMIT 1');
            $tStmt->execute(['issue' => $requestedIssueId]);
            $task = $tStmt->fetch(PDO::FETCH_ASSOC) ?: null;
        }

        $issueId = $task ? (string) $task['issue_id'] : ($requestedIssueId !== '' ? $requestedIssueId : 'water');
        if (!$this->issueModel->findById($issueId)) {
            throw new InvalidArgumentException("فعالیت یا مسئله راهبردی مورد نظر یافت نشد.");
        }

        $pointsAwarded = 0;
        $alreadyClaimed = false;
        $claimStatus = 'claimed';
        if ($task) {
            $resolvedTaskId = (int) $task['id'];
            $reward = (int) $task['points_reward'];

            $this->db->beginTransaction();
            try {
                $checkStmt = $this->db->prepare(
                    'SELECT id, status, points_awarded FROM sharaf_student_task_claims WHERE task_id = :tid AND user_id = :uid LIMIT 1 FOR UPDATE'
                );
                $checkStmt->execute(['tid' => $resolvedTaskId, 'uid' => $userId]);
                $existingClaim = $checkStmt->fetch(PDO::FETCH_ASSOC);

                if (!$existingClaim) {
                    $this->db->prepare(
                        'INSERT INTO sharaf_student_task_claims (task_id, user_id, status, points_awarded)
                         VALUES (:tid, :uid, "claimed", :awarded)'
                    )->execute([
                        'tid' => $resolvedTaskId,
                        'uid' => $userId,
                        'awarded' => $reward > 0 ? 1 : 0,
                    ]);
                    if ($reward > 0) {
                        $this->userModel->addImpactPoints($userId, $reward);
                        $pointsAwarded = $reward;
                    }
                } else {
                    $alreadyClaimed = true;
                    $claimStatus = (string) ($existingClaim['status'] ?? 'claimed');
                    if ((int) $existingClaim['points_awarded'] === 0 && $reward > 0) {
                        $this->db->prepare(
                            'UPDATE sharaf_student_task_claims SET points_awarded = 1 WHERE id = :cid'
                        )->execute(['cid' => $existingClaim['id']]);
                        $this->userModel->addImpactPoints($userId, $reward);
                        $pointsAwarded = $reward;
                    }
                }
                $this->db->commit();
            } catch (\Throwable $e) {
                $this->db->rollBack();
                throw $e;
            }
        } else {
            // Backward-compatible path when claiming issue-based task without row id
            $collab = $this->collabModel->getStatus($userId, $issueId);
            if (empty($collab['claimed_task'])) {
                $this->userModel->addImpactPoints($userId, 10);
                $pointsAwarded = 10;
            } else {
                $alreadyClaimed = true;
            }
        }

        $this->collabModel->setStatus($userId, $issueId, 'accepted', $invitationId, true);
        $freshUser = $this->userModel->findById($userId);

        return [
            'success' => true,
            'message' => 'فعالیت با موفقیت تحویل گرفته شد و در میز کار شما فعال گردید.',
            'task_id' => $task ? (int) $task['id'] : $taskId,
            'issue_id' => $issueId,
            'claimed_task' => true,
            'already_claimed' => $alreadyClaimed,
            'claim_status' => $claimStatus,
            'join_status' => 'accepted',
            'points_awarded' => $pointsAwarded,
            'new_impact_score' => (int) ($freshUser['impact_score'] ?? 0),
        ];
    }
}
