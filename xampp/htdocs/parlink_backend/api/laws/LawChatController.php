<?php

declare(strict_types=1);

namespace Parlink\Api\Laws;

use Parlink\Core\Response;
use Parlink\Services\LawChatService;
use Parlink\Utils\Request;
use RuntimeException;

/**
 * «چت‌بات قوانین» — پرسش کاربر را در بانک قوانین جست‌وجو می‌کند و با
 * هوش مصنوعی پاسخ می‌دهد. مسیر عمومی است تا نسخه‌های دمو بدون توکن کار کنند.
 */
final class LawChatController
{
    public function __construct(private readonly LawChatService $chat)
    {
    }

    public function ask(): void
    {
        try {
            $body = Request::jsonBody();
            $message = trim((string) ($body['message'] ?? ''));
            $history = is_array($body['history'] ?? null) ? $body['history'] : [];
            $audience = (string) ($body['audience'] ?? 'representative');
            Response::success($this->chat->chat($message, $history, $audience));
        } catch (RuntimeException $e) {
            $map = [
                'EMPTY_MESSAGE' => [422, 'پیام خالی است.'],
            ];
            [$status, $message] = $map[$e->getMessage()] ?? [503, 'پاسخ هوش مصنوعی در دسترس نیست؛ بعداً تلاش کنید.'];
            Response::error($e->getMessage(), $message, $status);
        }
    }
}
