<?php

declare(strict_types=1);

namespace Parlink\Services;

require_once __DIR__ . '/../utils/Jwt.php';

use Parlink\Models\User;
use Parlink\Models\VirtualSession;
use Parlink\Utils\Jwt;
use RuntimeException;

/**
 * جلسات مجازی یک‌به‌چند (نماینده ↔ مردم حوزه).
 *
 * پخش تصویر/صدا روی SFU جداست (LiveKit). این سرویس فقط کشف، عضویت،
 * چت متنی، پرسش‌وپاسخ و یادآوری را مدیریت می‌کند و برای اتصال مدیا
 * توکن LiveKit صادر می‌کند؛ هیچ بایت مدیایی از PHP عبور نمی‌کند.
 */
final class VirtualSessionService
{
    public function __construct(
        private readonly array $config,
        private readonly VirtualSession $sessions,
        private readonly User $users,
        private readonly ?NotificationService $notifications = null,
    ) {
    }

    // -- کشف ------------------------------------------------------------------

    /** فهرست جلسات حوزهٔ بیننده — زنده‌ها اول. */
    public function listForViewer(array $viewer, ?string $scope = null, ?int $cityId = null): array
    {
        if ($scope === 'council' || ($cityId !== null && $cityId > 0)) {
            $cId = $cityId ?: (int) ($viewer['city_id'] ?? 0);
            $rows = $this->sessions->listForCouncil($cId > 0 ? $cId : null);
            return array_map([$this, 'present'], $rows);
        }
        $district = trim((string) ($viewer['electoral_district'] ?? ''));
        $rows = $this->sessions->listForDistrict($district !== '' ? $district : null);
        return array_map([$this, 'present'], $rows);
    }

    /** فهرست جلسات شورای شهر خاص. */
    public function listForCouncil(array $viewer, ?int $cityId = null, ?int $councilId = null): array
    {
        $cId = $cityId ?: (int) ($viewer['city_id'] ?? 0);
        $rows = $this->sessions->listForCouncil($cId > 0 ? $cId : null, $councilId);
        return array_map([$this, 'present'], $rows);
    }

    /** جلسات خود شهروند (عضو شده‌ها). */
    public function listMine(array $viewer): array
    {
        $rows = $this->sessions->listMine((int) $viewer['id']);
        return array_map([$this, 'present'], $rows);
    }

    /** جلسات یک نماینده — برای داشبورد دفتر. */
    public function listForRepOwner(array $user): array
    {
        $ownerId = $this->resolveOwnerId($user);
        $rows = $this->sessions->listForRep($ownerId);
        return array_map([$this, 'present'], $rows);
    }

    /** جلسات یک نماینده بر اساس شناسه کاربری نماینده (برای مشاهده شهروندان). */
    public function listForRepUserId(int $repUserId): array
    {
        $rows = $this->sessions->listForRep($repUserId);
        return array_map([$this, 'present'], $rows);
    }

    /** فهرست تمام جلسات برای پنل مدیریت ادمین. */
    public function listAllForAdmin(array $adminUser, ?string $status = null, int $limit = 100, ?string $scope = null): array
    {
        $role = (string) ($adminUser['role'] ?? '');
        if ($role !== 'admin') {
            throw new RuntimeException('FORBIDDEN');
        }
        $rows = $this->sessions->listAllForAdmin($limit, $status, $scope);
        return array_map([$this, 'present'], $rows);
    }

    /** @return array<string, mixed> */
    public function show(array $viewer, int $sessionId): array
    {
        $session = $this->sessions->findEnriched($sessionId, (int) $viewer['id']);
        if ($session === null) {
            throw new RuntimeException('SESSION_NOT_FOUND');
        }
        $this->assertVisible($viewer, $session);
        return $this->present($session);
    }

    // -- مدیریت (نماینده/دفتر/ادمین) --------------------------------------------

