<?php

declare(strict_types=1);

namespace Parlink\Services;

use RuntimeException;
use Throwable;

final class GapGptClient
{
    public const OFFICIAL_BASE_URL = 'https://api.gapgpt.app/v1';
    public const DEFAULT_MODEL = 'gpt-4o-mini';
    private const DEFAULT_USER_AGENT = 'Parlink-Backend-GapGptClient/2.0';

    public function __construct(private readonly array $config)
    {
    }

    public function isConfigured(): bool
    {
        $ai = $this->config['ai'] ?? [];
        if (isset($ai['enabled']) && $ai['enabled'] === false) {
            return false;
        }
        return $this->resolveApiKey($ai) !== '';
    }

    /**
     * Complete chat with official GapGPT API.
     *
     * @param list<array{role:string,content:string}> $messages
     */
    public function chat(array $messages, ?string $model = null, ?int $maxTokens = null): string
    {
        $ai = $this->config['ai'] ?? [];
        if (isset($ai['enabled']) && $ai['enabled'] === false) {
            throw new RuntimeException('AI_SERVICE_DISABLED', 503);
        }

        $apiKey = $this->resolveApiKey($ai);
        if ($apiKey === '') {
            throw new RuntimeException('GAPGPT_API_KEY_NOT_CONFIGURED', 503);
        }

        $baseUrl = self::OFFICIAL_BASE_URL;
        $configuredBaseUrl = rtrim((string) ($ai['base_url'] ?? ''), '/');
        if ($configuredBaseUrl !== '' && str_starts_with($configuredBaseUrl, self::OFFICIAL_BASE_URL)) {
            $baseUrl = $configuredBaseUrl;
        }

        $resolvedModel = trim((string) ($model ?? ($ai['model'] ?? '')));
        if ($resolvedModel === '') {
            $resolvedModel = self::DEFAULT_MODEL;
        }

        $url = $baseUrl . '/chat/completions';
        $payload = [
            'model' => $resolvedModel,
            'messages' => $messages,
            'temperature' => (float) ($ai['temperature'] ?? 0.3),
            'max_tokens' => $maxTokens ?? (int) ($ai['max_tokens'] ?? 2048),
        ];

        $timeout = max(5, (int) ($ai['timeout_seconds'] ?? 60));
        $retries = max(0, (int) ($ai['max_retries'] ?? 2));
        $lastError = 'AI_REQUEST_FAILED';

        for ($attempt = 0; $attempt <= $retries; $attempt++) {
            $ch = curl_init($url);
            if ($ch === false) {
                throw new RuntimeException('AI_CURL_INIT_FAILED');
            }

            curl_setopt_array($ch, [
                CURLOPT_RETURNTRANSFER => true,
                CURLOPT_POST => true,
                CURLOPT_TIMEOUT => $timeout,
                CURLOPT_CONNECTTIMEOUT => min(15, $timeout),
                CURLOPT_HTTPHEADER => [
                    'Content-Type: application/json; charset=utf-8',
                    'Accept: application/json',
                    'Authorization: Bearer ' . $apiKey,
                    'User-Agent: ' . self::DEFAULT_USER_AGENT,
                ],
                CURLOPT_POSTFIELDS => json_encode($payload, JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR),
                CURLOPT_SSL_VERIFYPEER => true,
            ]);

            $body = curl_exec($ch);
            $curlErrno = curl_errno($ch);
            $status = (int) curl_getinfo($ch, CURLINFO_HTTP_CODE);
            $curlError = curl_error($ch);
            curl_close($ch);

            if ($curlErrno !== 0 || !is_string($body) || $body === '') {
                $lastError = $curlErrno === CURLE_OPERATION_TIMEDOUT
                    ? 'GAPGPT_TIMEOUT'
                    : ($curlError !== '' ? 'GAPGPT_NETWORK_ERROR' : 'GAPGPT_EMPTY_RESPONSE');
                if ($attempt < $retries) {
                    usleep(500_000 * ($attempt + 1));
                    continue;
                }
                throw new RuntimeException($lastError, 504);
            }

            $decoded = json_decode($body, true);
            if (!is_array($decoded)) {
                $lastError = 'GAPGPT_MALFORMED_RESPONSE';
                if ($attempt < $retries) {
                    usleep(500_000 * ($attempt + 1));
                    continue;
                }
                throw new RuntimeException($lastError, 502);
            }

            if ($status >= 400) {
                $message = $decoded['error']['message'] ?? $decoded['message'] ?? ('HTTP_' . $status);
                $lastError = is_string($message) ? $message : 'GAPGPT_HTTP_' . $status;

                if ($status === 401 || $status === 403) {
                    throw new RuntimeException('GAPGPT_AUTH_FAILED: ' . $lastError, $status);
                }
                if ($status === 429) {
                    if ($attempt < $retries) {
                        usleep(1_000_000 * ($attempt + 1));
                        continue;
                    }
                    throw new RuntimeException('GAPGPT_RATE_LIMITED: ' . $lastError, 429);
                }
                if ($status >= 500 && $attempt < $retries) {
                    usleep(1_000_000 * ($attempt + 1));
                    continue;
                }
                throw new RuntimeException('GAPGPT_ERROR: ' . $lastError, $status);
            }

            $content = $decoded['choices'][0]['message']['content'] ?? null;
            if (!is_string($content) || trim($content) === '') {
                $lastError = 'GAPGPT_EMPTY_CONTENT';
                if ($attempt < $retries) {
                    usleep(500_000 * ($attempt + 1));
                    continue;
                }
                throw new RuntimeException($lastError, 502);
            }

            return trim($content);
        }

        throw new RuntimeException($lastError);
    }

    /**
     * Backward-compatibility wrapper for services calling chatComplete().
     *
     * @param list<array{role:string,content:string}> $messages
     * @param array{model?:string,max_tokens?:int,temperature?:float} $options
     */
    public function chatComplete(array $messages, array $options = []): ?string
    {
        try {
            $model = isset($options['model']) ? (string) $options['model'] : null;
            $maxTokens = isset($options['max_tokens']) ? (int) $options['max_tokens'] : null;
            return $this->chat($messages, $model, $maxTokens);
        } catch (Throwable $e) {
            error_log('GapGptClient::chatComplete error: ' . $e->getMessage());
            return null;
        }
    }

    private function resolveApiKey(array $ai): string
    {
        $envKey = getenv('GAPGPT_API_KEY');
        if (is_string($envKey) && trim($envKey) !== '') {
            return trim($envKey);
        }
        $envVal = $_ENV['GAPGPT_API_KEY'] ?? null;
        if (is_string($envVal) && trim($envVal) !== '') {
            return trim($envVal);
        }
        $cfgKey = trim((string) ($ai['api_key'] ?? ''));
        return $cfgKey;
    }
}
