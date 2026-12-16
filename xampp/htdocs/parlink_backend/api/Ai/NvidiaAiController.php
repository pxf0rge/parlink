<?php

declare(strict_types=1);

namespace Parlink\Api\Ai;

use Parlink\Core\Response;
use Parlink\Utils\Request;

final class NvidiaAiController
{
    private const DEFAULT_UPSTREAM_URL = 'https://nproxy.pxforge.workers.dev/v1/chat/completions';
    private const DEFAULT_MODEL_NAME = 'nvidia/nemotron-3.5-lightning-30b-a3b';

    public function __construct(private readonly array $config = [])
    {
    }

    public function handleChat(): void
    {
        $body = Request::jsonBody();

        // 1. Authentication & Security (supports both JSON access_token and Bearer header)
        $providedToken = $body['access_token'] ?? null;
        if (!is_string($providedToken) || trim($providedToken) === '') {
            $authHeader = $_SERVER['HTTP_AUTHORIZATION'] ?? $_SERVER['REDIRECT_HTTP_AUTHORIZATION'] ?? '';
            if (is_string($authHeader) && stripos($authHeader, 'Bearer ') === 0) {
                $providedToken = trim(substr($authHeader, 7));
            }
        }
        $expectedToken = $this->getExpectedAccessToken();
        if ($expectedToken === '') {
            Response::json([
                'status' => 'error',
                'message' => 'Service Unavailable: AI access token is not configured',
            ], 503);
            return;
        }

        if (!is_string($providedToken) || !hash_equals($expectedToken, $providedToken)) {
            Response::json([
                'status' => 'error',
                'message' => 'Unauthorized: Invalid access token',
            ], 401);
            return;
        }

        // 2. Validate input: supports OpenAI-compatible `messages` OR legacy `message`
        $isOpenAiFormat = isset($body['messages']) && is_array($body['messages']) && !empty($body['messages']);
        $messages = [];
        if ($isOpenAiFormat) {
            foreach ($body['messages'] as $m) {
                if (is_array($m) && isset($m['role'], $m['content'])) {
                    $messages[] = [
                        'role' => (string) $m['role'],
                        'content' => (string) $m['content'],
                    ];
                }
            }
        } else {
            $userMessage = $body['message'] ?? null;
            if (is_string($userMessage) && trim($userMessage) !== '') {
                $messages[] = ['role' => 'user', 'content' => trim($userMessage)];
            }
        }

        if (empty($messages)) {
            Response::json([
                'status' => 'error',
                'message' => 'Validation error: Field \'message\' or \'messages\' is required and cannot be empty',
            ], 400);
            return;
        }

        $upstreamKey = $this->getUpstreamApiKey();
        if ($upstreamKey === '') {
            Response::json([
                'status' => 'error',
                'message' => 'AI upstream API key is not configured',
            ], 500);
            return;
        }
        $upstreamUrl = $this->getUpstreamUrl();
        $modelName = $this->getModelName();

        // 3. Upstream API Call
        $maxTokens = isset($body['max_tokens']) && is_numeric($body['max_tokens'])
            ? min(8192, max(64, (int) $body['max_tokens']))
            : 4096;
        $temperature = isset($body['temperature']) && is_numeric($body['temperature'])
            ? (float) $body['temperature']
            : 0.3;

        $payloadArr = [
            'model' => $modelName,
            'messages' => $messages,
            'max_tokens' => $maxTokens,
            'temperature' => $temperature,
        ];
        if (str_contains(strtolower($modelName), 'nemotron')) {
            $payloadArr['reasoning_effort'] = 'none';
        }
        $payload = json_encode($payloadArr, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);

        $ch = curl_init($upstreamUrl);
        curl_setopt_array($ch, [
            CURLOPT_POST => true,
            CURLOPT_POSTFIELDS => $payload,
            CURLOPT_HTTPHEADER => [
                'Authorization: Bearer ' . $upstreamKey,
                'Content-Type: application/json',
                'User-Agent: Parlink-Backend-AiClient/2.0',
            ],
            CURLOPT_RETURNTRANSFER => true,
            CURLOPT_TIMEOUT => 60,
            CURLOPT_CONNECTTIMEOUT => 15,
            CURLOPT_SSL_VERIFYPEER => true,
        ]);

        $responseBody = curl_exec($ch);
        $curlErrno = curl_errno($ch);
        $curlError = curl_error($ch);
        $httpStatus = (int) curl_getinfo($ch, CURLINFO_HTTP_CODE);
        curl_close($ch);

        // 4. Handle Network / Upstream Errors
        if ($curlErrno !== 0) {
            Response::json([
                'status' => 'error',
                'message' => 'Network error connecting to AI upstream service: ' . $curlError,
            ], 500);
            return;
        }

        if ($httpStatus >= 400 || !is_string($responseBody) || $responseBody === '') {
            Response::json([
                'status' => 'error',
                'message' => 'Upstream AI service error (HTTP ' . $httpStatus . ')',
                'details' => $responseBody ?: null,
            ], 500);
            return;
        }

        $decoded = json_decode($responseBody, true);
        if (!is_array($decoded)) {
            Response::json([
                'status' => 'error',
                'message' => 'Invalid JSON response from AI upstream service',
            ], 500);
            return;
        }

        // 5. Extract Text Response
        $messageData = $decoded['choices'][0]['message'] ?? null;
        $replyText = $messageData['content'] ?? null;

        // Fallback to reasoning_content if max_tokens was reached before emitting final content
        if (($replyText === null || trim((string) $replyText) === '') && !empty($messageData['reasoning_content'])) {
            $replyText = (string) $messageData['reasoning_content'];
        }

        if ($replyText === null) {
            Response::json([
                'status' => 'error',
                'message' => 'Could not extract response text from AI service output',
                'raw_response' => $decoded,
            ], 500);
            return;
        }

        if (is_string($replyText)) {
            $replyText = preg_replace('/<think>[\s\S]*?<\/think>/i', '', $replyText);
            $replyText = trim((string) $replyText);
        }

        // 6. Return OpenAI-compatible response if caller sent `messages`, else legacy Parlink format
        if ($isOpenAiFormat) {
            $decoded['choices'][0]['message']['content'] = $replyText;
            $decoded['model'] = $modelName;
            Response::json($decoded, 200);
            return;
        }

        Response::json([
            'status' => 'success',
            'response' => $replyText,
            'model' => $modelName,
        ], 200);
    }