    /** @return array<string, mixed> */
    public function schedule(array $user, array $input): array
    {
        $scope = (string) ($input['scope'] ?? 'parliament');
        $isCouncil = $scope === 'council' || !empty($input['councilId']) || !empty($input['councilMemberId']) || !empty($input['cityId']);

        if ($isCouncil) {
            $role = (string) ($user['role'] ?? '');
            if (!in_array($role, ['admin', 'council_member', 'representative', 'office_chief'], true)) {
                throw new RuntimeException('FORBIDDEN');
            }
            $title = trim((string) ($input['title'] ?? ''));
            if ($title === '') {
                throw new RuntimeException('VALIDATION_EMPTY');
            }
            if (mb_strlen($title) > 255) {
                throw new RuntimeException('TITLE_TOO_LONG');
            }

            $scheduledAt = $this->parseDateTime($input['scheduledAt'] ?? $input['scheduled_at'] ?? null);
            $maxParticipants = isset($input['maxParticipants'])
                ? max(0, (int) $input['maxParticipants'])
                : null;
            $councilId = isset($input['councilId']) && is_numeric($input['councilId']) ? (int) $input['councilId'] : null;
            $councilMemberId = isset($input['councilMemberId']) && is_numeric($input['councilMemberId']) ? (int) $input['councilMemberId'] : null;
            $cityId = isset($input['cityId']) && is_numeric($input['cityId']) ? (int) $input['cityId'] : null;

            $id = $this->sessions->create([
                'repUserId' => null,
                'createdByUserId' => (int) $user['id'],
                'title' => $title,
                'description' => $this->optionalText($input['description'] ?? null, 2000),
                'electoralDistrict' => null,
                'status' => 'scheduled',
                'scheduledAt' => $scheduledAt,
                'livekitRoom' => null,
                'maxParticipants' => $maxParticipants > 0 ? $maxParticipants : null,
                'scope' => 'council',
                'councilId' => $councilId,
                'councilMemberId' => $councilMemberId,
                'cityId' => $cityId,
            ]);

            $room = 'vs-council-' . $id . '-' . substr(bin2hex(random_bytes(4)), 0, 8);
            $this->sessions->update($id, ['livekit_room' => $room]);

            $session = $this->sessions->findEnriched($id, (int) $user['id']);
            if ($session === null) {
                throw new RuntimeException('SERVER_ERROR');
            }
            return $this->present($session);
        }

        $ownerId = $this->resolveOwnerId($user);
        $title = trim((string) ($input['title'] ?? ''));
        if ($title === '') {
            throw new RuntimeException('VALIDATION_EMPTY');
        }
        if (mb_strlen($title) > 255) {
            throw new RuntimeException('TITLE_TOO_LONG');
        }

        $owner = $this->users->findById($ownerId);
        if ($owner === null) {
            throw new RuntimeException('REP_NOT_FOUND');
        }

        $scheduledAt = $this->parseDateTime($input['scheduledAt'] ?? $input['scheduled_at'] ?? null);
        $maxParticipants = isset($input['maxParticipants'])
            ? max(0, (int) $input['maxParticipants'])
            : null;

        $id = $this->sessions->create([
            'repUserId' => $ownerId,
            'createdByUserId' => (int) $user['id'],
            'title' => $title,
            'description' => $this->optionalText($input['description'] ?? null, 2000),
            'electoralDistrict' => trim((string) ($owner['electoral_district'] ?? '')) ?: null,
            'status' => 'scheduled',
            'scheduledAt' => $scheduledAt,
            'livekitRoom' => null,
            'maxParticipants' => $maxParticipants > 0 ? $maxParticipants : null,
            'scope' => 'parliament',
        ]);

        $room = 'vs-' . $id . '-' . substr(bin2hex(random_bytes(4)), 0, 8);
        $this->sessions->update($id, ['livekit_room' => $room]);

        $session = $this->sessions->findEnriched($id, (int) $user['id']);
        if ($session === null) {
            throw new RuntimeException('SERVER_ERROR');
        }

        // اطلاع به دنبال‌کنندگان نماینده (مثل پست لایو).
        $this->notifications?->notifyFollowersOfRep(
            $ownerId,
            'جلسه مجازی جدید از ' . $this->displayName($owner),
            $title,
            'virtual_session',
            (string) $id,
            'vs-sched:' . $id,
        );

        return $this->present($session);
    }

