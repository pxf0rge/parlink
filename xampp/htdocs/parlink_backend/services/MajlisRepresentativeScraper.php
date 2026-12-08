<?php

declare(strict_types=1);

namespace Parlink\Services;

use Parlink\Models\Representative;
use Parlink\Models\RepresentativeSyncRun;
use Parlink\Utils\BrowserFetcher;
use RuntimeException;
use Throwable;

final class MajlisRepresentativeScraper
{
    public function __construct(
        private readonly array $config,
        private readonly Representative $representatives,
        private readonly RepresentativeSyncRun $runs,
    ) {
    }

    public function sync(): array
    {
        $lockPath = sys_get_temp_dir() . DIRECTORY_SEPARATOR . 'parlink_reps_sync.lock';
        $lock = fopen($lockPath, 'c');
        if ($lock === false || !flock($lock, LOCK_EX | LOCK_NB)) {
            throw new RuntimeException('SYNC_IN_PROGRESS');
        }

        $runId = $this->runs->start();
        $stats = [
            'pagesScanned' => 0,
            'repsFound' => 0,
            'repsSaved' => 0,
            'photosSaved' => 0,
        ];

        try {
            $fetcher = new BrowserFetcher($this->config);
            try {
                $result = $this->crawl($fetcher, $stats);
            } finally {
                $fetcher->close();
            }
            $this->runs->finish($runId, 'success', $stats);
            return $result;
        } catch (Throwable $e) {
            $this->runs->finish($runId, 'failed', $stats, $e->getMessage());
            throw $e;
        } finally {
            flock($lock, LOCK_UN);
            fclose($lock);
        }
    }

    private function crawl(BrowserFetcher $fetcher, array &$stats): array
    {
        $cfg = $this->config['representatives'] ?? [];
        $base = rtrim((string) ($cfg['source_base'] ?? 'https://rc.majlis.ir'), '/');
        $periodNo = (int) ($cfg['period_no'] ?? 36);
        $maxPages = (int) ($cfg['max_pages'] ?? 40);
        $delayMs = (int) ($cfg['request_delay_ms'] ?? 600);
        $seen = [];

        for ($page = 1; $page <= $maxPages; $page++) {
            $listHtml = $fetcher->get($this->listUrl($base, $periodNo, $page));
            $stats['pagesScanned']++;
            $items = $this->extractListItems($listHtml);
            if ($items === []) {
                break;
            }

            foreach ($items as $item) {
                $sourceId = $item['sourceId'];
                if (isset($seen[$sourceId])) {
                    continue;
                }
                $seen[$sourceId] = true;
                $stats['repsFound']++;

                $photoUrl = null;
                if (!empty($item['photoSourceUrl'])) {
                    $downloaded = $this->downloadPhoto(
                        $fetcher,
                        $sourceId,
                        (string) $item['photoSourceUrl'],
                    );
                    if ($downloaded !== null) {
                        $photoUrl = $downloaded;
                        $stats['photosSaved']++;
                    }
                }

                $provinceId = $this->representatives->findProvinceIdByName($item['provinceName']);
                $this->representatives->upsert([
                    'sourceId' => $sourceId,
                    'periodNo' => $periodNo,
                    'fullName' => $item['fullName'],
                    'firstName' => $item['firstName'],
                    'lastName' => $item['lastName'],
                    'provinceName' => $item['provinceName'],
                    'provinceId' => $provinceId,
                    'electoralDistrict' => $item['electoralDistrict'],
                    'constituencyLabel' => $item['constituencyLabel'],
                    'photoUrl' => $photoUrl,
                    'photoSourceUrl' => $item['photoSourceUrl'],
                    'sourceUrl' => $base . '/fa/parliament_member/show/' . $sourceId,
                    'scrapedAt' => date('Y-m-d H:i:s'),
                ]);
                $stats['repsSaved']++;
            }

            $this->pause($delayMs);
        }

        return $this->result($stats);
    }

    private function listUrl(string $base, int $periodNo, int $page): string
    {
        $query = http_build_query([
            'keyword' => '',
            'lu_period_no' => $periodNo,
            'lu_province' => '',
            'page' => $page,
        ]);
        return $base . '/fa/parliament_member?' . $query;
    }

