<?php

declare(strict_types=1);

namespace Parlink\Api\Admin;

use InvalidArgumentException;
use Parlink\Core\Response;
use Parlink\Services\AdminAuditService;
use Parlink\Services\AdminSharafContentService;
use Parlink\Services\AdminSharafIssuesService;
use Parlink\Services\AdminSharafMembersService;
use Parlink\Services\AdminSharafNetworkService;
use Parlink\Services\AdminSharafParliamentService;
use Parlink\Services\AdminSharafSchoolService;
use Parlink\Services\AdminSharafService;
use Parlink\Utils\Request;
use RuntimeException;

/**
 * کنترلر ادمین برای مدیریت بخش «پارلینک شرف» (فعالیت‌های دانشجویی، مأموریت‌های دانش‌آموزی، مسائل، رویدادها، بسته‌های رسانه‌ای، اعضا و پل مجلس).
 */
final class AdminSharafController
{
    public function __construct(
        private readonly AdminSharafService $sharaf,
        private readonly AdminAuditService $audit,
        private readonly ?AdminSharafIssuesService $issues = null,
        private readonly ?AdminSharafNetworkService $network = null,
        private readonly ?AdminSharafMembersService $members = null,
        private readonly ?AdminSharafParliamentService $parliament = null,
        private readonly ?AdminSharafSchoolService $school = null,
        private readonly ?AdminSharafContentService $content = null,
    ) {
    }

    public function listStudentTasks(array $user): void
    {
        Response::success($this->sharaf->listStudentTasks(Request::query() ?? []));
    }

    public function getStudentTask(array $user, string $id): void
    {
        $this->wrap(fn () => Response::success(['task' => $this->sharaf->getStudentTask((int) $id)]));
    }

    public function createStudentTask(array $user): void
    {
        $this->wrap(function () use ($user): void {
            $body = Request::jsonBody();
            $task = $this->sharaf->createStudentTask($body);
            $this->audit->record($user, 'sharaf.student_task.create', 'sharaf_student_task', (int) $task['id'], [
                'title_fa' => $task['title_fa'],
                'issue_id' => $task['issue_id'],
            ]);
            Response::success(['task' => $task], 201);
        });
    }