    /** @return array<string, mixed> */
    public function updateScheduled(array $user, int $sessionId, array $input): array
    {
        $session = $this->getOwned($user, $sessionId);
        if (($session['status'] ?? '') !== 'scheduled') {
            throw new RuntimeException('SESSION_NOT_EDITABLE');
        }
        $fields = [];
        if (array_key_exists('title', $input)) {
            $title = trim((string) $input['title']);
            if ($title === '') {
                throw new RuntimeException('VALIDATION_EMPTY');
            }
            $fields['title'] = mb_substr($title, 0, 255);
        }
        if (array_key_exists('description', $input)) {
            $fields['description'] = $this->optionalText($input['description'], 2000);
        }
        if (array_key_exists('scheduledAt', $input) || array_key_exists('scheduled_at', $input)) {
            $fields['scheduled_at'] = $this->parseDateTime($input['scheduledAt'] ?? $input['scheduled_at'] ?? null);
        }
        if (array_key_exists('maxParticipants', $input)) {
            $max = (int) $input['maxParticipants'];
            $fields['max_participants'] = $max > 0 ? $max : null;
        }
        if ($fields !== []) {
            $this->sessions->update($sessionId, $fields);
        }
        $fresh = $this->sessions->findEnriched($sessionId, (int) $user['id']);
        if ($fresh === null) {
            throw new RuntimeException('SERVER_ERROR');
        }
        return $this->present($fresh);
    }

    /** @return array<string, mixed> */
    public function start(array $user, int $sessionId): array
    {
        $session = $this->getOwned($user, $sessionId);
        $status = (string) ($session['status'] ?? '');
        if ($status === 'live') {
            return $this->present($this->sessions->findEnriched($sessionId, (int) $user['id']) ?? $session);
        }
        if ($status !== 'scheduled') {
            throw new RuntimeException('SESSION_CANNOT_START');
        }
        $this->sessions->update($sessionId, [
            'status' => 'live',
            'started_at' => date('Y-m-d H:i:s'),
        ]);
        // خود نماینده هم عضو اتاق می‌شود تا شمارش و چت یکدست باشد.
        $this->sessions->join($sessionId, (int) $session['rep_user_id']);

        $fresh = $this->sessions->findEnriched($sessionId, (int) $user['id']);
        if ($fresh === null) {
            throw new RuntimeException('SERVER_ERROR');
        }

        // یادآوری به علاقه‌مندان + دنبال‌کنندگان.
        $title = (string) ($fresh['title'] ?? 'جلسه مجازی');
        foreach ($this->sessions->reminderUserIds($sessionId) as $uid) {
            $this->notifications?->notifyUser(
                $uid,
                'sessions',
                'جلسه مجازی شروع شد',
                $title,
                'virtual_session',
                (string) $sessionId,
                'vs-start:' . $sessionId,
                'notifyOnSessions',
            );
        }
        $this->notifications?->notifyFollowersOfRep(
            (int) $session['rep_user_id'],
            'پخش زنده جلسه مجازی',
            $title,
            'virtual_session',
            (string) $sessionId,
            'vs-live:' . $sessionId,
        );

        return $this->present($fresh);
    }

    /** @return array<string, mixed> */
    public function end(array $user, int $sessionId, array $input): array
    {
        $session = $this->getOwned($user, $sessionId);
        if ((string) ($session['status'] ?? '') !== 'live') {
            throw new RuntimeException('SESSION_NOT_LIVE');
        }
        $fields = [
            'status' => 'ended',
            'ended_at' => date('Y-m-d H:i:s'),
        ];
        $recording = trim((string) ($input['recordingUrl'] ?? $input['recording_url'] ?? ''));
        if ($recording !== '') {
            $fields['recording_url'] = mb_substr($recording, 0, 512);
        }
        $peak = $this->sessions->liveCount($sessionId);
        $fields['peak_participants'] = max($peak, (int) ($session['peak_participants'] ?? 0));
        $this->sessions->update($sessionId, $fields);

        $fresh = $this->sessions->findEnriched($sessionId, (int) $user['id']);
        if ($fresh === null) {
            throw new RuntimeException('SERVER_ERROR');
        }
        return $this->present($fresh);
    }

