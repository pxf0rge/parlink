<?php

declare(strict_types=1);

namespace Parlink\Services;

use Parlink\Models\Law;
use RuntimeException;

final class LawService
{
    public function __construct(
        private readonly array $config,
        private readonly Law $laws,
        private readonly MajlisLawScraper $scraper,
    ) {
    }

    public function list(int $page = 1, int $perPage = 20, ?string $query = null): array
    {
        $page = max(1, $page);
        $perPage = min(50, max(1, $perPage));
        $minJalali = (string) ($this->config['laws']['min_jalali_date'] ?? '1405/01/01');
        $result = $this->laws->paginate($minJalali, $page, $perPage, $query);
        $result['items'] = array_map([$this, 'presentListItem'], $result['items']);
        return $result;
    }

    public function show(int $id): array
    {
        $law = $this->laws->findById($id);
        if ($law === null) {
            throw new RuntimeException('LAW_NOT_FOUND');
        }
        return ['law' => $this->presentDetail($law)];
    }

    public function sync(string $triggerType = 'manual', ?int $maxScanIds = null): array
    {
        return $this->scraper->sync($triggerType, $maxScanIds);
    }

    private function presentListItem(array $row): array
    {
        $isRewritten = !empty($row['textRewrittenAt']);
        $titleRaw = isset($row['titleRaw']) ? trim((string) $row['titleRaw']) : '';
        return [
            'id' => (int) $row['id'],
            'sourceId' => (string) $row['sourceId'],
            'title' => (string) $row['title'],
            'titleRaw' => $titleRaw !== '' && $titleRaw !== (string) $row['title'] ? $titleRaw : null,
            'subject' => $row['subject'],
            'approvalDateJalali' => $row['approvalDateJalali'],
            'announcementDateJalali' => $row['announcementDateJalali'],
            'approvingAuthority' => $row['approvingAuthority'],
            'status' => $row['status'],
            // Only expose AI plain-language summary — never truncated official text.
            'summary' => $isRewritten ? ($row['summary'] ?? null) : null,
            'isRewritten' => $isRewritten,
        ];
    }

    private function presentDetail(array $row): array
    {
        $isRewritten = !empty($row['textRewrittenAt']);
        $raw = trim((string) ($row['bodyTextRaw'] ?? ''));
        $body = trim((string) ($row['bodyText'] ?? ''));

        // Prefer AI plain-language rewrite for the public body.
        // Until rewrite exists, do not pretend raw official text is simplified.
        $simplified = $isRewritten ? $body : '';
        $official = $raw !== '' ? $raw : ($isRewritten ? '' : $body);

        return $this->presentListItem($row) + [
            'announcementNumber' => $row['announcementNumber'] ?? null,
            'gazetteNumber' => $row['gazetteNumber'] ?? null,
            'bodyText' => $simplified,
            'bodyTextRaw' => $official !== '' ? $official : null,
            'isRewritten' => $isRewritten,
            'sourceUrl' => $row['sourceUrl'] ?? null,
            'printUrl' => $row['printUrl'] ?? null,
            'scrapedAt' => $row['scrapedAt'] ?? null,
        ];
    }
}
