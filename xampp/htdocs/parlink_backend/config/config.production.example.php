<?php

declare(strict_types=1);

/**
 * نمونه تنظیمات تولید — کپی به config.local.php روی سرور واقعی.
 * هرگز jwt.secret و cron_token و SMS را مثل محیط لوکال نگذارید.
 */
return [
    'app' => [
        'env' => 'production',
        'debug' => false,
    ],
    'jwt' => [
        'secret' => 'REPLACE_WITH_LONG_RANDOM_SECRET_AT_LEAST_32_CHARS',
    ],
    'cors' => [
        'allowed_origins' => [
            'https://your-admin-domain.example',
        ],
    ],
    'security' => [
        'otp' => [
            'expose_code_in_response' => false,
        ],
    ],
    'sms' => [
        'provider' => 'smsir', // نه mock
    ],
    'laws' => [
        'cron_token' => 'REPLACE_LAWS_CRON_TOKEN',
        'browser_headed' => false,
    ],
    'representatives' => [
        'cron_token' => 'REPLACE_REPS_CRON_TOKEN',
    ],
    'ai' => [
        'api_key' => 'REPLACE_GAPGPT_API_KEY',
    ],
    'sms' => [
        'api_key' => 'REPLACE_SMSIR_API_KEY',
    ],
    'livekit' => [
        'enabled' => true,
        'url' => 'wss://live.example.com',
        'api_key' => 'REPLACE_LIVEKIT_API_KEY',
        'api_secret' => 'REPLACE_LIVEKIT_API_SECRET',
        'webhook_secret' => 'REPLACE_LIVEKIT_WEBHOOK_SECRET',
        'token_ttl_seconds' => 3600,
    ],
];