    /** @return array<string, mixed> */
    public function cancel(array $user, int $sessionId): array
    {
        $session = $this->getOwned($user, $sessionId);
        if ((string) ($session['status'] ?? '') !== 'scheduled') {
            throw new RuntimeException('SESSION_CANNOT_CANCEL');
        }
        $this->sessions->update($sessionId, ['status' => 'cancelled']);
        $fresh = $this->sessions->findEnriched($sessionId, (int) $user['id']);
        if ($fresh === null) {
            throw new RuntimeException('SERVER_ERROR');
        }
        return $this->present($fresh);
    }

    /** ثبت یا به‌روزرسانی لینک ویدیوی ضبط‌شده جلسه. */
    public function updateRecordingUrl(array $user, int $sessionId, string $recordingUrl): array
    {
        $session = $this->getOwned($user, $sessionId);
        $cleanUrl = trim($recordingUrl);
        $this->sessions->update($sessionId, [
            'recording_url' => $cleanUrl !== '' ? mb_substr($cleanUrl, 0, 512) : null,
        ]);
        $fresh = $this->sessions->findEnriched($sessionId, (int) $user['id']);
        if ($fresh === null) {
            throw new RuntimeException('SERVER_ERROR');
        }
        return $this->present($fresh);
    }

    // -- عضویت و مدیا ------------------------------------------------------------

    /**
     * عضویت در جلسه زنده + صدور توکن LiveKit برای اتصال مستقیم به SFU.
     *
     * @return array<string, mixed>
     */
    public function join(array $viewer, int $sessionId): array
    {
        $session = $this->sessions->findEnriched($sessionId, (int) $viewer['id']);
        if ($session === null) {
            throw new RuntimeException('SESSION_NOT_FOUND');
        }
        $this->assertVisible($viewer, $session);
        if ((string) ($session['status'] ?? '') !== 'live') {
            throw new RuntimeException('SESSION_NOT_LIVE');
        }
        $max = isset($session['max_participants']) && $session['max_participants'] !== null
            ? (int) $session['max_participants']
            : 0;
        $live = (int) ($session['live_participants'] ?? 0);
        if ($max > 0 && $live >= $max && !$this->sessions->isParticipant($sessionId, (int) $viewer['id'])) {
            throw new RuntimeException('SESSION_FULL');
        }

        $this->sessions->join($sessionId, (int) $viewer['id']);
        $isHost = $this->isOwnerSide($viewer, $session);

        return [
            'session' => $this->present($this->sessions->findEnriched($sessionId, (int) $viewer['id']) ?? $session),
            'media' => $this->mediaJoin((int) $viewer['id'], $this->displayName($viewer), $session, $isHost),
        ];
    }

    public function leave(array $viewer, int $sessionId): void
    {
        $session = $this->sessions->findById($sessionId);
        if ($session === null) {
            throw new RuntimeException('SESSION_NOT_FOUND');
        }
        $this->sessions->leave($sessionId, (int) $viewer['id']);
    }

    // -- چت متنی ------------------------------------------------------------------

    /** @return list<array<string, mixed>> */
    public function chatMessages(array $viewer, int $sessionId, int $limit = 50, int $afterId = 0): array
    {
        $session = $this->sessions->findById($sessionId);
        if ($session === null) {
            throw new RuntimeException('SESSION_NOT_FOUND');
        }
        $this->assertParticipant($viewer, $sessionId);
        $rows = $this->sessions->messages($sessionId, min(100, max(1, $limit)), $afterId);
        return array_map(static fn (array $m): array => [
            'id' => (int) $m['id'],
            'userId' => (int) $m['user_id'],
            'authorName' => (string) ($m['author_name'] ?? ''),
            'authorAvatar' => $m['author_avatar'] ?? null,
            'authorRole' => (string) ($m['author_role'] ?? ''),
            'body' => (string) $m['body'],
            'createdAt' => (string) $m['created_at'],
        ], $rows);
    }

