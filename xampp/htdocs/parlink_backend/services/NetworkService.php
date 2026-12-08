<?php

declare(strict_types=1);

namespace Parlink\Services;

use Parlink\Models\NetworkMessage;
use Parlink\Models\NetworkPoll;
use Parlink\Models\NetworkRoom;
use Parlink\Models\Province;
use Parlink\Models\Suggestion;
use Parlink\Models\User;
use RuntimeException;

final class NetworkService
{
    public function __construct(
        private readonly array $config,
        private readonly User $users,
        private readonly Province $provinces,
        private readonly NetworkRoom $rooms,
        private readonly NetworkMessage $messages,
        private readonly NetworkPoll $polls,
        private readonly Suggestion $suggestions,
    ) {
    }

    public function getRoomForUser(int $userId, string $audience = NetworkRoom::AUDIENCE_CITIZEN): array
    {
        $user = $this->requireUserWithProvince($userId);
        if ($audience === NetworkRoom::AUDIENCE_REPRESENTATIVE) {
            $this->assertRepresentativeRole($user);
        }
        $provinceId = (int) $user['city_province_id'];
        $room = $this->ensureRoom($provinceId, (string) $user['city_province'], $audience);

        return [
            'room' => [
                'id' => (int) $room['id'],
                'provinceId' => (int) $room['provinceId'],
                'provinceName' => (string) $room['provinceName'],
                'title' => (string) $room['title'],
                'audience' => (string) ($room['audience'] ?? $audience),
            ],
        ];
    }

    public function listMessages(
        int $userId,
        ?int $beforeId,
        ?int $afterId,
        int $limit = 30,
        string $audience = NetworkRoom::AUDIENCE_CITIZEN
    ): array {
        $user = $this->requireUserWithProvince($userId);
        if ($audience === NetworkRoom::AUDIENCE_REPRESENTATIVE) {
            $this->assertRepresentativeRole($user);
        }
        $room = $this->ensureRoom(
            (int) $user['city_province_id'],
            (string) $user['city_province'],
            $audience
        );
        $rows = $this->messages->listForRoom((int) $room['id'], $beforeId, $afterId, $limit);
        $items = array_map(fn (array $row) => $this->presentMessage($row, $userId), $rows);

        return [
            'roomId' => (int) $room['id'],
            'messages' => array_reverse($items),
        ];
    }

    public function sendText(
        int $userId,
        array $input,
        string $audience = NetworkRoom::AUDIENCE_CITIZEN
    ): array {
        $body = trim((string) ($input['body'] ?? ''));
        if ($body === '') {
            throw new ValidationException('VALIDATION_FAILED', ['body' => ['متن پیام الزامی است.']]);
        }
        if (mb_strlen($body) > 4000) {
            throw new ValidationException('VALIDATION_FAILED', ['body' => ['حداکثر ۴۰۰۰ کاراکتر.']]);
        }

        $user = $this->requireUserWithProvince($userId);
        if ($audience === NetworkRoom::AUDIENCE_REPRESENTATIVE) {
            $this->assertRepresentativeRole($user);
        }
        $room = $this->ensureRoom(
            (int) $user['city_province_id'],
            (string) $user['city_province'],
            $audience
        );
        $replyToId = isset($input['replyToId']) ? (int) $input['replyToId'] : null;
        $this->assertReplyInRoom($replyToId, (int) $room['id']);

        $id = $this->messages->create([
            'roomId' => (int) $room['id'],
            'authorId' => $userId,
            'type' => 'text',
            'body' => $body,
            'replyToId' => $replyToId,
        ]);

        return ['message' => $this->presentMessageById($id, $userId)];
    }