    public function updateStudentTask(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $taskId = (int) $id;
            $body = Request::jsonBody();
            $task = $this->sharaf->updateStudentTask($taskId, $body);
            $this->audit->record($user, 'sharaf.student_task.update', 'sharaf_student_task', $taskId, [
                'title_fa' => $task['title_fa'],
                'issue_id' => $task['issue_id'],
                'is_active' => $task['is_active'],
            ]);
            Response::success(['task' => $task]);
        });
    }

    public function toggleStudentTask(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $taskId = (int) $id;
            $body = Request::jsonBody();
            $task = $this->sharaf->toggleStudentTask($taskId, $body);
            $this->audit->record($user, 'sharaf.student_task.toggle', 'sharaf_student_task', $taskId, [
                'is_active' => $task['is_active'],
            ]);
            Response::success(['task' => $task]);
        });
    }

    public function deleteStudentTask(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $taskId = (int) $id;
            $q = Request::query() ?? [];
            $force = ((string) ($q['force'] ?? '') === '1' || ($q['force'] ?? '') === 'true');
            $this->sharaf->deleteStudentTask($taskId, $force);
            $this->audit->record($user, 'sharaf.student_task.delete', 'sharaf_student_task', $taskId, [
                'force' => $force,
            ]);
            Response::success(['deleted' => true]);
        });
    }

    public function listStudentSubmissions(array $user): void
    {
        Response::success($this->sharaf->listStudentSubmissions(Request::query() ?? []));
    }

    public function getStudentSubmission(array $user, string $id): void
    {
        $this->wrap(fn () => Response::success($this->sharaf->getStudentSubmissionDetail($id)));
    }

    public function reviewStudentSubmission(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $body = Request::jsonBody();
            $result = $this->sharaf->reviewStudentSubmission($user, $id, $body);
            $this->audit->record($user, 'sharaf.student_submission.review', 'sharaf_record', null, [
                'record_id' => $id,
                'decision' => (string) ($body['decision'] ?? ''),
                'new_status' => (string) ($result['new_status'] ?? ''),
            ]);
            Response::success($result);
        });
    }

    public function deleteStudentSubmission(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $this->sharaf->deleteStudentSubmission($id);
            $this->audit->record($user, 'sharaf.student_submission.delete', 'sharaf_record', null, [
                'record_id' => $id,
            ]);
            Response::success(['deleted' => true]);
        });
    }

    // --- مسائل راهبردی، کارگروه‌ها و پیشنهادهای مسئله جدید ---

    public function listIssues(array $user): void
    {
        $this->wrap(fn () => Response::success($this->issuesService()->listIssues(Request::query() ?? [])));
    }

    public function getIssue(array $user, string $id): void
    {
        $this->wrap(fn () => Response::success($this->issuesService()->getIssueDetail($id)));
    }

    public function createIssue(array $user): void
    {
        $this->wrap(function () use ($user): void {
            $body = Request::jsonBody();
            $issue = $this->issuesService()->createIssue($body);
            $this->audit->record($user, 'sharaf.issue.create', 'sharaf_issue', null, [
                'issue_id' => $issue['id'] ?? '',
                'title_fa' => $issue['title_fa'] ?? '',
            ]);
            Response::success(['issue' => $issue], 201);
        });
    }

    public function updateIssue(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $body = Request::jsonBody();
            $issue = $this->issuesService()->updateIssue($id, $body);
            $this->audit->record($user, 'sharaf.issue.update', 'sharaf_issue', null, [
                'issue_id' => $id,
                'title_fa' => $issue['title_fa'] ?? '',
            ]);
            Response::success(['issue' => $issue]);
        });
    }

    public function toggleIssue(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $body = Request::jsonBody();
            $issue = $this->issuesService()->toggleIssue($id, $body);
            $this->audit->record($user, 'sharaf.issue.toggle', 'sharaf_issue', null, [
                'issue_id' => $id,
                'is_active' => $issue['is_active'] ?? false,
            ]);
            Response::success(['issue' => $issue]);
        });
    }

    public function deleteIssue(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $q = Request::query() ?? [];
            $force = ((string) ($q['force'] ?? '') === '1' || ($q['force'] ?? '') === 'true');
            $this->issuesService()->deleteIssue($id, $force);
            $this->audit->record($user, 'sharaf.issue.delete', 'sharaf_issue', null, [
                'issue_id' => $id,
                'force' => $force,
            ]);
            Response::success(['deleted' => true]);
        });
    }

    public function createWorkgroup(array $user, string $issueId): void
    {
        $this->wrap(function () use ($user, $issueId): void {
            $body = Request::jsonBody();
            $wg = $this->issuesService()->createWorkgroup($issueId, $body);
            $this->audit->record($user, 'sharaf.workgroup.create', 'sharaf_workgroup', (int) ($wg['id'] ?? 0), [
                'issue_id' => $issueId,
                'name_fa' => $wg['name_fa'] ?? '',
            ]);
            Response::success(['workgroup' => $wg], 201);
        });
    }

    public function deleteWorkgroup(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $wgId = (int) $id;
            $this->issuesService()->deleteWorkgroup($wgId);
            $this->audit->record($user, 'sharaf.workgroup.delete', 'sharaf_workgroup', $wgId, []);
            Response::success(['deleted' => true]);
        });
    }

    public function decideCollaborator(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $cid = (int) $id;
            $body = Request::jsonBody();
            $res = $this->issuesService()->decideCollaborator($cid, $body);
            $this->audit->record($user, 'sharaf.collaboration.decide', 'sharaf_collaboration', $cid, [
                'issue_id' => $res['issue_id'] ?? '',
                'join_status' => $res['join_status'] ?? '',
            ]);
            Response::success($res);
        });
    }

    public function listIssueProposals(array $user): void
    {
        $this->wrap(fn () => Response::success($this->issuesService()->listIssueProposals(Request::query() ?? [])));
    }

    public function reviewIssueProposal(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $body = Request::jsonBody();
            $res = $this->issuesService()->reviewIssueProposal($user, $id, $body);
            $this->audit->record($user, 'sharaf.issue_proposal.review', 'sharaf_record', null, [
                'record_id' => $id,
                'decision' => (string) ($body['decision'] ?? ''),
                'new_status' => (string) ($res['new_status'] ?? ''),
            ]);
            Response::success($res);
        });
    }

    private function issuesService(): AdminSharafIssuesService
    {
        if ($this->issues === null) {
            throw new RuntimeException('SHARAF_ISSUES_SERVICE_NOT_BOUND');
        }
        return $this->issues;
    }

    // --- دعوت‌نامه‌های همکاری و ارسال‌های تخصصی شبکه ---

    public function listInvitations(array $user): void
    {
        $this->wrap(fn () => Response::success($this->networkService()->listInvitations(Request::query() ?? [])));
    }

    public function createInvitation(array $user): void
    {
        $this->wrap(function () use ($user): void {
            $body = Request::jsonBody();
            $inv = $this->networkService()->createInvitation($body);
            $this->audit->record($user, 'sharaf.invitation.create', 'sharaf_invitation', (int) ($inv['id'] ?? 0), [
                'issue_id' => $inv['issue_id'] ?? '',
                'target_role_id' => $inv['target_role_id'] ?? '',
            ]);
            Response::success(['invitation' => $inv], 201);
        });
    }

    public function updateInvitation(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $invId = (int) $id;
            $body = Request::jsonBody();
            $inv = $this->networkService()->updateInvitation($invId, $body);
            $this->audit->record($user, 'sharaf.invitation.update', 'sharaf_invitation', $invId, [
                'issue_id' => $inv['issue_id'] ?? '',
            ]);
            Response::success(['invitation' => $inv]);
        });
    }

    public function toggleInvitation(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $invId = (int) $id;
            $body = Request::jsonBody();
            $inv = $this->networkService()->toggleInvitationStatus($invId, $body);
            $this->audit->record($user, 'sharaf.invitation.toggle', 'sharaf_invitation', $invId, [
                'status' => $inv['status'] ?? '',
            ]);
            Response::success(['invitation' => $inv]);
        });
    }

    public function deleteInvitation(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $invId = (int) $id;
            $this->networkService()->deleteInvitation($invId);
            $this->audit->record($user, 'sharaf.invitation.delete', 'sharaf_invitation', $invId, []);
            Response::success(['deleted' => true]);
        });
    }

    public function listSubmissions(array $user): void
    {
        $this->wrap(fn () => Response::success($this->networkService()->listSubmissions(Request::query() ?? [])));
    }

    public function getSubmission(array $user, string $id): void
    {
        $this->wrap(fn () => Response::success($this->networkService()->getSubmissionDetail($id)));
    }

    public function reviewSubmission(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $body = Request::jsonBody();
            $res = $this->networkService()->reviewSubmission($user, $id, $body);
            $this->audit->record($user, 'sharaf.submission.review', 'sharaf_record', null, [
                'record_id' => $id,
                'decision' => (string) ($body['decision'] ?? ''),
                'new_status' => (string) ($res['new_status'] ?? ''),
            ]);
            Response::success($res);
        });
    }

    public function deleteSubmission(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $this->networkService()->deleteSubmission($id);
            $this->audit->record($user, 'sharaf.submission.delete', 'sharaf_record', null, [
                'record_id' => $id,
            ]);
            Response::success(['deleted' => true]);
        });
    }

    private function networkService(): AdminSharafNetworkService
    {
        if ($this->network === null) {
            throw new RuntimeException('SHARAF_NETWORK_SERVICE_NOT_BOUND');
        }
        return $this->network;
    }

    // --- اعضا، نقش‌ها، هماهنگ‌کنندگان، نشان‌ها و امتیازها ---

    public function listMembers(array $user): void
    {
        $this->wrap(fn () => Response::success($this->membersService()->listMembers(Request::query() ?? [])));
    }

    public function getMember(array $user, string $id): void
    {
        $this->wrap(fn () => Response::success($this->membersService()->getMemberDetail((int) $id)));
    }

    public function updateMember(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $memberId = (int) $id;
            $body = Request::jsonBody();
            $member = $this->membersService()->updateMember($memberId, $body);
            $this->audit->record($user, 'sharaf.member.update', 'sharaf_user', $memberId, [
                'role_id' => $member['role_id'] ?? '',
                'is_active' => $member['is_active'] ?? true,
                'is_coordinator' => $member['is_coordinator'] ?? false,
            ]);
            Response::success(['member' => $member]);
        });
    }

    public function toggleMember(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $memberId = (int) $id;
            $body = Request::jsonBody();
            $member = $this->membersService()->toggleMemberActive($memberId, $body);
            $this->audit->record($user, 'sharaf.member.toggle', 'sharaf_user', $memberId, [
                'is_active' => $member['is_active'] ?? true,
            ]);
            Response::success(['member' => $member]);
        });
    }

    public function awardMemberBadge(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $memberId = (int) $id;
            $body = Request::jsonBody();
            $badgeId = trim((string) ($body['badge_id'] ?? ''));
            if ($badgeId === '') {
                throw new InvalidArgumentException('BADGE_NOT_FOUND');
            }
            $res = $this->membersService()->awardBadge($memberId, $badgeId);
            $this->audit->record($user, 'sharaf.member.badge_award', 'sharaf_user', $memberId, [
                'badge_id' => $badgeId,
                'awarded' => $res['awarded'] ?? false,
            ]);
            Response::success($res);
        });
    }

    public function revokeMemberBadge(array $user, string $id, string $badgeId): void
    {
        $this->wrap(function () use ($user, $id, $badgeId): void {
            $memberId = (int) $id;
            $res = $this->membersService()->revokeBadge($memberId, trim($badgeId));
            $this->audit->record($user, 'sharaf.member.badge_revoke', 'sharaf_user', $memberId, [
                'badge_id' => trim($badgeId),
                'revoked' => $res['revoked'] ?? false,
            ]);
            Response::success($res);
        });
    }

    public function adjustMemberPoints(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $memberId = (int) $id;
            $body = Request::jsonBody();
            $delta = (int) ($body['delta'] ?? 0);
            $reason = trim((string) ($body['reason'] ?? ''));
            $res = $this->membersService()->adjustPoints($memberId, $delta);
            $this->audit->record($user, 'sharaf.member.points_adjust', 'sharaf_user', $memberId, [
                'delta' => $delta,
                'reason' => $reason,
                'impact_score' => $res['impact_score'] ?? 0,
            ]);
            Response::success($res);
        });
    }

    private function membersService(): AdminSharafMembersService
    {
        if ($this->members === null) {
            throw new RuntimeException('SHARAF_MEMBERS_SERVICE_NOT_BOUND');
        }
        return $this->members;
    }

    // --- بسته‌های سیاستی مجلس و پل پارلمان ---

    public function listParliamentPackets(array $user): void
    {
        $this->wrap(fn () => Response::success($this->parliamentService()->listPackets(Request::query() ?? [])));
    }

    public function listParliamentCandidates(array $user): void
    {
        $q = Request::query() ?? [];
        $issueId = isset($q['issue_id']) ? (string) $q['issue_id'] : null;
        $this->wrap(fn () => Response::success($this->parliamentService()->listCompileCandidates($issueId)));
    }

    public function getParliamentPacket(array $user, string $id): void
    {
        $this->wrap(fn () => Response::success($this->parliamentService()->getPacketDetail($id)));
    }

    public function compileParliamentPacket(array $user): void
    {
        $this->wrap(function () use ($user): void {
            $body = Request::jsonBody();
            $res = $this->parliamentService()->compilePacket($body);
            $pkt = $res['packet'] ?? [];
            $this->audit->record($user, 'sharaf.parliament.compile', 'sharaf_parliament_packet', null, [
                'packet_id' => $pkt['id'] ?? '',
                'packet_ref' => $pkt['packet_ref'] ?? '',
                'issue_id' => $pkt['issue_id'] ?? '',
                'included_count' => $pkt['included_count'] ?? 0,
            ]);
            Response::success($res, 201);
        });
    }

    public function updateParliamentPacket(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $body = Request::jsonBody();
            $res = $this->parliamentService()->updatePacket($id, $body);
            $pkt = $res['packet'] ?? [];
            $this->audit->record($user, 'sharaf.parliament.update', 'sharaf_parliament_packet', null, [
                'packet_id' => $id,
                'status' => $pkt['status'] ?? '',
            ]);
            Response::success($res);
        });
    }

    public function feedbackParliamentPacket(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $body = Request::jsonBody();
            $res = $this->parliamentService()->attachFeedback($id, $body);
            $pkt = $res['packet'] ?? [];
            $this->audit->record($user, 'sharaf.parliament.feedback', 'sharaf_parliament_packet', null, [
                'packet_id' => $id,
                'status' => $pkt['status'] ?? '',
            ]);
            Response::success($res);
        });
    }

    public function deleteParliamentPacket(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $this->parliamentService()->deletePacket($id);
            $this->audit->record($user, 'sharaf.parliament.delete', 'sharaf_parliament_packet', null, [
                'packet_id' => $id,
            ]);
            Response::success(['deleted' => true]);
        });
    }

    private function parliamentService(): AdminSharafParliamentService
    {
        if ($this->parliament === null) {
            throw new RuntimeException('SHARAF_PARLIAMENT_SERVICE_NOT_BOUND');
        }
        return $this->parliament;
    }

    // --- مأموریت‌های کاوش دانش‌آموزی و مدارس همکار ---

    public function listSchoolObservations(array $user): void
    {
        $this->wrap(fn () => Response::success($this->schoolService()->listObservations(Request::query() ?? [])));
    }

    public function getSchoolObservation(array $user, string $id): void
    {
        $this->wrap(fn () => Response::success(['observation' => $this->schoolService()->getObservation($id)]));
    }

    public function createSchoolObservation(array $user): void
    {
        $this->wrap(function () use ($user): void {
            $body = Request::jsonBody();
            $obs = $this->schoolService()->createObservation($body);
            $this->audit->record($user, 'sharaf.school_observation.create', 'sharaf_school_observation', null, [
                'observation_id' => $obs['id'] ?? '',
                'issue_id' => $obs['issue_id'] ?? '',
                'title_fa' => $obs['title_fa'] ?? '',
            ]);
            Response::success(['observation' => $obs], 201);
        });
    }

    public function updateSchoolObservation(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $body = Request::jsonBody();
            $obs = $this->schoolService()->updateObservation($id, $body);
            $this->audit->record($user, 'sharaf.school_observation.update', 'sharaf_school_observation', null, [
                'observation_id' => $id,
                'issue_id' => $obs['issue_id'] ?? '',
                'is_active' => $obs['is_active'] ?? true,
            ]);
            Response::success(['observation' => $obs]);
        });
    }

    public function toggleSchoolObservation(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $body = Request::jsonBody();
            $obs = $this->schoolService()->toggleObservation($id, $body);
            $this->audit->record($user, 'sharaf.school_observation.toggle', 'sharaf_school_observation', null, [
                'observation_id' => $id,
                'is_active' => $obs['is_active'] ?? true,
            ]);
            Response::success(['observation' => $obs]);
        });
    }

    public function deleteSchoolObservation(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $q = Request::query() ?? [];
            $force = ((string) ($q['force'] ?? '') === '1' || ($q['force'] ?? '') === 'true');
            $this->schoolService()->deleteObservation($id, $force);
            $this->audit->record($user, 'sharaf.school_observation.delete', 'sharaf_school_observation', null, [
                'observation_id' => $id,
                'force' => $force,
            ]);
            Response::success(['deleted' => true]);
        });
    }

    public function listSchoolMissions(array $user): void
    {
        $this->wrap(fn () => Response::success($this->schoolService()->listMissionSubmissions(Request::query() ?? [])));
    }

    public function getSchoolMission(array $user, string $id): void
    {
        $this->wrap(fn () => Response::success($this->schoolService()->getMissionSubmissionDetail($id)));
    }

    public function reviewSchoolMission(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $body = Request::jsonBody();
            $result = $this->schoolService()->reviewMissionSubmission($user, $id, $body);
            $this->audit->record($user, 'sharaf.school_mission.review', 'sharaf_record', null, [
                'record_id' => $id,
                'decision' => (string) ($body['decision'] ?? ''),
                'new_status' => (string) ($result['new_status'] ?? ''),
            ]);
            Response::success($result);
        });
    }

    public function deleteSchoolMission(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $this->schoolService()->deleteMissionSubmission($id);
            $this->audit->record($user, 'sharaf.school_mission.delete', 'sharaf_record', null, [
                'record_id' => $id,
            ]);
            Response::success(['deleted' => true]);
        });
    }

    private function schoolService(): AdminSharafSchoolService
    {
        if ($this->school === null) {
            throw new RuntimeException('SHARAF_SCHOOL_SERVICE_NOT_BOUND');
        }
        return $this->school;
    }

    // --- رویدادها، بسته‌های رسانه‌ای و نظارت میز کار شرف ---

    public function listEvents(array $user): void
    {
        $this->wrap(fn () => Response::success($this->contentService()->listEvents(Request::query() ?? [])));
    }

    public function getEvent(array $user, string $id): void
    {
        $this->wrap(fn () => Response::success(['event' => $this->contentService()->getEvent((int) $id)]));
    }

    public function createEvent(array $user): void
    {
        $this->wrap(function () use ($user): void {
            $body = Request::jsonBody();
            $ev = $this->contentService()->createEvent($body);
            $this->audit->record($user, 'sharaf.event.create', 'sharaf_event', (int) ($ev['id'] ?? 0), [
                'title_fa' => $ev['title_fa'] ?? '',
                'issue_id' => $ev['issue_id'] ?? null,
            ]);
            Response::success(['event' => $ev], 201);
        });
    }

    public function updateEvent(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $eventId = (int) $id;
            $body = Request::jsonBody();
            $ev = $this->contentService()->updateEvent($eventId, $body);
            $this->audit->record($user, 'sharaf.event.update', 'sharaf_event', $eventId, [
                'title_fa' => $ev['title_fa'] ?? '',
                'is_active' => $ev['is_active'] ?? true,
            ]);
            Response::success(['event' => $ev]);
        });
    }

    public function toggleEvent(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $eventId = (int) $id;
            $body = Request::jsonBody();
            $ev = $this->contentService()->toggleEvent($eventId, $body);
            $this->audit->record($user, 'sharaf.event.toggle', 'sharaf_event', $eventId, [
                'is_active' => $ev['is_active'] ?? true,
            ]);
            Response::success(['event' => $ev]);
        });
    }

    public function deleteEvent(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $eventId = (int) $id;
            $this->contentService()->deleteEvent($eventId);
            $this->audit->record($user, 'sharaf.event.delete', 'sharaf_event', $eventId, []);
            Response::success(['deleted' => true]);
        });
    }

    public function listPresskits(array $user): void
    {
        $q = Request::query() ?? [];
        $this->wrap(fn () => Response::success($this->contentService()->listPresskits(isset($q['q']) ? (string) $q['q'] : null)));
    }

    public function getPresskit(array $user, string $issueId): void
    {
        $this->wrap(fn () => Response::success($this->contentService()->getPresskitDetail($issueId)));
    }

    public function savePresskit(array $user, string $issueId): void
    {
        $this->wrap(function () use ($user, $issueId): void {
            $body = Request::jsonBody();
            $res = $this->contentService()->savePresskitBrief($issueId, $body);
            $this->audit->record($user, 'sharaf.presskit.save', 'sharaf_presskit_brief', null, [
                'issue_id' => $issueId,
            ]);
            Response::success($res);
        });
    }

    public function deletePresskit(array $user, string $issueId): void
    {
        $this->wrap(function () use ($user, $issueId): void {
            $this->contentService()->deletePresskitBrief($issueId);
            $this->audit->record($user, 'sharaf.presskit.reset', 'sharaf_presskit_brief', null, [
                'issue_id' => $issueId,
            ]);
            Response::success(['deleted' => true]);
        });
    }

    public function listWorkspaceMessages(array $user): void
    {
        $this->wrap(fn () => Response::success($this->contentService()->listWorkspaceMessages(Request::query() ?? [])));
    }

    public function postWorkspaceMessage(array $user): void
    {
        $this->wrap(function () use ($user): void {
            $body = Request::jsonBody();
            $msg = $this->contentService()->postWorkspaceMessage($body);
            $this->audit->record($user, 'sharaf.workspace_message.post', 'sharaf_workspace_message', (int) ($msg['id'] ?? 0), [
                'issue_id' => $msg['issue_id'] ?? '',
            ]);
            Response::success(['message' => $msg], 201);
        });
    }

    public function deleteWorkspaceMessage(array $user, string $id): void
    {
        $this->wrap(function () use ($user, $id): void {
            $msgId = (int) $id;
            $this->contentService()->deleteWorkspaceMessage($msgId);
            $this->audit->record($user, 'sharaf.workspace_message.delete', 'sharaf_workspace_message', $msgId, []);
            Response::success(['deleted' => true]);
        });
    }

    private function contentService(): AdminSharafContentService
    {
        if ($this->content === null) {
            throw new RuntimeException('SHARAF_CONTENT_SERVICE_NOT_BOUND');
        }
        return $this->content;
    }

    private function wrap(callable $fn): void
    {
        try {
            $fn();
        } catch (InvalidArgumentException $e) {
            $code = $e->getMessage();
            $map = [
                'VALIDATION' => [422, 'تکمیل همه فیلدهای الزامی (مسئله، عنوان، شرح، خروجی موردانتظار و نام راهنما) ضروری است.'],
                'ISSUE_NOT_FOUND' => [422, 'مسئله راهبردی انتخاب‌شده معتبر نیست یا فعال نیست.'],
                'ROLE_NOT_FOUND' => [422, 'نقش انتخاب‌شده معتبر نیست.'],
                'INVITATION_VALIDATION' => [422, 'مسئله، نقش، عنوان و شرح دعوت‌نامه الزامی است.'],
                'ISSUE_VALIDATION' => [422, 'عنوان، دسته‌بندی (کمیسیون) و خلاصه مسئله الزامی است.'],
                'ISSUE_ID_EXISTS' => [409, 'این شناسه مسئله قبلاً ثبت شده است؛ شناسه دیگری انتخاب کنید.'],
                'WORKGROUP_VALIDATION' => [422, 'نام کارگروه و نام دبیر/مسئول الزامی است.'],
                'INVALID_DECISION' => [422, 'تصمیم انتخاب‌شده معتبر نیست.'],
                'APPROACHES_REQUIRED' => [422, 'حداقل یک رویکرد یا محور بررسی برای فعالیت باید ثبت شود.'],
                'POINTS_VALIDATION' => [422, 'مقدار تغییر امتیاز باید غیرصفر و در بازه ۱۰٬۰۰۰- تا ۱۰٬۰۰۰+ باشد.'],
                'BADGE_NOT_FOUND' => [422, 'نشان انتخاب‌شده معتبر نیست.'],
                'PACKET_VALIDATION' => [422, 'مسئله، عنوان بسته، خلاصه سیاستی و انتخاب حداقل یک مشارکت تأییدشده الزامی است.'],
                'INVALID_PACKET_STATUS' => [422, 'وضعیت انتخاب‌شده برای بسته سیاستی معتبر نیست.'],
                'PACKET_FEEDBACK_REQUIRED' => [422, 'متن بازخورد کمیسیون یا نماینده مجلس الزامی است.'],
                'OBSERVATION_VALIDATION' => [422, 'مسئله، عنوان و شرح موقعیت کاوش الزامی است (یا فرمت شناسه نامعتبر است).'],
                'OBSERVATION_ID_EXISTS' => [409, 'این شناسه موقعیت کاوش قبلاً ثبت شده است؛ شناسه دیگری انتخاب کنید.'],
                'FEEDBACK_REQUIRED' => [422, 'متن بازخورد یا یادداشت مربی الزامی است.'],
                'EVENT_VALIDATION' => [422, 'برچسب، عنوان و زمان‌بندی رویداد الزامی است.'],
                'WORKSPACE_MSG_VALIDATION' => [422, 'انتخاب مسئله و نوشتن متن پیام الزامی است.'],
            ];
            [$status, $message] = $map[$code] ?? [422, $code];
            Response::error($code, $message, $status);
        } catch (RuntimeException $e) {
            $code = $e->getMessage();
            $map = [
                'STUDENT_TASK_NOT_FOUND' => [404, 'فعالیت دانشجویی مورد نظر یافت نشد.'],
                'SUBMISSION_NOT_FOUND' => [404, 'ارسال مورد نظر یافت نشد.'],
                'INVITATION_NOT_FOUND' => [404, 'دعوت‌نامه مورد نظر یافت نشد.'],
                'ISSUE_NOT_FOUND' => [404, 'مسئله راهبردی مورد نظر یافت نشد.'],
                'WORKGROUP_NOT_FOUND' => [404, 'کارگروه مورد نظر یافت نشد.'],
                'COLLABORATION_NOT_FOUND' => [404, 'درخواست همکاری مورد نظر یافت نشد.'],
                'PROPOSAL_NOT_FOUND' => [404, 'پیشنهاد مسئله مورد نظر یافت نشد.'],
                'MEMBER_NOT_FOUND' => [404, 'عضو شرف مورد نظر یافت نشد.'],
                'BADGE_NOT_FOUND' => [404, 'نشان مورد نظر یافت نشد.'],
                'PACKET_NOT_FOUND' => [404, 'بسته سیاستی مورد نظر یافت نشد.'],
                'OBSERVATION_NOT_FOUND' => [404, 'موقعیت کاوش دانش‌آموزی مورد نظر یافت نشد.'],
                'MISSION_SUBMISSION_NOT_FOUND' => [404, 'مأموریت دانش‌آموزی مورد نظر یافت نشد.'],
                'EVENT_NOT_FOUND' => [404, 'رویداد یا نشست مورد نظر یافت نشد.'],
                'WORKSPACE_MESSAGE_NOT_FOUND' => [404, 'پیام میز کار مورد نظر یافت نشد.'],
                'TASK_HAS_CLAIMS' => [409, 'برای این فعالیت مشارکت دانشجویی ثبت شده است. برای حفظ داده‌ها می‌توانید آن را غیرفعال کنید یا حذف قطعی را تأیید نمایید.'],
                'ISSUE_HAS_DATA' => [409, 'برای این مسئله مشارکت یا فعالیت دانشجویی ثبت شده است. می‌توانید آن را غیرفعال کنید یا حذف قطعی را تأیید نمایید.'],
                'OBSERVATION_HAS_SUBMISSIONS' => [409, 'برای این موقعیت کاوش، مأموریت دانش‌آموزی ثبت شده است. می‌توانید آن را غیرفعال کنید یا حذف قطعی را تأیید نمایید.'],
                'DRAFT_CANNOT_BE_REVIEWED' => [422, 'این رکورد هنوز در وضعیت «پیش‌نویس» است و ارسال نهایی نشده است؛ داوری فقط پس از ارسال نهایی امکان‌پذیر است.'],
            ];
            [$status, $message] = $map[$code] ?? [400, $code];
            Response::error($code, $message, $status);
        }
    }
}