    /** @return array<string, mixed> */
    public function postChatMessage(array $viewer, int $sessionId, array $input): array
    {
        $session = $this->sessions->findById($sessionId);
        if ($session === null) {
            throw new RuntimeException('SESSION_NOT_FOUND');
        }
        if ((string) ($session['status'] ?? '') !== 'live') {
            throw new RuntimeException('SESSION_NOT_LIVE');
        }
        $this->assertParticipant($viewer, $sessionId);
        $body = trim((string) ($input['body'] ?? $input['message'] ?? ''));
        if ($body === '') {
            throw new RuntimeException('VALIDATION_EMPTY');
        }
        if (mb_strlen($body) > 1000) {
            throw new RuntimeException('MESSAGE_TOO_LONG');
        }
        $id = $this->sessions->addMessage($sessionId, (int) $viewer['id'], $body);
        return [
            'id' => $id,
            'userId' => (int) $viewer['id'],
            'authorName' => $this->displayName($viewer),
            'body' => $body,
        ];
    }

    // -- پرسش‌وپاسخ -------------------------------------------------------------------

    /** @return list<array<string, mixed>> */
    public function questions(array $viewer, int $sessionId): array
    {
        $session = $this->sessions->findById($sessionId);
        if ($session === null) {
            throw new RuntimeException('SESSION_NOT_FOUND');
        }
        $this->assertParticipant($viewer, $sessionId);
        return array_map([$this, 'presentQuestion'], $this->sessions->questions($sessionId, (int) $viewer['id']));
    }

    /** @return array<string, mixed> */
    public function askQuestion(array $viewer, int $sessionId, array $input): array
    {
        $session = $this->sessions->findById($sessionId);
        if ($session === null) {
            throw new RuntimeException('SESSION_NOT_FOUND');
        }
        if ((string) ($session['status'] ?? '') !== 'live') {
            throw new RuntimeException('SESSION_NOT_LIVE');
        }
        $this->assertParticipant($viewer, $sessionId);
        $body = trim((string) ($input['body'] ?? $input['question'] ?? ''));
        if ($body === '') {
            throw new RuntimeException('VALIDATION_EMPTY');
        }
        if (mb_strlen($body) > 1000) {
            throw new RuntimeException('MESSAGE_TOO_LONG');
        }
        $id = $this->sessions->addQuestion($sessionId, (int) $viewer['id'], $body);

        // پرسش جدید به دفتر نماینده اطلاع داده می‌شود.
        $this->notifications?->notifyOfficeStaff(
            (int) $session['rep_user_id'],
            'sessions',
            'پرسش جدید در جلسه مجازی',
            mb_substr($body, 0, 160),
            'virtual_session_question',
            (string) $id,
            'vs-q:' . $id,
            'notifyOnSessions',
        );

        return [
            'id' => $id,
            'body' => $body,
        ];
    }

    /** @return array{liked:bool, likeCount:int} */
    public function toggleQuestionLike(array $viewer, int $questionId): array
    {
        $question = $this->sessions->findQuestionById($questionId);
        if ($question === null) {
            throw new RuntimeException('QUESTION_NOT_FOUND');
        }
        $this->assertParticipant($viewer, (int) $question['session_id']);
        return $this->sessions->toggleQuestionLike($questionId, (int) $viewer['id']);
    }