    public function sendImage(
        int $userId,
        array $file,
        ?int $replyToId = null,
        ?string $caption = null,
        string $audience = NetworkRoom::AUDIENCE_CITIZEN
    ): array {
        $user = $this->requireUserWithProvince($userId);
        if ($audience === NetworkRoom::AUDIENCE_REPRESENTATIVE) {
            $this->assertRepresentativeRole($user);
        }
        $room = $this->ensureRoom(
            (int) $user['city_province_id'],
            (string) $user['city_province'],
            $audience
        );
        $this->assertReplyInRoom($replyToId, (int) $room['id']);

        if (($file['error'] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_OK) {
            throw new RuntimeException('IMAGE_UPLOAD_FAILED');
        }
        $tmpPath = (string) ($file['tmp_name'] ?? '');
        if ($tmpPath === '' || !is_uploaded_file($tmpPath)) {
            throw new RuntimeException('IMAGE_UPLOAD_FAILED');
        }
        if ((int) ($file['size'] ?? 0) > 8 * 1024 * 1024) {
            throw new RuntimeException('IMAGE_TOO_LARGE');
        }

        $finfo = new \finfo(FILEINFO_MIME_TYPE);
        $mime = $finfo->file($tmpPath) ?: '';
        $ext = match ($mime) {
            'image/jpeg' => 'jpg',
            'image/png' => 'png',
            'image/webp' => 'webp',
            default => throw new RuntimeException('IMAGE_INVALID_TYPE'),
        };

        $uploadDir = dirname(__DIR__) . '/uploads/network';
        if (!is_dir($uploadDir) && !mkdir($uploadDir, 0775, true) && !is_dir($uploadDir)) {
            throw new RuntimeException('IMAGE_UPLOAD_FAILED');
        }

        $filename = 'msg_' . $userId . '_' . time() . '_' . bin2hex(random_bytes(4)) . '.' . $ext;
        $target = $uploadDir . DIRECTORY_SEPARATOR . $filename;
        if (!move_uploaded_file($tmpPath, $target)) {
            throw new RuntimeException('IMAGE_UPLOAD_FAILED');
        }

        $baseUrl = rtrim((string) ($this->config['public']['base_url'] ?? ''), '/');
        $imageUrl = $baseUrl . '/uploads/network/' . $filename;

        $id = $this->messages->create([
            'roomId' => (int) $room['id'],
            'authorId' => $userId,
            'type' => 'image',
            'body' => $caption !== null && trim($caption) !== '' ? trim($caption) : null,
            'imageUrl' => $imageUrl,
            'replyToId' => $replyToId,
        ]);

        return ['message' => $this->presentMessageById($id, $userId)];
    }

    public function sendPoll(
        int $userId,
        array $input,
        string $audience = NetworkRoom::AUDIENCE_CITIZEN
    ): array {
        $question = trim((string) ($input['question'] ?? ''));
        $options = $input['options'] ?? [];
        if (!is_array($options)) {
            $options = [];
        }
        $options = array_values(array_filter(array_map(
            static fn ($o) => trim((string) $o),
            $options
        ), static fn ($o) => $o !== ''));

        if ($question === '') {
            throw new ValidationException('VALIDATION_FAILED', ['question' => ['سؤال الزامی است.']]);
        }
        if (count($options) < 2 || count($options) > 5) {
            throw new ValidationException('VALIDATION_FAILED', ['options' => ['بین ۲ تا ۵ گزینه لازم است.']]);
        }

        $user = $this->requireUserWithProvince($userId);
        if ($audience === NetworkRoom::AUDIENCE_REPRESENTATIVE) {
            $this->assertRepresentativeRole($user);
        }
        $room = $this->ensureRoom(
            (int) $user['city_province_id'],
            (string) $user['city_province'],
            $audience
        );
        $replyToId = isset($input['replyToId']) ? (int) $input['replyToId'] : null;
        $this->assertReplyInRoom($replyToId, (int) $room['id']);

        $pollId = $this->polls->create($question, $options);
        $id = $this->messages->create([
            'roomId' => (int) $room['id'],
            'authorId' => $userId,
            'type' => 'poll',
            'body' => $question,
            'pollId' => $pollId,
            'replyToId' => $replyToId,
        ]);

        return ['message' => $this->presentMessageById($id, $userId)];
    }

    public function react(
        int $userId,
        int $messageId,
        ?string $value,
        string $audience = NetworkRoom::AUDIENCE_CITIZEN
    ): array {
        if ($value !== null && !in_array($value, ['like', 'dislike'], true)) {
            throw new ValidationException('VALIDATION_FAILED', ['value' => ['مقدار نامعتبر است.']]);
        }

        $user = $this->requireUserWithProvince($userId);
        if ($audience === NetworkRoom::AUDIENCE_REPRESENTATIVE) {
            $this->assertRepresentativeRole($user);
        }
        $message = $this->messages->findById($messageId);
        if ($message === null) {
            throw new RuntimeException('MESSAGE_NOT_FOUND');
        }
        $room = $this->ensureRoom(
            (int) $user['city_province_id'],
            (string) $user['city_province'],
            $audience
        );
        if ((int) $message['room_id'] !== (int) $room['id']) {
            throw new RuntimeException('FORBIDDEN');
        }

        $this->messages->setReaction($messageId, $userId, $value);
        return ['message' => $this->presentMessageById($messageId, $userId)];
    }

    public function votePoll(
        int $userId,
        int $pollId,
        int $optionId,
        string $audience = NetworkRoom::AUDIENCE_CITIZEN
    ): array {
        $user = $this->requireUserWithProvince($userId);
        if ($audience === NetworkRoom::AUDIENCE_REPRESENTATIVE) {
            $this->assertRepresentativeRole($user);
        }
        $room = $this->ensureRoom(
            (int) $user['city_province_id'],
            (string) $user['city_province'],
            $audience
        );

        if ($this->polls->findById($pollId) === null) {
            throw new RuntimeException('POLL_NOT_FOUND');
        }

        $message = $this->messages->findByPollId($pollId, (int) $room['id']);
        if ($message === null) {
            throw new RuntimeException('MESSAGE_NOT_FOUND');
        }

        $this->polls->vote($pollId, $optionId, $userId);

        return ['message' => $this->presentMessageById((int) $message['id'], $userId)];
    }

    public function publishSuggestionMessage(int $userId, int $suggestionId): array
    {
        $existing = $this->messages->findBySuggestionId($suggestionId);
        if ($existing !== null) {
            return $this->presentMessageById((int) $existing['id'], $userId);
        }

        $user = $this->requireUserWithProvince($userId);
        $room = $this->ensureRoom(
            (int) $user['city_province_id'],
            (string) $user['city_province'],
            NetworkRoom::AUDIENCE_CITIZEN
        );
        $suggestion = $this->suggestions->findById($suggestionId);
        if ($suggestion === null) {
            throw new RuntimeException('SUGGESTION_NOT_FOUND');
        }

        $id = $this->messages->create([
            'roomId' => (int) $room['id'],
            'authorId' => $userId,
            'type' => 'suggestion',
            'body' => (string) $suggestion['title'],
            'suggestionId' => $suggestionId,
        ]);

        return $this->presentMessageById($id, $userId);
    }

    public function publishInterviewMessage(
        int $userId,
        int $mediaId,
        string $mediaName,
        string $repName,
        string $subject,
        string $interviewText,
        string $mediaProvince = ''
    ): array {
        $user = $this->users->findById($userId);
        $provinceId = (int) ($user['city_province_id'] ?? 0);
        $provinceName = (string) ($user['city_province'] ?? '');
        if ($provinceId <= 0 && $provinceName !== '') {
            $p = $this->provinces->findByName($provinceName);
            if ($p !== null) {
                $provinceId = (int) $p['id'];
            }
        }
        if ($provinceId <= 0 && $mediaProvince !== '') {
            $p = $this->provinces->findByName(trim($mediaProvince));
            if ($p !== null) {
                $provinceId = (int) $p['id'];
                $provinceName = (string) $p['name'];
            }
        }
        if ($provinceId <= 0) {
            $active = $this->provinces->allActive();
            if (!empty($active)) {
                $provinceId = (int) $active[0]['id'];
                $provinceName = (string) $active[0]['name'];
            }
        }
        if ($provinceId <= 0) {
            throw new RuntimeException('PROVINCE_REQUIRED');
        }

        $room = $this->ensureRoom(
            $provinceId,
            $provinceName !== '' ? $provinceName : 'استان',
            NetworkRoom::AUDIENCE_CITIZEN
        );

        $repLabel = $repName !== '' ? " ($repName)" : '';
        $body = "🎙️ [متن مصاحبه با نماینده{$repLabel}]\n"
              . "رسانه: {$mediaName}\n"
              . "موضوع: {$subject}\n\n"
              . $interviewText;

        $id = $this->messages->create([
            'roomId' => (int) $room['id'],
            'authorId' => $userId,
            'type' => 'text',
            'body' => $body,
        ]);

        return $this->presentMessageById($id, $userId);
    }


    private function ensureRoom(
        int $provinceId,
        string $provinceName,
        string $audience = NetworkRoom::AUDIENCE_CITIZEN
    ): array {
        $existing = $this->rooms->findByProvinceId($provinceId, $audience);
        if ($existing !== null) {
            return $existing;
        }
        if ($this->provinces->findById($provinceId) === null) {
            throw new RuntimeException('PROVINCE_NOT_FOUND');
        }
        $title = $audience === NetworkRoom::AUDIENCE_REPRESENTATIVE
            ? ('گفتگو با نمایندگان · ' . $provinceName)
            : ('شبکه افراد · ' . $provinceName);
        $id = $this->rooms->create($provinceId, $title, $audience);
        $room = $this->rooms->findById($id);
        if ($room === null) {
            throw new RuntimeException('SERVER_ERROR');
        }
        return $room;
    }

    private function requireUserWithProvince(int $userId): array
    {
        $user = $this->users->findById($userId);
        if ($user === null) {
            throw new RuntimeException('USER_NOT_FOUND');
        }
        if (empty($user['city_id']) || empty($user['city_province_id'])) {
            throw new RuntimeException('PROVINCE_REQUIRED');
        }
        return $user;
    }

    /** @param array<string,mixed> $user */
    private function assertRepresentativeRole(array $user): void
    {
        $role = (string) ($user['role'] ?? '');
        if ($role !== 'representative' && $role !== 'office_chief') {
            throw new RuntimeException('FORBIDDEN');
        }
    }

    private function assertReplyInRoom(?int $replyToId, int $roomId): void
    {
        if ($replyToId === null || $replyToId <= 0) {
            return;
        }
        $reply = $this->messages->findById($replyToId);
        if ($reply === null || (int) $reply['room_id'] !== $roomId) {
            throw new RuntimeException('REPLY_NOT_FOUND');
        }
    }

    private function presentMessageById(int $id, int $viewerId): array
    {
        $row = $this->messages->findById($id);
        if ($row === null) {
            throw new RuntimeException('MESSAGE_NOT_FOUND');
        }
        return $this->presentMessage($row, $viewerId);
    }

    private function presentMessage(array $row, int $viewerId): array
    {
        $firstName = (string) ($row['author_first_name'] ?? '');
        $cityName = (string) ($row['author_city_name'] ?? '');
        $displayName = $cityName !== ''
            ? trim($firstName . ' از ' . $cityName)
            : $firstName;

        $reactions = $this->messages->reactionSummary((int) $row['id'], $viewerId);

        $payload = [
            'id' => (int) $row['id'],
            'roomId' => (int) $row['room_id'],
            'type' => (string) $row['type'],
            'body' => $row['body'],
            'imageUrl' => $row['image_url'] ?? null,
            'replyToId' => $row['reply_to_id'] !== null ? (int) $row['reply_to_id'] : null,
            'createdAt' => (string) $row['created_at'],
            'isMine' => (int) $row['author_id'] === $viewerId,
            'author' => [
                'id' => (int) $row['author_id'],
                'firstName' => $firstName,
                'lastName' => (string) ($row['author_last_name'] ?? ''),
                'cityName' => $cityName !== '' ? $cityName : null,
                'avatarUrl' => $row['author_avatar_url'] ?? null,
                'displayName' => $displayName,
            ],
            'likeCount' => $reactions['likeCount'],
            'dislikeCount' => $reactions['dislikeCount'],
            'myReaction' => $reactions['myReaction'],
            'replyTo' => null,
            'poll' => null,
            'suggestion' => null,
        ];

        if (!empty($row['reply_to_id'])) {
            $reply = $this->messages->findById((int) $row['reply_to_id']);
            if ($reply !== null) {
                $rFirst = (string) ($reply['author_first_name'] ?? '');
                $rCity = (string) ($reply['author_city_name'] ?? '');
                $payload['replyTo'] = [
                    'id' => (int) $reply['id'],
                    'type' => (string) $reply['type'],
                    'body' => $reply['body'],
                    'authorDisplayName' => $rCity !== '' ? trim($rFirst . ' از ' . $rCity) : $rFirst,
                ];
            }
        }

        if (!empty($row['poll_id'])) {
            $poll = $this->polls->findById((int) $row['poll_id']);
            if ($poll !== null) {
                $summary = $this->polls->summary((int) $row['poll_id'], $viewerId);
                $payload['poll'] = [
                    'id' => (int) $poll['id'],
                    'question' => (string) $poll['question'],
                    'options' => $summary['options'],
                    'totalVotes' => $summary['totalVotes'],
                    'myOptionId' => $summary['myOptionId'],
                ];
            }
        }

        if (!empty($row['suggestion_id'])) {
            $suggestion = $this->suggestions->findById((int) $row['suggestion_id']);
            if ($suggestion !== null) {
                $payload['suggestion'] = [
                    'id' => (int) $suggestion['id'],
                    'title' => (string) $suggestion['title'],
                    'description' => (string) $suggestion['description'],
                    'suggestionType' => (string) $suggestion['suggestion_type'],
                    'authorName' => trim(
                        ($suggestion['author_first_name'] ?? '') . ' ' . ($suggestion['author_last_name'] ?? '')
                    ),
                ];
            }
        }

        return $payload;
    }
}
