<?php

declare(strict_types=1);

namespace Parlink\Api\Laws;

use Parlink\Core\Response;
use Parlink\Services\GapGptClient;
use Parlink\Services\LawHistoryService;
use Parlink\Models\Law;
use Parlink\Models\LawHistoryCache;
use RuntimeException;

/**
 * «سرگذشت قانون» — خط زمانی تولیدی با هوش مصنوعی برای بانک قوانین نمایندگان.
 */
final class LawHistoryController
{
    private readonly LawHistoryService $history;

    public function __construct(
        private readonly array $config,
        Law $lawModel,
        LawHistoryCache $cache,
        GapGptClient $ai,
    ) {
        $this->history = new LawHistoryService($lawModel, $cache, $ai, $config);
    }

    public function show(array $user, string $id): void
    {
        try {
            Response::success($this->history->history((int) $id));
        } catch (RuntimeException $e) {
            $map = [
                'LAW_NOT_FOUND' => [404, 'قانون یافت نشد.'],
            ];
            [$status, $message] = $map[$e->getMessage()] ?? [503, 'تولید سرگذشت قانون در دسترس نیست؛ بعداً تلاش کنید.'];
            Response::error($e->getMessage(), $message, $status);
        }
    }
}
