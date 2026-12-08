<?php

declare(strict_types=1);

namespace Parlink\Api\VirtualSessions;

use Parlink\Core\Response;
use Parlink\Services\VirtualSessionService;
use Parlink\Utils\Request;
use RuntimeException;

/**
 * جلسات مجازی یک‌به‌چند (نماینده ↔ مردم حوزه).
 */
final class VirtualSessionController
{
    /** @var array<string, mixed> */
    private readonly array $config;

    public function __construct(
        private readonly VirtualSessionService $service,
        array $config = [],
    ) {
        $this->config = $config;
    }

    /** فهرست جلسات حوزهٔ بیننده یا شورای شهر — زنده‌ها اول؛ یا فیلتر بر اساس نماینده خاص. */
    public function index(array $user): void
    {
        try {
            $scope = Request::query('scope');
            $cityId = Request::query('cityId') ?? Request::query('city_id');
            $cityIdInt = ($cityId !== null && is_numeric($cityId)) ? (int) $cityId : null;
            $repUserId = Request::query('repUserId') ?? Request::query('rep_user_id');
            if ($repUserId !== null && is_numeric($repUserId)) {
                Response::success(['sessions' => $this->service->listForRepUserId((int) $repUserId)]);
                return;
            }
            Response::success(['sessions' => $this->service->listForViewer($user, $scope, $cityIdInt)]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    /** جلساتی که خود کاربر عضو آن‌هاست. */
    public function mine(array $user): void
    {
        try {
            Response::success(['sessions' => $this->service->listMine($user)]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    /** جلسات یک نماینده — داشبورد دفتر. */
    public function repSessions(array $user): void
    {
        try {
            Response::success(['sessions' => $this->service->listForRepOwner($user)]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function show(array $user, string $id): void
    {
        try {
            Response::success(['session' => $this->service->show($user, (int) $id)]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function schedule(array $user): void
    {
        try {
            Response::success(
                ['session' => $this->service->schedule($user, Request::jsonBody())],
                201
            );
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function update(array $user, string $id): void
    {
        try {
            Response::success([
                'session' => $this->service->updateScheduled($user, (int) $id, Request::jsonBody()),
            ]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function start(array $user, string $id): void
    {
        try {
            Response::success(['session' => $this->service->start($user, (int) $id)]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function end(array $user, string $id): void
    {
        try {
            Response::success([
                'session' => $this->service->end($user, (int) $id, Request::jsonBody()),
            ]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function cancel(array $user, string $id): void
    {
        try {
            Response::success(['session' => $this->service->cancel($user, (int) $id)]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function join(array $user, string $id): void
    {
        try {
            $result = $this->service->join($user, (int) $id);
            Response::success($result);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function leave(array $user, string $id): void
    {
        try {
            $this->service->leave($user, (int) $id);
            Response::success(['message' => 'از جلسه خارج شدید.']);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function messages(array $user, string $id): void
    {
        try {
            $limit = (int) (Request::query('limit') ?? 50);
            $afterId = (int) (Request::query('afterId') ?? Request::query('after_id') ?? 0);
            Response::success([
                'messages' => $this->service->chatMessages($user, (int) $id, $limit, $afterId),
            ]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function sendMessage(array $user, string $id): void
    {
        try {
            Response::success(
                ['message' => $this->service->postChatMessage($user, (int) $id, Request::jsonBody())],
                201
            );
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function questions(array $user, string $id): void
    {
        try {
            Response::success(['questions' => $this->service->questions($user, (int) $id)]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function askQuestion(array $user, string $id): void
    {
        try {
            Response::success(
                ['question' => $this->service->askQuestion($user, (int) $id, Request::jsonBody())],
                201
            );
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function likeQuestion(array $user, string $questionId): void
    {
        try {
            Response::success($this->service->toggleQuestionLike($user, (int) $questionId));
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function answerQuestion(array $user, string $questionId): void
    {
        try {
            Response::success(
                $this->service->answerQuestion($user, (int) $questionId, Request::jsonBody())
            );
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    public function toggleReminder(array $user, string $id): void
    {
        try {
            Response::success($this->service->toggleReminder($user, (int) $id));
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    /**
     * وب‌هوک LiveKit — پایان روم (room_finished) جلسه را ended می‌کند.
     * احراز با توکن مشترک Authorization: Bearer <webhook_secret>.
     */
    public function livekitWebhook(): void
    {
        try {
            $lk = $this->config['livekit'] ?? [];
            $secret = trim((string) ($lk['webhook_secret'] ?? ''));
            if ($secret === '') {
                Response::error('WEBHOOK_DISABLED', 'وب‌هوک پیکربندی نشده است.', 503);
            }
            $token = Request::bearerToken();
            $authenticated = false;
            if ($token !== null) {
                if (hash_equals($secret, $token)) {
                    $authenticated = true;
                } else {
                    try {
                        \Parlink\Utils\Jwt::decode($token, $secret);
                        $authenticated = true;
                    } catch (\Throwable) {
                        // ignore and reject
                    }
                }
            }
            if (!$authenticated) {
                Response::error('FORBIDDEN', 'توکن وب‌هوک معتبر نیست.', 403);
            }
            $body = Request::jsonBody();
            $event = strtolower(trim((string) ($body['event'] ?? '')));
            $room = '';
            if (isset($body['room']) && is_array($body['room'])) {
                $room = trim((string) ($body['room']['name'] ?? $body['room']['sid'] ?? ''));
            }
            if ($room === '') {
                $room = trim((string) ($body['roomName'] ?? $body['room_name'] ?? (is_string($body['room'] ?? null) ? $body['room'] : '')));
            }
            if ($event === '' || $room === '') {
                Response::error('VALIDATION_FAILED', 'رویداد یا نام اتاق مشخص نیست.', 422);
            }
            if ($event === 'room_finished') {
                $closed = $this->service->handleRoomFinished($room);
                Response::success(['closed' => $closed]);
            }
            Response::success(['ignored' => true]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    /** فهرست جلسات برای پنل ادمین. */
    public function adminIndex(array $user): void
    {
        try {
            $status = isset($_GET['status']) && is_string($_GET['status']) && $_GET['status'] !== '' ? $_GET['status'] : null;
            $scope = isset($_GET['scope']) && is_string($_GET['scope']) && $_GET['scope'] !== '' ? $_GET['scope'] : null;
            $limit = isset($_GET['limit']) ? max(1, min(200, (int) $_GET['limit'])) : 100;
            Response::success(['sessions' => $this->service->listAllForAdmin($user, $status, $limit, $scope)]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    /** ثبت یا اصلاح لینک ضبط جلسه توسط ادمین/نماینده. */
    public function setRecording(array $user, string $id): void
    {
        try {
            $body = Request::jsonBody();
            $url = (string) ($body['recordingUrl'] ?? $body['recording_url'] ?? '');
            Response::success(['session' => $this->service->updateRecordingUrl($user, (int) $id, $url)]);
        } catch (RuntimeException $e) {
            $this->fail($e);
        }
    }

    private function fail(RuntimeException $e): void
    {
        $map = [
            'SESSION_NOT_FOUND' => [404, 'جلسه یافت نشد.'],
            'QUESTION_NOT_FOUND' => [404, 'پرسش یافت نشد.'],
            'SESSION_NOT_LIVE' => [409, 'جلسه در حال برگزاری نیست.'],
            'SESSION_CANNOT_START' => [409, 'این جلسه قابل شروع نیست.'],
            'SESSION_NOT_EDITABLE' => [409, 'فقط جلسه زمان‌بندی‌شده قابل ویرایش است.'],
            'SESSION_CANNOT_CANCEL' => [409, 'فقط جلسه زمان‌بندی‌شده قابل لغو است.'],
            'SESSION_FULL' => [409, 'ظرفیت جلسه تکمیل شده است.'],
            'NOT_PARTICIPANT' => [403, 'اول در جلسه عضو شوید.'],
            'REMINDER_ONLY_SCHEDULED' => [409, 'یادآوری فقط برای جلسه زمان‌بندی‌شده است.'],
            'NO_SUPERVISOR' => [400, 'مسئول دفتر به نماینده‌ای پیوند نشده است.'],
            'REP_NOT_FOUND' => [404, 'نماینده یافت نشد.'],
            'FORBIDDEN' => [403, 'دسترسی ندارید.'],
            'VALIDATION_EMPTY' => [422, 'متن خالی است.'],
            'TITLE_TOO_LONG' => [422, 'عنوان جلسه بیش از حد طولانی است.'],
            'MESSAGE_TOO_LONG' => [422, 'متن بیش از حد طولانی است.'],
            'INVALID_DATETIME' => [422, 'زمان معتبر نیست.'],
        ];
        [$status, $message] = $map[$e->getMessage()] ?? [400, 'درخواست ناموفق بود.'];
        Response::error($e->getMessage(), $message, $status);
    }
}