    /**
     * @return list<array{
     *   sourceId:string,
     *   fullName:string,
     *   firstName:?string,
     *   lastName:?string,
     *   provinceName:?string,
     *   electoralDistrict:?string,
     *   constituencyLabel:?string,
     *   photoSourceUrl:?string
     * }>
     */
    private function extractListItems(string $html): array
    {
        preg_match_all(
            '#href="https://rc\.majlis\.ir/fa/parliament_member/show/(\d+)"[^>]*>\s*'
            . '<div class="ratio[^"]*"[^>]*>\s*<div>\s*'
            . '<img\s+src="([^"]+)"[^>]*>\s*'
            . '<div[^>]*parliment-member-thumbnail-cont[^>]*>\s*'
            . '<h2[^>]*>(.*?)</h2>\s*'
            . '<p[^>]*>(.*?)</p>#su',
            $html,
            $matches,
            PREG_SET_ORDER
        );

        $items = [];
        foreach ($matches as $match) {
            $fullName = $this->clean(html_entity_decode(strip_tags($match[3]), ENT_QUOTES | ENT_HTML5, 'UTF-8')) ?? '';
            if ($fullName === '') {
                continue;
            }
            $label = $this->clean(html_entity_decode(strip_tags($match[4]), ENT_QUOTES | ENT_HTML5, 'UTF-8'));
            [$provinceName, $district] = $this->parseConstituency($label);
            [$firstName, $lastName] = $this->splitName($fullName);
            $photo = html_entity_decode(trim($match[2]), ENT_QUOTES | ENT_HTML5, 'UTF-8');
            if ($photo !== '' && !str_starts_with($photo, 'http')) {
                $photo = 'https://rc.majlis.ir' . (str_starts_with($photo, '/') ? '' : '/') . $photo;
            }

            $items[] = [
                'sourceId' => $match[1],
                'fullName' => $fullName,
                'firstName' => $firstName,
                'lastName' => $lastName,
                'provinceName' => $provinceName,
                'electoralDistrict' => $district,
                'constituencyLabel' => $label,
                'photoSourceUrl' => $photo !== '' ? $photo : null,
            ];
        }
        return $items;
    }

    /** @return array{0:?string,1:?string} */
    private function parseConstituency(?string $label): array
    {
        if ($label === null || $label === '') {
            return [null, null];
        }

        // e.g. "دوازدهم، خراسان رضوی (فاروج / قوچان)"
        $province = null;
        $district = null;
        if (preg_match('/،\s*([^(]+?)\s*(?:\(([^)]*)\))?\s*$/u', $label, $m) === 1) {
            $province = $this->clean($m[1]);
            $district = isset($m[2]) ? $this->clean($m[2]) : null;
        } elseif (preg_match('/\(([^)]+)\)/u', $label, $m) === 1) {
            $district = $this->clean($m[1]);
        }

        return [$province, $district];
    }

    /** @return array{0:?string,1:?string} */
    private function splitName(string $fullName): array
    {
        $parts = preg_split('/\s+/u', trim($fullName)) ?: [];
        $parts = array_values(array_filter($parts, static fn ($p) => $p !== ''));
        if ($parts === []) {
            return [null, null];
        }
        if (count($parts) === 1) {
            return [$parts[0], null];
        }
        return [$parts[0], implode(' ', array_slice($parts, 1))];
    }

    private function downloadPhoto(BrowserFetcher $fetcher, string $sourceId, string $url): ?string
    {
        $uploadDir = dirname(__DIR__) . '/uploads/representatives';
        if (!is_dir($uploadDir) && !mkdir($uploadDir, 0775, true) && !is_dir($uploadDir)) {
            return null;
        }

        try {
            $binary = $fetcher->getBinary($url);
        } catch (Throwable) {
            return null;
        }

        if ($binary === '' || str_starts_with(ltrim($binary), '<!') || str_starts_with(ltrim($binary), '<html')) {
            return null;
        }

        $finfo = new \finfo(FILEINFO_MIME_TYPE);
        $mime = $finfo->buffer($binary) ?: '';
        if (!str_starts_with($mime, 'image/')) {
            return null;
        }

        $ext = match ($mime) {
            'image/jpeg' => 'jpg',
            'image/png' => 'png',
            'image/webp' => 'webp',
            'image/gif' => 'gif',
            default => null,
        };
        if ($ext === null) {
            return null;
        }

        $filename = 'rep_' . preg_replace('/\D+/', '', $sourceId) . '.' . $ext;
        $target = $uploadDir . DIRECTORY_SEPARATOR . $filename;
        if (file_put_contents($target, $binary) === false) {
            return null;
        }

        $baseUrl = rtrim((string) ($this->config['public']['base_url'] ?? ''), '/');
        return $baseUrl . '/uploads/representatives/' . $filename;
    }

    private function clean(?string $value): ?string
    {
        if ($value === null) {
            return null;
        }
        $value = html_entity_decode($value, ENT_QUOTES | ENT_HTML5, 'UTF-8');
        $value = preg_replace('/\s+/u', ' ', trim($value)) ?? trim($value);
        return $value === '' ? null : $value;
    }

    private function pause(int $delayMs): void
    {
        if ($delayMs > 0) {
            usleep($delayMs * 1000);
        }
    }

    private function result(array $stats): array
    {
        return $stats;
    }
}
