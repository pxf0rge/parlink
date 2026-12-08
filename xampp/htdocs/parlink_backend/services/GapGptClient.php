<?php

declare(strict_types=1);

namespace Parlink\Services;

use RuntimeException;
use Throwable;

final class GapGptClient
{
    private const DEFAULT_BASE_URL = 'https://nproxy.pxforge.workers.dev/v1';
    private const DEFAULT_MODEL = 'nvidia/nemotron-3.5-lightning-30b-a3b';
    private const DEFAULT_USER_AGENT = 'Parlink-Backend-AiClient/1.0';

    public function __construct(private readonly array $config)
    {
    }

    /**
     * Complete chat with upstream AI model.
     *
     * @param list<array{role:string,content:string}> $messages
     */
    public function chat(array $messages, ?string $model = null, ?int $maxTokens = null): string
    {
        $ai = $this->config['ai'] ?? [];

        $apiKey = trim((string) ($ai['api_key'] ?? ''));
        $baseUrl = rtrim((string) ($ai['base_url'] ?? ''), '/');
        $resolvedModel = $model ?? (string) ($ai['model'] ?? '');

        // If unset, or pointing to deprecated GapGPT endpoint/keys, read from env or fail cleanly
        if ($apiKey === '' || str_starts_with($apiKey, 'sk-') || $baseUrl === '' || str_contains($baseUrl, 'gapgpt.app')) {
            $envKey = getenv('AI_UPSTREAM_KEY');
            $apiKey = trim((string) ($envKey !== false ? $envKey : ($_ENV['AI_UPSTREAM_KEY'] ?? '')));
            $envUrl = getenv('AI_UPSTREAM_URL');
            $baseUrl = rtrim((string) ($envUrl !== false ? $envUrl : ($_ENV['AI_UPSTREAM_URL'] ?? self::DEFAULT_BASE_URL)), '/');
            $resolvedModel = self::DEFAULT_MODEL;
        }

        if ($apiKey === '') {
            throw new RuntimeException('AI_API_KEY_NOT_CONFIGURED');
        }

        if ($resolvedModel === '' || str_contains(strtolower($resolvedModel), 'gapgpt') || str_contains(strtolower($resolvedModel), 'gpt-5')) {
            $resolvedModel = self::DEFAULT_MODEL;
        }

        $url = $baseUrl . '/chat/completions';
        $payload = [
            'model' => $resolvedModel,
            'messages' => $messages,
            'temperature' => (float) ($ai['temperature'] ?? 0.3),
            'max_tokens' => $maxTokens ?? (int) ($ai['max_tokens'] ?? 2048),
        ];
        if (str_contains(strtolower($resolvedModel), 'nemotron')) {
            $payload['reasoning_effort'] = 'none';
        }

        $timeout = (int) ($ai['timeout_seconds'] ?? 60);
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
            $status = (int) curl_getinfo($ch, CURLINFO_HTTP_CODE);
            $curlError = curl_error($ch);
            curl_close($ch);

            if (!is_string($body) || $body === '') {
                $lastError = $curlError !== '' ? $curlError : 'AI_EMPTY_RESPONSE';
                usleep(500_000 * ($attempt + 1));
                continue;
            }

            $decoded = json_decode($body, true);
            if (!is_array($decoded)) {
                $lastError = 'AI_INVALID_JSON';
                usleep(500_000 * ($attempt + 1));
                continue;
            }

            if ($status >= 400) {
                $message = $decoded['error']['message'] ?? $decoded['message'] ?? ('HTTP_' . $status);
                $lastError = is_string($message) ? $message : 'AI_HTTP_' . $status;
                if ($status === 429 || $status >= 500) {
                    usleep(1_000_000 * ($attempt + 1));
                    continue;
                }
                throw new RuntimeException($lastError);
            }

            $choice = $decoded['choices'][0]['message'] ?? [];
            $content = $choice['content'] ?? null;
            $reasoning = $choice['reasoning_content'] ?? null;

            // In reasoning models (like Nemotron), fallback to reasoning_content if content is empty
            if ((!is_string($content) || trim($content) === '') && is_string($reasoning) && trim($reasoning) !== '') {
                $content = $reasoning;
            }

            if (!is_string($content) || trim($content) === '') {
                $lastError = 'AI_EMPTY_CONTENT';
                usleep(500_000 * ($attempt + 1));
                continue;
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
            error_log("GapGptClient::chatComplete error: " . $e->getMessage());
            return null;
        }
    }
}