    /** @return array<string, mixed> */
    public function answerQuestion(array $user, int $questionId, array $input): array
    {
        $question = $this->sessions->findQuestionById($questionId);
        if ($question === null) {
            throw new RuntimeException('QUESTION_NOT_FOUND');
        }
        $session = $this->sessions->findById((int) $question['session_id']);
        if ($session === null) {
            throw new RuntimeException('SESSION_NOT_FOUND');
        }
        $this->assertOwnerSide($user, $session);
        $answer = trim((string) ($input['answer'] ?? $input['answerText'] ?? $input['body'] ?? ''));
        if ($answer === '') {
            throw new RuntimeException('VALIDATION_EMPTY');
        }
        $this->sessions->answerQuestion($questionId, mb_substr($answer, 0, 2000));

        $this->notifications?->notifyUser(
            (int) $question['user_id'],
            'sessions',
            'پاسخ نماینده به پرسش شما',
            mb_substr($answer, 0, 200),
            'virtual_session_question',
            (string) $questionId,
            'vs-qa:' . $questionId,
            'notifyOnSessions',
        );

        return ['id' => $questionId, 'answered' => true];
    }

    // -- یادآوری ---------------------------------------------------------------------

    /** @return array{reminded:bool} */
    public function toggleReminder(array $viewer, int $sessionId): array
    {
        $session = $this->sessions->findById($sessionId);
        if ($session === null) {
            throw new RuntimeException('SESSION_NOT_FOUND');
        }
        if ((string) ($session['status'] ?? '') !== 'scheduled') {
            throw new RuntimeException('REMINDER_ONLY_SCHEDULED');
        }
        $reminded = $this->sessions->toggleReminder($sessionId, (int) $viewer['id']);
        return ['reminded' => $reminded];
    }

    // -- وب‌هوک LiveKit (پایان روم) ----------------------------------------------------

    public function handleRoomFinished(string $roomName): bool
    {
        if ($roomName === '') {
            return false;
        }
        return $this->closeRoomByName($roomName);
    }

    // -- کمک‌کننده‌ها -------------------------------------------------------------------

    /** @param array<string, mixed> $row @return array<string, mixed> */
    private function present(array $row): array
    {
        $scope = (string) ($row['scope'] ?? 'parliament');
        $defaultHost = $scope === 'council' ? 'عضو شورا' : 'نماینده';
        return [
            'id' => (int) $row['id'],
            'repUserId' => (int) ($row['rep_user_id'] ?? 0),
            'repName' => trim((string) ($row['rep_name'] ?? '')) !== ''
                ? trim((string) $row['rep_name'])
                : $defaultHost,
            'repAvatar' => $row['rep_avatar'] ?? null,
            'title' => (string) $row['title'],
            'description' => $row['description'] ?? null,
            'electoralDistrict' => $row['electoral_district'] ?? ($row['city_name'] ?? null),
            'scope' => $scope,
            'councilId' => isset($row['council_id']) && $row['council_id'] !== null ? (int) $row['council_id'] : null,
            'councilMemberId' => isset($row['council_member_id']) && $row['council_member_id'] !== null ? (int) $row['council_member_id'] : null,
            'cityId' => isset($row['city_id']) && $row['city_id'] !== null ? (int) $row['city_id'] : null,
            'cityName' => $row['city_name'] ?? null,
            'hostRole' => $row['host_role'] ?? ($scope === 'council' ? 'عضو شورا' : 'نماینده مجلس'),
            'hostCommission' => $row['host_commission'] ?? null,
            'status' => (string) ($row['status'] ?? 'scheduled'),
            'scheduledAt' => $row['scheduled_at'] ?? null,
            'startedAt' => $row['started_at'] ?? null,
            'endedAt' => $row['ended_at'] ?? null,
            'maxParticipants' => isset($row['max_participants']) && $row['max_participants'] !== null
                ? (int) $row['max_participants'] : null,
            'liveParticipants' => (int) ($row['live_participants'] ?? 0),
            'totalParticipants' => (int) ($row['total_participants'] ?? 0),
            'peakParticipants' => (int) ($row['peak_participants'] ?? 0),
            'recordingUrl' => $row['recording_url'] ?? null,
            'joinedByMe' => (bool) ($row['joinedByMe'] ?? false),
            'remindedByMe' => (bool) ($row['remindedByMe'] ?? false),
            'createdAt' => (string) ($row['created_at'] ?? ''),
        ];
    }