    private function getExpectedAccessToken(): string
    {
        foreach (['PARLINK_AI_ACCESS_TOKEN', 'AI_ACCESS_TOKEN'] as $envName) {
            $envToken = getenv($envName);
            if ($envToken !== false && trim((string) $envToken) !== '') {
                return trim((string) $envToken);
            }
            $envVal = $_ENV[$envName] ?? null;
            if (is_string($envVal) && trim($envVal) !== '') {
                return trim($envVal);
            }
        }

        $cfg = $this->config ?: ($GLOBALS['config'] ?? []);
        $cfgToken = $cfg['ai']['proxy_access_token'] ?? null;
        if (is_string($cfgToken) && trim($cfgToken) !== '') {
            return trim($cfgToken);
        }

        return '';
    }

    private function getUpstreamApiKey(): string
    {
        $cfg = $this->config ?: ($GLOBALS['config'] ?? []);
        $cfgKey = $cfg['ai']['api_key'] ?? null;
        if (is_string($cfgKey) && trim($cfgKey) !== '' && !str_starts_with(trim($cfgKey), 'sk-')) {
            return trim($cfgKey);
        }

        $envKey = getenv('AI_UPSTREAM_KEY');
        if ($envKey !== false && trim((string) $envKey) !== '') {
            return trim((string) $envKey);
        }

        $envKey = $_ENV['AI_UPSTREAM_KEY'] ?? null;
        if (is_string($envKey) && trim($envKey) !== '') {
            return trim($envKey);
        }

        return '';
    }

    private function getUpstreamUrl(): string
    {
        $cfg = $this->config ?: ($GLOBALS['config'] ?? []);
        $baseUrl = rtrim((string) ($cfg['ai']['base_url'] ?? ''), '/');
        if ($baseUrl !== '' && !str_contains($baseUrl, 'gapgpt.app')) {
            return $baseUrl . '/chat/completions';
        }
        return self::DEFAULT_UPSTREAM_URL;
    }

    private function getModelName(): string
    {
        $cfg = $this->config ?: ($GLOBALS['config'] ?? []);
        $model = trim((string) ($cfg['ai']['model'] ?? ''));
        if ($model !== '' && !str_contains(strtolower($model), 'gapgpt') && !str_contains(strtolower($model), 'gpt-5')) {
            return $model;
        }
        return self::DEFAULT_MODEL_NAME;
    }
}