    /** @param array<string, mixed> $row @return array<string, mixed> */
    private function presentQuestion(array $row): array
    {
        return [
            'id' => (int) $row['id'],
            'userId' => (int) $row['user_id'],
            'authorName' => (string) ($row['author_name'] ?? ''),
            'authorAvatar' => $row['author_avatar'] ?? null,
            'body' => (string) $row['body'],
            'answerText' => $row['answer_text'] ?? null,
            'isAnswered' => (int) ($row['is_answered'] ?? 0) === 1,
            'answeredAt' => $row['answered_at'] ?? null,
            'likeCount' => (int) ($row['like_count'] ?? 0),
            'likedByMe' => (bool) ($row['likedByMe'] ?? false),
            'createdAt' => (string) ($row['created_at'] ?? ''),
        ];
    }

    /**
     * اطلاعات اتصال مدیا برای کلاینت — کلاینت مستقیم به SFU وصل می‌شود.
     *
     * @param array<string, mixed> $session
     * @return array<string, mixed>
     */
    private function mediaJoin(int $userId, string $displayName, array $session, bool $isHost): array
    {
        $lk = $this->config['livekit'] ?? [];
        $enabled = ($lk['enabled'] ?? false) === true
            && trim((string) ($lk['url'] ?? '')) !== ''
            && trim((string) ($lk['api_key'] ?? '')) !== ''
            && trim((string) ($lk['api_secret'] ?? '')) !== '';
        $room = (string) ($session['livekit_room'] ?? '');
        if (!$enabled || $room === '') {
            return ['mode' => 'none', 'room' => $room !== '' ? $room : null];
        }

        $ttl = max(300, (int) ($lk['token_ttl_seconds'] ?? 3600));
        $now = time();
        // توکن دسترسی LiveKit (JWT با HS256) — ساختار استاندارد grant ویدیو.
        $token = Jwt::encode([
            'iss' => (string) $lk['api_key'],
            'sub' => 'u' . $userId,
            'name' => mb_substr($displayName, 0, 64),
            'nbf' => $now - 30,
            'exp' => $now + $ttl,
            'video' => [
                'room' => $room,
                'roomJoin' => true,
                // فقط نماینده منتشر می‌کند؛ مردم فقط مشترک‌اند (یک‌به‌چند).
                'canPublish' => $isHost,
                'canSubscribe' => true,
                'canPublishData' => true,
            ],
        ], (string) $lk['api_secret']);

        return [
            'mode' => 'livekit',
            'url' => (string) $lk['url'],
            'room' => $room,
            'token' => $token,
            'canPublish' => $isHost,
        ];
    }

    private function closeRoomByName(string $roomName): bool
    {
        $db = $this->sessionsDb();
        $stmt = $db->prepare(
            'SELECT id FROM virtual_sessions WHERE livekit_room = :room AND status = \'live\' LIMIT 1'
        );
        $stmt->execute(['room' => $roomName]);
        $id = $stmt->fetchColumn();
        if ($id === false) {
            return false;
        }
        $session = $this->sessions->findById((int) $id);
        if ($session === null) {
            return false;
        }
        $peak = $this->sessions->liveCount((int) $id);
        $this->sessions->update((int) $id, [
            'status' => 'ended',
            'ended_at' => date('Y-m-d H:i:s'),
            'peak_participants' => max($peak, (int) ($session['peak_participants'] ?? 0)),
        ]);
        return true;
    }

    private function sessionsDb(): \PDO
    {
        $prop = new \ReflectionProperty($this->sessions, 'db');
        $prop->setAccessible(true);
        /** @var \PDO $db */
        $db = $prop->getValue($this->sessions);
        return $db;
    }

    /** @param array<string, mixed> $user */
    private function resolveOwnerId(array $user): int
    {
        $role = (string) ($user['role'] ?? '');
        $selfId = (int) ($user['id'] ?? 0);
        if (!in_array($role, ['representative', 'office_chief', 'admin'], true)) {
            throw new RuntimeException('FORBIDDEN');
        }
        if ($role === 'office_chief') {
            $supervisorId = isset($user['supervisor_user_id']) && $user['supervisor_user_id'] !== null
                ? (int) $user['supervisor_user_id']
                : 0;
            if ($supervisorId <= 0) {
                throw new RuntimeException('NO_SUPERVISOR');
            }
            return $supervisorId;
        }
        return $selfId;
    }

    /** @param array<string, mixed> $user @return array<string, mixed> */
    private function getOwned(array $user, int $sessionId): array
    {
        $session = $this->sessions->findById($sessionId);
        if ($session === null) {
            throw new RuntimeException('SESSION_NOT_FOUND');
        }
        $this->assertOwnerSide($user, $session);
        return $session;
    }

    /** @param array<string, mixed> $user @param array<string, mixed> $session */
    private function assertOwnerSide(array $user, array $session): void
    {
        $role = (string) ($user['role'] ?? '');
        if ($role === 'admin') {
            return;
        }
        $scope = (string) ($session['scope'] ?? 'parliament');
        if ($scope === 'council') {
            if ((int) $user['id'] === (int) ($session['created_by_user_id'] ?? 0)) {
                return;
            }
            if ($role === 'council_member') {
                return;
            }
        }
        $ownerId = (int) ($session['rep_user_id'] ?? 0);
        if ($role === 'representative' && (int) $user['id'] === $ownerId) {
            return;
        }
        if ($role === 'office_chief'
            && isset($user['supervisor_user_id'])
            && (int) $user['supervisor_user_id'] === $ownerId
        ) {
            return;
        }
        throw new RuntimeException('FORBIDDEN');
    }

    /** @param array<string, mixed> $user @param array<string, mixed> $session */
    private function isOwnerSide(array $user, array $session): bool
    {
        try {
            $this->assertOwnerSide($user, $session);
            return true;
        } catch (RuntimeException) {
            return false;
        }
    }

    /** @param array<string, mixed> $viewer @param array<string, mixed> $session */
    private function assertVisible(array $viewer, array $session): void
    {
        if ($this->isOwnerSide($viewer, $session)) {
            return;
        }
        $scope = (string) ($session['scope'] ?? 'parliament');
        if ($scope === 'council') {
            return;
        }
        $sessionDistrict = trim((string) ($session['electoral_district'] ?? ''));
        if ($sessionDistrict === '') {
            return;
        }
        $viewerDistrict = trim((string) ($viewer['electoral_district'] ?? ''));
        if ($viewerDistrict === '' || $viewerDistrict !== $sessionDistrict) {
            throw new RuntimeException('FORBIDDEN');
        }
    }

    /** @param array<string, mixed> $viewer */
    private function assertParticipant(array $viewer, int $sessionId): void
    {
        if (($viewer['role'] ?? '') === 'admin') {
            return;
        }
        if (!$this->sessions->isParticipant($sessionId, (int) $viewer['id'])) {
            throw new RuntimeException('NOT_PARTICIPANT');
        }
    }

    /** @param array<string, mixed> $user */
    private function displayName(array $user): string
    {
        $name = trim(
            trim((string) ($user['first_name'] ?? '')) . ' ' . trim((string) ($user['last_name'] ?? ''))
        );
        return $name !== '' ? $name : 'کاربر';
    }

    private function optionalText(mixed $value, int $max): ?string
    {
        $text = trim((string) ($value ?? ''));
        if ($text === '') {
            return null;
        }
        return mb_substr($text, 0, $max);
    }

    private function parseDateTime(mixed $value): ?string
    {
        if ($value === null) {
            return null;
        }
        $raw = trim((string) $value);
        if ($raw === '') {
            return null;
        }
        $ts = strtotime($raw);
        if ($ts === false) {
            throw new RuntimeException('INVALID_DATETIME');
        }
        return date('Y-m-d H:i:s', $ts);
    }
}
